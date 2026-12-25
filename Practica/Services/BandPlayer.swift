import AudioToolbox
import AVFoundation

/// Bajo, cuerdas y batería de la banda (sonidos FluidR3, licencia MIT)
@MainActor
final class BandPlayer {
    static let shared = BandPlayer()

    private let engine = AVAudioEngine()
    private let bass = AVAudioUnitSampler()
    private let strings = AVAudioUnitSampler()
    private let drums = AVAudioUnitSampler()
    private var ready = false
    private var strikes: [Int: Int] = [:]
    private var sounding: Set<Int> = []

    private init() {
        for sampler in [bass, strings, drums] {
            engine.attach(sampler)
            engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        }
    }

    /// Carga los sonidos. Conviene llamarlo antes de contar, para que el primer golpe no llegue tarde
    @discardableResult
    func prepare() -> Bool {
        AudioSessionConfig.activate()
        if !ready, let url = Bundle.main.url(forResource: "Banda", withExtension: "sf2") {
            do {
                let melodic = UInt8(kAUSampler_DefaultMelodicBankMSB), low = UInt8(kAUSampler_DefaultBankLSB)
                try bass.loadSoundBankInstrument(at: url, program: 32, bankMSB: melodic, bankLSB: low)
                try strings.loadSoundBankInstrument(at: url, program: 48, bankMSB: melodic, bankLSB: low)
                try drums.loadSoundBankInstrument(at: url, program: 0, bankMSB: UInt8(kAUSampler_DefaultPercussionBankMSB), bankLSB: low)
                ready = true
            } catch {
                NSLog("PRACTICA banda: %@", error.localizedDescription)
            }
        }
        if !engine.isRunning { try? engine.start() }
        return ready && engine.isRunning
    }

    private func sampler(_ player: BandEvent.Player) -> (AVAudioUnitSampler, Int) {
        switch player {
        case .bass: return (bass, 0)
        case .strings: return (strings, 1)
        case .drums: return (drums, 2)
        }
    }

    func play(_ event: BandEvent, seconds: Double) {
        guard prepare() else { return }
        let (unit, index) = sampler(event.player)
        let note = UInt8(max(0, min(127, event.midi)))
        let key = index * 128 + Int(note)
        let strike = (strikes[key] ?? 0) + 1
        strikes[key] = strike
        if sounding.contains(key) { unit.stopNote(note, onChannel: 0) }
        sounding.insert(key)
        unit.startNote(note, withVelocity: event.velocity, onChannel: 0)
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.1, seconds)) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.strikes[key] == strike else { return }
                unit.stopNote(note, onChannel: 0)
                self.sounding.remove(key)
            }
        }
    }

    func stop() {
        for key in sounding {
            strikes[key] = (strikes[key] ?? 0) + 1
            [bass, strings, drums][key / 128].stopNote(UInt8(key % 128), onChannel: 0)
        }
        sounding = []
    }
}
