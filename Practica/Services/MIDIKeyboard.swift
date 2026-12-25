import CoreMIDI
import Foundation
import Observation

/// Lo que puede llegar de un teclado
enum MIDIMessage: Equatable, Sendable {
    case on(note: Int, velocity: Int)
    case off(note: Int)
    case pedal(Bool)
}

/// Convierte los bytes que manda el teclado en notas. Un aparato puede partir un mensaje en dos,
/// repetir notas sin repetir el tipo («running status») o meter pulsos de reloj por en medio.
struct MIDIParser: Sendable {
    private var status: UInt8 = 0
    private var data: [UInt8] = []

    mutating func feed(_ bytes: [UInt8]) -> [MIDIMessage] {
        var out: [MIDIMessage] = []
        for byte in bytes {
            if byte >= 0xF8 { continue }                    // reloj y «sigo aquí»
            if byte >= 0x80 {
                status = byte < 0xF0 ? byte : 0             // 0: saltarse lo del sistema
                data = []
                continue
            }
            guard status != 0 else { continue }
            data.append(byte)
            let kind = status & 0xF0
            guard data.count == (kind == 0xC0 || kind == 0xD0 ? 1 : 2) else { continue }
            switch kind {
            case 0x90 where data[1] > 0: out.append(.on(note: Int(data[0]), velocity: Int(data[1])))
            case 0x90, 0x80: out.append(.off(note: Int(data[0])))
            case 0xB0 where data[0] == 64: out.append(.pedal(data[1] >= 64))
            default: break
            }
            data = []
        }
        return out
    }
}

/// El piano o teclado conectado por cable o por Bluetooth.
/// Sabe qué teclas se tocan de verdad, así que manda sobre el micrófono.
@MainActor
@Observable
final class MIDIKeyboard {
    static let shared = MIDIKeyboard()

    /// Nombres de los teclados conectados
    private(set) var devices: [String] = []
    private(set) var pressed: Set<Int> = []
    private(set) var pedalDown = false
    private(set) var lastNote: Int?
    var isConnected: Bool { !devices.isEmpty }

    /// Para teclados que no suenan por sí solos
    var soundsHere = UserDefaults.standard.bool(forKey: "midiSuena") {
        didSet {
            UserDefaults.standard.set(soundsHere, forKey: "midiSuena")
            if !soundsHere { NotePlayer.shared.pedal(false) }
        }
    }

    @ObservationIgnored var onNote: ((Int) -> Void)?
    @ObservationIgnored var onPedal: ((Bool) -> Void)?
    @ObservationIgnored private var client = MIDIClientRef()
    @ObservationIgnored private var port = MIDIPortRef()
    @ObservationIgnored private var linked: Set<MIDIEndpointRef> = []
    @ObservationIgnored private var parsers: [Int: MIDIParser] = [:]

    func start() {
        guard client == 0 else { return refresh() }
        MIDIClientCreateWithBlock("Practica" as CFString, &client) { message in
            guard message.pointee.messageID == .msgSetupChanged else { return }
            DispatchQueue.main.async { MainActor.assumeIsolated { MIDIKeyboard.shared.refresh() } }
        }
        MIDIInputPortCreateWithBlock(client, "Teclado" as CFString, &port, MIDIKeyboard.makeReader())
        refresh()
    }

    /// Se crea fuera del hilo principal: CoreMIDI lo llama desde el suyo
    nonisolated private static func makeReader() -> MIDIReadBlock {
        return { list, source in
            let bytes = MIDIKeyboard.bytes(of: list)
            let id = source.map { Int(bitPattern: $0) } ?? 0
            guard !bytes.isEmpty else { return }
            DispatchQueue.main.async { MainActor.assumeIsolated { MIDIKeyboard.shared.receive(bytes, from: id) } }
        }
    }

    nonisolated private static func bytes(of list: UnsafePointer<MIDIPacketList>) -> [UInt8] {
        var out: [UInt8] = []
        let first = UnsafeRawPointer(list) + MemoryLayout<MIDIPacketList>.offset(of: \.packet)!
        var packet = first.assumingMemoryBound(to: MIDIPacket.self)
        for _ in 0..<list.pointee.numPackets {
            let data = UnsafeRawPointer(packet) + MemoryLayout<MIDIPacket>.offset(of: \.data)!
            out.append(contentsOf: UnsafeRawBufferPointer(start: data, count: Int(packet.pointee.length)))
            packet = UnsafePointer(MIDIPacketNext(packet))
        }
        return out
    }

    /// Engancha lo que haya enchufado y suelta lo que ya no está
    func refresh() {
        guard port != 0 else { return }
        var names: [String] = []
        var now: Set<MIDIEndpointRef> = []
        for i in 0..<MIDIGetNumberOfSources() {
            let source = MIDIGetSource(i)
            guard source != 0, Self.number(source, kMIDIPropertyOffline) == 0 else { continue }
            let name = Self.text(source, kMIDIPropertyDisplayName) ?? "MIDI"
            // La red MIDI del propio iPhone sale siempre, aunque no haya nada conectado
            if Self.text(source, kMIDIPropertyDriverOwner) == "com.apple.AppleMIDIRTPDriver" { continue }
            now.insert(source)
            names.append(name)
            if !linked.contains(source) {
                MIDIPortConnectSource(port, source, UnsafeMutableRawPointer(bitPattern: Int(source)))
            }
        }
        for gone in linked.subtracting(now) {
            MIDIPortDisconnectSource(port, gone)
            parsers[Int(gone)] = nil
        }
        linked = now
        if names != devices { devices = names }
        if now.isEmpty {
            pressed = []
            if pedalDown { handle(.pedal(false)) }
        }
        PitchDetector.shared.keyboardChanged()
    }

    private func receive(_ bytes: [UInt8], from source: Int) {
        for message in parsers[source, default: MIDIParser()].feed(bytes) { handle(message) }
    }

    private func handle(_ message: MIDIMessage) {
        switch message {
        case .on(let note, let velocity):
            pressed.insert(note)
            lastNote = note
            if soundsHere { NotePlayer.shared.press(note, velocity: UInt8(max(1, min(127, velocity)))) }
            onNote?(note)
        case .off(let note):
            pressed.remove(note)
            if soundsHere { NotePlayer.shared.lift(note) }
        case .pedal(let down):
            guard down != pedalDown else { return }
            pedalDown = down
            if soundsHere { NotePlayer.shared.pedal(down) }
            onPedal?(down)
        }
    }

    private static func text(_ object: MIDIObjectRef, _ key: CFString) -> String? {
        var value: Unmanaged<CFString>?
        guard MIDIObjectGetStringProperty(object, key, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }

    private static func number(_ object: MIDIObjectRef, _ key: CFString) -> Int32 {
        var value: Int32 = 0
        MIDIObjectGetIntegerProperty(object, key, &value)
        return value
    }

    #if DEBUG
    /// Un teclado de mentira para comprobar en el simulador todo el recorrido, de CoreMIDI a la pantalla
    @ObservationIgnored private var fake = MIDIEndpointRef()

    func plugFake() {
        MIDISourceCreate(client, "Teclado de prueba" as CFString, &fake)
        refresh()
    }

    func unplugFake() {
        MIDIEndpointDispose(fake)
        fake = 0
        refresh()
    }

    func sendFake(_ bytes: [UInt8]) {
        var list = MIDIPacketList()
        let packet = MIDIPacketListInit(&list)
        _ = MIDIPacketListAdd(&list, MemoryLayout<MIDIPacketList>.size, packet, 0, bytes.count, bytes)
        MIDIReceived(fake, &list)
    }
    #endif
}
