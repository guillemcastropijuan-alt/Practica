import AVFoundation
import Observation

/// Puente para los avisos de AVAudioRecorder / AVAudioPlayer (que llegan fuera del hilo principal)
private final class AudioDelegate: NSObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    var onFinish: ((Bool) -> Void)?

    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        let callback = onFinish
        DispatchQueue.main.async { callback?(flag) }
    }

    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        let callback = onFinish
        DispatchQueue.main.async { callback?(false) }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let callback = onFinish
        DispatchQueue.main.async { callback?(flag) }
    }
}

/// Graba en .m4a (AAC, buena calidad, ~1 MB por minuto) en Documentos/Grabaciones.
/// La grabación se añade a los datos al pararla, o sola si algo la corta (una llamada, etc.).
@MainActor
@Observable
final class RecorderService {
    private(set) var isRecording = false
    private(set) var elapsed: TimeInterval = 0
    /// Nivel de entrada 0…1 para el medidor
    private(set) var level: Float = 0
    var permissionDenied = false
    /// Última grabación guardada (para enseñarla en pantalla)
    private(set) var lastSaved: Recording? = nil

    @ObservationIgnored weak var store: Store? = nil
    @ObservationIgnored private var recorder: AVAudioRecorder? = nil
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let delegate = AudioDelegate()
    @ObservationIgnored private var pending: (fileName: String, title: String, pieceID: UUID?, sessionID: UUID?, start: Date)? = nil

    init() {
        delegate.onFinish = { [weak self] _ in
            MainActor.assumeIsolated { self?.finished() }
        }
    }

    static func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    @discardableResult
    func start(title: String, pieceID: UUID?, sessionID: UUID?) async -> Bool {
        guard !isRecording else { return true }
        let granted = await Self.requestPermission()
        guard granted else {
            permissionDenied = true
            return false
        }
        AudioSessionConfig.activate()

        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH.mm.ss"
        let base = title.isEmpty ? f.string(from: Date()) : "\(f.string(from: Date())) \(title)"
        let fileName = Paths.uniqueFileName(in: Paths.recordings, base: base, ext: "m4a")
        let url = Paths.recordings.appendingPathComponent(fileName)
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44_100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            AVEncoderBitRateKey: 128_000,
        ]
        do {
            let r = try AVAudioRecorder(url: url, settings: settings)
            r.delegate = delegate
            r.isMeteringEnabled = true
            guard r.record() else { return false }
            recorder = r
            pending = (fileName: fileName, title: title, pieceID: pieceID, sessionID: sessionID, start: Date())
            isRecording = true
            elapsed = 0
            startTimer()
            return true
        } catch {
            print("Grabación: \(error)")
            return false
        }
    }

    func stop() {
        guard let recorder else { return }
        elapsed = recorder.currentTime
        recorder.stop()
        // finished() llega por el delegado
    }

    private func startTimer() {
        timer?.invalidate()
        let t = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard let recorder, recorder.isRecording else { return }
        elapsed = recorder.currentTime
        recorder.updateMeters()
        let db = recorder.averagePower(forChannel: 0)
        level = max(0, min(1, (db + 50) / 50))
    }

    private func finished() {
        timer?.invalidate()
        timer = nil
        isRecording = false
        level = 0
        recorder = nil
        guard let p = pending else { return }
        pending = nil
        let url = Paths.recordings.appendingPathComponent(p.fileName)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let duration = (try? AVAudioPlayer(contentsOf: url).duration) ?? elapsed
        let recording = Recording(fileName: p.fileName, title: p.title, createdAt: p.start,
                                  duration: duration, pieceID: p.pieceID, sessionID: p.sessionID)
        store?.addRecording(recording)
        lastSaved = recording
    }
}

/// Reproduce las grabaciones
@MainActor
@Observable
final class RecordingPlayer {
    private(set) var currentID: UUID? = nil
    private(set) var isPlaying = false
    private(set) var position: TimeInterval = 0
    private(set) var duration: TimeInterval = 0

    @ObservationIgnored private var player: AVAudioPlayer? = nil
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let delegate = AudioDelegate()

    init() {
        delegate.onFinish = { [weak self] _ in
            MainActor.assumeIsolated { self?.reachedEnd() }
        }
    }

    func toggle(_ recording: Recording) {
        if currentID == recording.id, let player {
            if player.isPlaying {
                player.pause()
                isPlaying = false
            } else {
                player.play()
                isPlaying = true
            }
            return
        }
        play(recording)
    }

    func play(_ recording: Recording) {
        stop()
        AudioSessionConfig.activate()
        do {
            let p = try AVAudioPlayer(contentsOf: recording.url)
            p.delegate = delegate
            p.prepareToPlay()
            p.play()
            player = p
            currentID = recording.id
            duration = p.duration
            position = 0
            isPlaying = true
            startTimer()
        } catch {
            print("Reproducción: \(error)")
        }
    }

    func seek(to time: TimeInterval) {
        guard let player else { return }
        player.currentTime = max(0, min(time, player.duration))
        position = player.currentTime
    }

    func stop() {
        player?.stop()
        player = nil
        timer?.invalidate()
        timer = nil
        isPlaying = false
        currentID = nil
        position = 0
    }

    private func startTimer() {
        timer?.invalidate()
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let player = self.player else { return }
                self.position = player.currentTime
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func reachedEnd() {
        isPlaying = false
        position = 0
        player?.currentTime = 0
    }
}
