import AVFoundation
import Observation

/// Escucha tu piano. Si hay un teclado conectado usa sus teclas, que son exactas; si no, el micrófono,
/// que detecta qué nota suena (una nota cada vez).
/// Usa el algoritmo YIN, que funciona bien con piano. Como en los ejercicios vale cualquier
/// octava, los errores típicos de octava no importan.
@MainActor
@Observable
final class PitchDetector {
    private(set) var isListening = false
    /// Las notas llegan de un teclado conectado: se oyen todas, también las de un acorde
    private(set) var isExact = false
    /// Última nota oída (MIDI) para enseñarla en pantalla
    private(set) var heardMidi: Int? = nil
    private(set) var level: Float = 0
    var permissionDenied = false

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var onNote: ((Int) -> Void)? = nil
    @ObservationIgnored private var ignoreUntil = Date.distantPast
    @ObservationIgnored private var lastEmitted: Int? = nil
    @ObservationIgnored private var candidate: Int? = nil
    @ObservationIgnored private var candidateCount = 0
    @ObservationIgnored private var silentFrames = 0

    static let shared = PitchDetector()

    func start(onNote: @escaping (Int) -> Void) async {
        self.onNote = onNote
        if MIDIKeyboard.shared.isConnected { return useKeyboard() }
        guard !isListening else { return }
        let granted = await RecorderService.requestPermission()
        guard granted else {
            permissionDenied = true
            return
        }
        AudioSessionConfig.activate()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else { return }
        let sampleRate = format.sampleRate
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 2048, format: format,
                         block: PitchDetector.makeTap(sampleRate: sampleRate) { midi, rms in
            DispatchQueue.main.async {
                MainActor.assumeIsolated { PitchDetector.shared.handle((midi, rms)) }
            }
        })
        do {
            engine.prepare()
            try engine.start()
            isListening = true
        } catch {
            input.removeTap(onBus: 0)
        }
    }

    private func useKeyboard() {
        if isListening && !isExact { stopMicrophone() }
        isExact = true
        isListening = true
        MIDIKeyboard.shared.onNote = { [weak self] midi in
            self?.heardMidi = midi
            self?.onNote?(midi)
        }
    }

    /// Han enchufado o desenchufado un teclado mientras se escuchaba
    func keyboardChanged() {
        guard isListening, MIDIKeyboard.shared.isConnected != isExact else { return }
        if MIDIKeyboard.shared.isConnected { return useKeyboard() }
        // Sin permiso de micrófono no se pregunta aquí: se queda esperando a que vuelva el teclado
        guard AVAudioApplication.shared.recordPermission == .granted else { return }
        let note = onNote
        stop()
        if let note { Task { await start(onNote: note) } }
    }

    private func stopMicrophone() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    func stop() {
        guard isListening else { return }
        if isExact { MIDIKeyboard.shared.onNote = nil } else { stopMicrophone() }
        isListening = false
        isExact = false
        heardMidi = nil
        onNote = nil
    }

    /// No hacer caso un rato (mientras suena la app, para no oírse a sí misma)
    func pause(for seconds: Double) {
        ignoreUntil = Date().addingTimeInterval(seconds)
        candidate = nil
        candidateCount = 0
    }

    private func handle(_ result: (midi: Int?, rms: Float)) {
        level = min(1, result.rms * 12)
        guard Date() > ignoreUntil else { return }
        guard let midi = result.midi else {
            silentFrames += 1
            if silentFrames >= 3 { lastEmitted = nil }
            candidate = nil
            candidateCount = 0
            return
        }
        silentFrames = 0
        if midi == candidate {
            candidateCount += 1
        } else {
            candidate = midi
            candidateCount = 1
        }
        // Dos lecturas seguidas iguales = nota segura. Solo se avisa una vez por nota.
        if candidateCount == 2 && midi != lastEmitted {
            lastEmitted = midi
            heardMidi = midi
            onNote?(midi)
        }
    }

    /// El bloque del micrófono se crea fuera del hilo principal (se ejecuta en el hilo de audio)
    nonisolated static func makeTap(sampleRate: Double,
                                    report: @escaping @Sendable (Int?, Float) -> Void) -> AVAudioNodeTapBlock {
        return { buffer, _ in
            guard let data = buffer.floatChannelData?[0] else { return }
            let count = Int(buffer.frameLength)
            let samples = Array(UnsafeBufferPointer(start: data, count: count))
            let result = PitchDetector.analyze(samples, sampleRate: sampleRate)
            report(result.midi, result.rms)
        }
    }

    // MARK: YIN

    nonisolated static func analyze(_ x: [Float], sampleRate: Double) -> (midi: Int?, rms: Float) {
        let n = x.count
        guard n >= 1024 else { return (nil, 0) }
        var sum: Float = 0
        for v in x { sum += v * v }
        let rms = (sum / Float(n)).squareRoot()
        guard rms > 0.01 else { return (nil, rms) }

        let half = n / 2
        let minTau = max(2, Int(sampleRate / 1400))   // hasta ~fa6
        let maxTau = min(half - 1, Int(sampleRate / 60))  // desde ~si1
        var d = [Float](repeating: 0, count: maxTau + 1)
        for tau in 1...maxTau {
            var s: Float = 0
            var i = 0
            while i < half {
                let diff = x[i] - x[i + tau]
                s += diff * diff
                i += 1
            }
            d[tau] = s
        }
        // Diferencia normalizada acumulada
        var cmnd = [Float](repeating: 1, count: maxTau + 1)
        var running: Float = 0
        for tau in 1...maxTau {
            running += d[tau]
            cmnd[tau] = running > 0 ? d[tau] * Float(tau) / running : 1
        }
        let threshold: Float = 0.15
        var tauEstimate = -1
        var tau = minTau
        while tau < maxTau {
            if cmnd[tau] < threshold {
                while tau + 1 < maxTau && cmnd[tau + 1] < cmnd[tau] { tau += 1 }
                tauEstimate = tau
                break
            }
            tau += 1
        }
        guard tauEstimate > 0 else { return (nil, rms) }
        // Interpolación para afinar
        var better = Float(tauEstimate)
        if tauEstimate > 1 && tauEstimate < maxTau {
            let s0 = cmnd[tauEstimate - 1], s1 = cmnd[tauEstimate], s2 = cmnd[tauEstimate + 1]
            let denom = 2 * (2 * s1 - s2 - s0)
            if denom != 0 { better += (s2 - s0) / denom }
        }
        let freq = Float(sampleRate) / better
        guard freq > 55, freq < 1500 else { return (nil, rms) }
        let midi = Int((69 + 12 * log2(Double(freq) / 440)).rounded())
        return (midi, rms)
    }
}
