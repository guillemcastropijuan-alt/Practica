import AVFoundation
import Observation

enum AudioSessionConfig {
    /// Reproducir y grabar a la vez, por el altavoz, y sin cortar la música de otras apps
    static func activate() {
        let session = AVAudioSession.sharedInstance()
        let options: AVAudioSession.CategoryOptions = [.defaultToSpeaker, .allowBluetoothA2DP, .mixWithOthers]
        do {
            if session.category != .playAndRecord || session.categoryOptions != options {
                try session.setCategory(.playAndRecord, mode: .default, options: options)
            }
            try session.setActive(true)
        } catch {
            print("Sesión de audio: \(error)")
        }
    }
}

/// Metrónomo preciso: cada tiempo es un trozo de audio (clic + silencio) programado
/// uno detrás de otro en AVAudioEngine, así no se desfasa aunque la pantalla esté bloqueada.
@MainActor
@Observable
final class MetronomeEngine {
    private(set) var isPlaying = false
    /// Posición dentro del compás (tiempo × subdivisión), -1 si está parado
    private(set) var currentTick = -1
    private(set) var settings = MetronomeSettings()

    var currentBeat: Int { currentTick < 0 ? -1 : currentTick / max(1, settings.subdivision) }

    private enum ClickKind { case accent, beat, sub }

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let player = AVAudioPlayerNode()
    @ObservationIgnored private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var nextTick = 0
    @ObservationIgnored private var sounds: [ClickKind: [Float]] = [:]
    @ObservationIgnored private var soundsFor: ClickSound? = nil
    @ObservationIgnored private var tapTimes: [Date] = []
    @ObservationIgnored private var pendingRestart: DispatchWorkItem? = nil
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    /// Se llama cuando cambian los ajustes (para guardarlos)
    @ObservationIgnored var onSettingsChanged: ((MetronomeSettings) -> Void)? = nil

    private var ticksPerBar: Int { max(1, settings.beatsPerBar * settings.subdivision) }

