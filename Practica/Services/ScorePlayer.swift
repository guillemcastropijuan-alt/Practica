import AudioToolbox
import AVFoundation
import Observation

/// Toca las obras de la biblioteca a partir de su MIDI con un piano sampleado
/// (FreePats Upright Piano KW, dominio público). Se puede escuchar más lento y con una sola mano.
@MainActor
@Observable
final class ScorePlayer {
    private(set) var currentID: String? = nil
    private(set) var isPlaying = false
    private(set) var position: Double = 0
    private(set) var duration: Double = 0
    /// Velocidad: 1 = tempo original de la partitura
    private(set) var rate: Float = 1
    private(set) var rightHandOn = true
    private(set) var leftHandOn = true
    /// true si el MIDI trae las dos manos en pistas separadas
    private(set) var hasSeparateHands = false
    private(set) var errorText: String? = nil

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let sampler = AVAudioUnitSampler()
    @ObservationIgnored private var sequencer: AVAudioSequencer? = nil
    @ObservationIgnored private var timer: Timer? = nil
    @ObservationIgnored private var soundLoaded = false

    nonisolated static var soundURL: URL? { Bundle.main.url(forResource: "Piano", withExtension: "sf2") }

    nonisolated static func midiURL(for id: String) -> URL? {
        Bundle.main.url(forResource: id, withExtension: "mid")
    }

    init() {
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
    }

    func isCurrent(_ id: String) -> Bool { currentID == id }

    func toggle(_ id: String) {
        if currentID == id {
            if isPlaying { pause() } else { resume() }
        } else {
            play(id)
        }
    }

    func play(_ id: String) {
        stop()
        errorText = nil
        guard let midi = Self.midiURL(for: id) else {
            errorText = L("Esta obra no tiene audio.")
            return
        }
        AudioSessionConfig.activate()
        do {
            if !soundLoaded, let sound = Self.soundURL {
                try sampler.loadSoundBankInstrument(at: sound, program: 0,
                                                    bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                                                    bankLSB: UInt8(kAUSampler_DefaultBankLSB))
                soundLoaded = true
            }
            if !engine.isRunning { try engine.start() }
            let seq = AVAudioSequencer(audioEngine: engine)
            try seq.load(from: midi, options: [])
            let tracks = seq.tracks.filter { $0.lengthInSeconds > 0 }
            for t in seq.tracks { t.destinationAudioUnit = sampler }
            hasSeparateHands = tracks.count == 2
            duration = seq.tracks.map(\.lengthInSeconds).max() ?? 0
            seq.rate = rate
            seq.prepareToPlay()
            try seq.start()
            sequencer = seq
            currentID = id
            position = 0
            isPlaying = true
            applyHands()
            startTimer()
        } catch {
            errorText = L("No se ha podido reproducir: {0}", error.localizedDescription)
            stop()
        }
    }

    func pause() {
        guard let seq = sequencer else { return }
        position = seq.currentPositionInSeconds
        seq.stop()
        isPlaying = false
        silence()
    }

    func resume() {
        guard let seq = sequencer else { return }
        AudioSessionConfig.activate()
        do {
            if !engine.isRunning { try engine.start() }
            if position >= duration - 0.05 { seq.currentPositionInSeconds = 0 }
            try seq.start()
            isPlaying = true
            startTimer()
        } catch {
            errorText = error.localizedDescription
        }
    }

    func stop() {
        sequencer?.stop()
        sequencer = nil
        timer?.invalidate()
        timer = nil
        isPlaying = false
        currentID = nil
        position = 0
        duration = 0
        silence()
    }

    func seek(to seconds: Double) {
        guard let seq = sequencer else { return }
        silence()
        seq.currentPositionInSeconds = max(0, min(seconds, duration))
        position = seq.currentPositionInSeconds
    }

    func setRate(_ value: Float) {
        rate = value
        sequencer?.rate = value
    }

    func setHands(right: Bool, left: Bool) {
        // Nunca las dos apagadas
        rightHandOn = right || !left
        leftHandOn = left || !right
        applyHands()
    }

    private func applyHands() {
        guard let seq = sequencer, hasSeparateHands else { return }
        let tracks = seq.tracks.filter { $0.lengthInSeconds > 0 }
        tracks[0].isMuted = !rightHandOn
        tracks[1].isMuted = !leftHandOn
        silence()
    }

    /// Corta las notas que se quedan sonando al parar o saltar
    private func silence() {
        for channel: UInt8 in 0..<16 {
            sampler.sendController(123, withValue: 0, onChannel: channel)
            sampler.sendController(64, withValue: 0, onChannel: channel)
        }
    }

    private func startTimer() {
        timer?.invalidate()
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard let seq = sequencer, isPlaying else { return }
        position = seq.currentPositionInSeconds
        if position >= duration || !seq.isPlaying {
            seq.stop()
            isPlaying = false
            position = duration
            silence()
            timer?.invalidate()
            timer = nil
        }
    }
}
