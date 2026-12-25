import CoreAudioKit
import SwiftUI

enum PianoEar {
    /// Dibujo del botón de escuchar: teclas si hay un teclado conectado, micrófono si no
    @MainActor
    static func symbol(_ listening: Bool) -> String {
        if MIDIKeyboard.shared.isConnected { return "pianokeys" }
        return listening ? "waveform" : "mic.fill"
    }
}

extension View {
    /// Al enchufar un teclado con la pantalla abierta, empieza a escucharlo sin tener que tocar nada
    func onKeyboardPlugged(_ action: @escaping () -> Void) -> some View {
        onChange(of: MIDIKeyboard.shared.isConnected) { _, connected in if connected { action() } }
    }
}

/// Conectar un piano o teclado por cable o Bluetooth y comprobar que llega
struct KeyboardConnectView: View {
    @State private var searching = false
    private var keyboard: MIDIKeyboard { MIDIKeyboard.shared }

    var body: some View {
        @Bindable var keyboard = MIDIKeyboard.shared
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                status
                if keyboard.isConnected {
                    Toggle(isOn: $keyboard.soundsHere) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L("Que suene en el iPhone")).heavy(.headline)
                            Text(L("Actívalo solo si tu teclado no suena por sí mismo."))
                                .strong(.subheadline).foregroundStyle(Theme.grey)
                        }
                    }
                    .tint(Theme.leaf)
                    .padding(18)
                    .keyShape(.white, radius: 20)
                }
                step("cable.connector", L("Con cable"),
                     L("Une el USB de tu piano con el iPhone. Si tu iPhone tiene conector Lightning, necesitas el adaptador de Lightning a USB para cámaras."))
                step("dot.radiowaves.left.and.right", L("Con Bluetooth"),
                     L("Enciende el Bluetooth de tu piano y búscalo aquí. No sale en los ajustes normales de Bluetooth del iPhone."))
                Button { searching = true } label: { Label(L("Buscar por Bluetooth"), systemImage: "magnifyingglass") }
                    .buttonStyle(KeyButtonStyle(tone: .red))
            }
            .padding(20)
        }
        .foregroundStyle(Theme.ink)
        .onAppear { keyboard.start() }
        .sheet(isPresented: $searching, onDismiss: { keyboard.refresh() }) {
            BluetoothPicker().ignoresSafeArea()
        }
    }

    private var status: some View {
        VStack(spacing: 10) {
            Image(systemName: keyboard.isConnected ? "pianokeys.inverse" : "pianokeys")
                .font(.system(size: 44, weight: .black))
                .foregroundStyle(keyboard.isConnected ? Theme.leaf : Theme.lock)
            Text(keyboard.isConnected ? keyboard.devices.joined(separator: ", ") : L("Ningún teclado conectado"))
                .heavy(.title3).multilineTextAlignment(.center)
            Group {
                if let note = keyboard.lastNote, keyboard.isConnected {
                    Text(L("Última nota: {0}", NoteNames.name(note))).foregroundStyle(Theme.greenText)
                } else {
                    Text(keyboard.isConnected ? L("Toca una tecla para probarlo") : L("Con un teclado conectado, la app sabe exactamente qué tocas, también en los acordes."))
                        .foregroundStyle(Theme.grey)
                }
            }
            .strong(.subheadline)
            .multilineTextAlignment(.center)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .keyShape(.white, radius: 22)
        .accessibilityElement(children: .combine)
    }

    private func step(_ icon: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.title2.weight(.black)).foregroundStyle(Theme.purple).frame(width: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).heavy(.headline)
                Text(text).strong(.subheadline).foregroundStyle(Theme.grey).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// La ventana de Apple para emparejar instrumentos Bluetooth
private struct BluetoothPicker: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UINavigationController {
        UINavigationController(rootViewController: CABTMIDICentralViewController())
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {}
}
