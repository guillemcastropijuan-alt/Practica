import SwiftUI
import UIKit

/// Colores de la app: lila suave, violeta, verde para lo completado y ámbar para la racha
enum Theme {
    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }

    static let background = dynamic(0xF4F1FF, 0x14121F)
    static let card = dynamic(0xFFFFFF, 0x221F33)
    static let purple = dynamic(0x7F77DD, 0x9C95EE)
    static let purpleDark = dynamic(0x3C3489, 0xCECBF6)
    static let purpleSoft = dynamic(0xE3E0F7, 0x2F2A4D)
    static let green = dynamic(0x1D9E75, 0x3DBE93)
    static let greenSoft = dynamic(0xE1F5EE, 0x173D31)
    static let greenText = dynamic(0x085041, 0x9FE1CB)
    static let amberSoft = dynamic(0xFAEEDA, 0x3D2D12)
    static let amberText = dynamic(0x633806, 0xFAC775)
    static let line = dynamic(0xAFA9EC, 0x4A4470)

    static func levelColor(_ level: LibraryLevel) -> Color {
        switch level {
        case .beginner: return dynamic(0x1D9E75, 0x3DBE93)
        case .elementary: return dynamic(0x378ADD, 0x6AA8EA)
        case .intermediate: return dynamic(0x7F77DD, 0x9C95EE)
        case .advanced: return dynamic(0xD85A30, 0xF0997B)
        }
    }
}

/// Tarjeta blanca redondeada sobre el fondo lila
struct SoftCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

extension View {
    func softCard() -> some View { modifier(SoftCard()) }

    /// Fondo lila para listas y pantallas
    func themedBackground() -> some View {
        scrollContentBackground(.hidden).background(Theme.background)
    }
}

/// Botón grande en forma de píldora
struct PillButtonStyle: ButtonStyle {
    var color: Color = Theme.purple

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Chip de color (racha, notas…)
struct StatChip: View {
    let systemImage: String
    let text: String
    let background: Color
    let foreground: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