    /// Clics preparados por adelantado: al menos medio segundo de audio, para que nunca se corte
    private var queueDepth: Int {
        let tick = 60.0 / Double(settings.bpm) / Double(max(1, settings.subdivision))
        return max(3, Int((0.5 / tick).rounded(.up)) + 1)
    }

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.prepare()

        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification,
                                            object: nil, queue: .main) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            MainActor.assumeIsolated {
                if let raw, AVAudioSession.InterruptionType(rawValue: raw) == .began { self?.stop() }
            }
        })
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange,
                                            object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.engineWasReset() }
        })
    }

    func load(_ s: MetronomeSettings) {
        settings = s
        player.volume = Float(s.volume)
    }

    // MARK: Control

    func toggle() { isPlaying ? stop() : start() }

    func start() {
        guard !isPlaying else { return }
        AudioSessionConfig.activate()
        prepareSounds()
        do {
            if !engine.isRunning { try engine.start() }
        } catch {
            print("Metrónomo: \(error)")
            return
        }
        player.volume = Float(settings.volume)
        isPlaying = true
        beginScheduling(fromTick: 0)
    }

    func stop() {
        pendingRestart?.cancel()
        generation += 1
        player.stop()
        isPlaying = false
        currentTick = -1
    }

    private func engineWasReset() {
        guard isPlaying else { return }
        isPlaying = false
        generation += 1
        start()
    }

    /// Cambia los ajustes; si está sonando, se aplican en el siguiente tiempo
    func update(_ new: MetronomeSettings) {
        var s = new
        s.bpm = min(MetronomeSettings.bpmRange.upperBound, max(MetronomeSettings.bpmRange.lowerBound, s.bpm))
        let old = settings
        guard s != old else { return }
        settings = s
        player.volume = Float(s.volume)
        onSettingsChanged?(s)
        if s.sound != old.sound { prepareSounds() }
        guard isPlaying else { return }
        let rhythmChanged = s.bpm != old.bpm || s.beatsPerBar != old.beatsPerBar
            || s.subdivision != old.subdivision || s.accentFirstBeat != old.accentFirstBeat || s.sound != old.sound
        guard rhythmChanged else { return }
        let keepBeat = s.beatsPerBar == old.beatsPerBar && s.subdivision == old.subdivision
        let oldSub = old.subdivision
        // Espera un poco por si sigues moviendo el control
        pendingRestart?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.restart(keepBeat: keepBeat, oldSubdivision: oldSub) }
        }
        pendingRestart = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
    }

    func setBPM(_ bpm: Int) {
        var s = settings
        s.bpm = bpm
        update(s)
    }

    /// Marca el tempo tocando el botón al ritmo
    func tap() {
        let now = Date()
        if let last = tapTimes.last, now.timeIntervalSince(last) > 2 { tapTimes.removeAll() }
        tapTimes.append(now)
        if tapTimes.count > 6 { tapTimes.removeFirst() }
        guard tapTimes.count >= 2 else { return }
        var total = 0.0
        for i in 1..<tapTimes.count { total += tapTimes[i].timeIntervalSince(tapTimes[i - 1]) }
        let average = total / Double(tapTimes.count - 1)
        guard average > 0 else { return }
        setBPM(Int((60 / average).rounded()))
    }

    // MARK: Programación de los clics

    private func restart(keepBeat: Bool, oldSubdivision: Int) {
        guard isPlaying else { return }
        var from = 0
        if keepBeat, currentTick >= 0 {
            let beat = currentTick / max(1, oldSubdivision)
            from = ((beat + 1) % max(1, settings.beatsPerBar)) * settings.subdivision
        }
        beginScheduling(fromTick: from)
    }

    private func beginScheduling(fromTick tick: Int) {
        generation += 1
        player.stop()
        nextTick = tick
        let gen = generation
        for _ in 0..<queueDepth { scheduleNext(gen) }
        player.play()
        currentTick = tick % ticksPerBar
    }

    private func scheduleNext(_ gen: Int) {
        let tick = nextTick
        nextTick += 1
        let inBar = tick % ticksPerBar
        let kind: ClickKind
        if inBar % settings.subdivision != 0 {
            kind = .sub
        } else if inBar == 0 && settings.accentFirstBeat && settings.beatsPerBar > 1 {
            kind = .accent
        } else {
            kind = .beat
        }
        guard let buffer = makeBuffer(kind) else { return }
        player.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.tickPlayed(gen: gen, tick: tick) }
            }
        }
    }

    private func tickPlayed(gen: Int, tick: Int) {
        guard gen == generation, isPlaying else { return }
        currentTick = (tick + 1) % ticksPerBar
        scheduleNext(gen)
    }

    private func makeBuffer(_ kind: ClickKind) -> AVAudioPCMBuffer? {
        let seconds = 60.0 / Double(settings.bpm) / Double(max(1, settings.subdivision))
        let frames = AVAudioFrameCount(max(64, Int(format.sampleRate * seconds)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let channel = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        let count = Int(frames)
        for i in 0..<count { channel[i] = 0 }
        if let click = sounds[kind] {
            let n = min(click.count, count)
            for i in 0..<n { channel[i] = click[i] }
        }
        return buffer
    }

    // MARK: Sonidos (generados, sin archivos)

    private func prepareSounds() {
        guard soundsFor != settings.sound else { return }
        soundsFor = settings.sound
        let sr = format.sampleRate
        switch settings.sound {
        case .wood:
            sounds = [
                .accent: Self.synth([1750, 3500], duration: 0.05, decay: 70, amplitude: 0.95, noise: 0.25, sampleRate: sr),
                .beat: Self.synth([1150, 2300], duration: 0.045, decay: 80, amplitude: 0.8, noise: 0.2, sampleRate: sr),
                .sub: Self.synth([850, 1700], duration: 0.035, decay: 100, amplitude: 0.45, noise: 0.15, sampleRate: sr),
            ]
        case .click:
            sounds = [
                .accent: Self.synth([4200, 6300], duration: 0.02, decay: 260, amplitude: 1.0, noise: 0.6, sampleRate: sr),
                .beat: Self.synth([3000, 4500], duration: 0.018, decay: 300, amplitude: 0.85, noise: 0.5, sampleRate: sr),
                .sub: Self.synth([2400, 3600], duration: 0.015, decay: 340, amplitude: 0.45, noise: 0.4, sampleRate: sr),
            ]
        case .beep:
            sounds = [
                .accent: Self.synth([1760], duration: 0.09, decay: 30, amplitude: 0.8, noise: 0, sampleRate: sr),
                .beat: Self.synth([880], duration: 0.08, decay: 35, amplitude: 0.7, noise: 0, sampleRate: sr),
                .sub: Self.synth([660], duration: 0.06, decay: 45, amplitude: 0.4, noise: 0, sampleRate: sr),
            ]
        }
    }

    private static func synth(_ freqs: [Double], duration: Double, decay: Double, amplitude: Double,
                              noise: Double, sampleRate sr: Double) -> [Float] {
        let n = Int(duration * sr)
        let attack = max(1, Int(0.0015 * sr))
        var out = [Float](repeating: 0, count: n)
        var seed: UInt32 = 12345
        for i in 0..<n {
            let t = Double(i) / sr
            var v = 0.0
            for (k, f) in freqs.enumerated() { v += sin(2 * Double.pi * f * t) / Double(k + 1) }
            if noise > 0 {
                seed = seed &* 1_664_525 &+ 1_013_904_223
                let r = Double(seed) / Double(UInt32.max) * 2 - 1
                v += r * noise * exp(-decay * 3 * t)
            }
            var env = exp(-decay * t)
            if i < attack { env *= Double(i) / Double(attack) }
            out[i] = Float(max(-1, min(1, v * env * amplitude / 1.5)))
        }
        return out
    }
}
