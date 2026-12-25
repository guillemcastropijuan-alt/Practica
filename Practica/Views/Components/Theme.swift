import SwiftUI
import UIKit

/// Colores de la app, sacados del piano: marfil, ébano y el fieltro rojo.
/// Morado = mano derecha, verde = mano izquierda (y lo que ya está hecho).
enum Theme {
    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { trait in
            let hex = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }

    static let background = dynamic(0xF4F5F8, 0x141417)
    static let card = dynamic(0xFFFFFF, 0x2A2A30)
    static let cardEdge = dynamic(0xD5D8E2, 0x0A0A0C)
    /// Texto principal
    static let ink = dynamic(0x1E1E22, 0xF4F5F8)
    /// Texto secundario
    static let grey = dynamic(0x5B5E6B, 0xB4B7C4)
    static let inkEdge = dynamic(0x000000, 0xA4A8B6)
    static let track = dynamic(0xDDE0E9, 0x3A3A42)
    static let staffLine = dynamic(0xC3C6D1, 0x45464F)

    // Iguales de día y de noche
    static let ebony = Color(red: 0x1E / 255, green: 0x1E / 255, blue: 0x22 / 255)
    static let ebonyKey = Color(red: 0x3A / 255, green: 0x3A / 255, blue: 0x42 / 255)
    static let onEbony = Color(red: 0xD9 / 255, green: 0xD9 / 255, blue: 0xE0 / 255)
    static let felt = Color(red: 0xD2 / 255, green: 0x29 / 255, blue: 0x3A / 255)
    static let feltEdge = Color(red: 0x96 / 255, green: 0x18 / 255, blue: 0x2A / 255)
    static let violet = Color(red: 0x6F / 255, green: 0x5B / 255, blue: 0xD8 / 255)
    static let violetEdge = Color(red: 0x4B / 255, green: 0x3A / 255, blue: 0xA6 / 255)
    static let leaf = Color(red: 0x16 / 255, green: 0x98 / 255, blue: 0x6C / 255)
    static let leafEdge = Color(red: 0x0E / 255, green: 0x6B / 255, blue: 0x4B / 255)
    static let gold = Color(red: 0xFF / 255, green: 0xD2 / 255, blue: 0x5E / 255)
    static let goldEdge = Color(red: 0xC2 / 255, green: 0x93 / 255, blue: 0x2A / 255)
    static let lock = Color(red: 0xA4 / 255, green: 0xA8 / 255, blue: 0xB6 / 255)

    // Nombres que usan las pantallas interiores
    static let purple = dynamic(0x6F5BD8, 0xA396F2)
    static let purpleDark = ink
    static let purpleSoft = dynamic(0xE8E4FA, 0x3A3558)
    static let green = dynamic(0x16986C, 0x3DBE93)
    static let greenSoft = dynamic(0xDDF3EB, 0x173D31)
    static let greenText = dynamic(0x0E6B4B, 0x9FE1CB)
    static let amberSoft = dynamic(0xFFEFC4, 0x3D2D12)
    static let amberText = dynamic(0x6A4A00, 0xFAC775)
    static let line = staffLine
    static let red = dynamic(0xC4202F, 0xF0717C)

    static func levelColor(_ level: LibraryLevel) -> Color {
        switch level {
        case .beginner: return leaf
        case .elementary: return Color(red: 0x2F / 255, green: 0x6F / 255, blue: 0xB5 / 255)
        case .intermediate: return violet
        case .advanced: return felt
        }
    }
}

// MARK: - Formas de tecla

/// Colores de una tecla: la cara, el borde de abajo y el texto
struct KeyTone {
    let face: Color
    let edge: Color
    let text: Color

    static let red = KeyTone(face: Theme.felt, edge: Theme.feltEdge, text: .white)
    static let white = KeyTone(face: Theme.card, edge: Theme.cardEdge, text: Theme.ink)
    /// Blanca encima de una tarjeta blanca
    static let soft = KeyTone(face: Theme.background, edge: Theme.cardEdge, text: Theme.ink)
    static let green = KeyTone(face: Theme.leaf, edge: Theme.leafEdge, text: .white)
    static let purple = KeyTone(face: Theme.violet, edge: Theme.violetEdge, text: .white)
    static let yellow = KeyTone(face: Theme.gold, edge: Theme.goldEdge, text: Theme.ebony)
    static let dark = KeyTone(face: Theme.ebonyKey, edge: .black, text: .white)
    /// La elegida en un grupo de opciones
    static let selected = KeyTone(face: Theme.ink, edge: Theme.inkEdge, text: Theme.background)
    /// Blanca sobre fondo negro
    static let ivory = KeyTone(face: .white, edge: Theme.lock, text: Theme.ebony)
}

/// Fondo de tecla de piano: un borde macizo debajo que se hunde al pulsar
struct KeyShape: ViewModifier {
    let tone: KeyTone
    var radius: CGFloat = 18
    var edge: CGFloat = 5
    var pressed = false
    /// Como una tecla de verdad: recta por arriba
    var flatTop = false

    func body(content: Content) -> some View {
        let top = flatTop ? 0 : radius
        let shape = UnevenRoundedRectangle(topLeadingRadius: top, bottomLeadingRadius: radius,
                                           bottomTrailingRadius: radius, topTrailingRadius: top, style: .continuous)
        content
            .background(tone.face, in: shape)
            .offset(y: pressed ? edge - 1 : 0)
            .background(shape.fill(tone.edge).offset(y: edge))
            .padding(.bottom, edge)
    }
}

extension View {
    func keyShape(_ tone: KeyTone, radius: CGFloat = 18, edge: CGFloat = 5, pressed: Bool = false, flatTop: Bool = false) -> some View {
        modifier(KeyShape(tone: tone, radius: radius, edge: edge, pressed: pressed, flatTop: flatTop))
    }

    /// Letra redonda y gorda de los títulos
    func heavy(_ style: Font.TextStyle) -> some View {
        font(.system(style, design: .rounded, weight: .black))
    }

    func strong(_ style: Font.TextStyle) -> some View {
        font(.system(style, design: .rounded, weight: .bold))
    }
}

/// Botón con forma de tecla
struct KeyButtonStyle: ButtonStyle {
    var tone: KeyTone = .red
    var height: CGFloat = 56
    var radius: CGFloat = 18
    var edge: CGFloat = 5
    var font: Font.TextStyle = .title3
    var fill = true
    var flatTop = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(font, design: .rounded, weight: .black))
            // Los botones pequeños, en una línea: una palabra larga se encoge, no se parte
            .lineLimit(fill && height < 50 ? 1 : 2)
            .minimumScaleFactor(0.6)
            .multilineTextAlignment(.center)
            .foregroundStyle(tone.text)
            .padding(.horizontal, 10)
            .frame(maxWidth: fill ? .infinity : nil, minHeight: height)
            .keyShape(tone, radius: radius, edge: edge, pressed: configuration.isPressed, flatTop: flatTop)
            .opacity(enabled ? 1 : 0.45)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

/// Botón grande de las pantallas interiores, ahora con forma de tecla
struct PillButtonStyle: ButtonStyle {
    var color: Color = Theme.felt

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .black))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(color, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .offset(y: configuration.isPressed ? 4 : 0)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(color)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.black.opacity(0.32)))
                    .offset(y: 5)
            }
            .padding(.bottom, 5)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

/// Tarjeta blanca con el canto de una tecla
struct SoftCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .keyShape(.white, radius: 26, edge: 6)
    }
}

extension View {
    func softCard() -> some View { modifier(SoftCard()) }

    /// Tarjeta blanca con el margen que se le diga
    func card(padding: CGFloat) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity)
            .keyShape(.white, radius: 26, edge: 6)
    }

    /// Fondo de la app para listas y pantallas
    func themedBackground() -> some View {
        scrollContentBackground(.hidden).background(Theme.background)
    }
}

/// Cabecera negra con el fieltro rojo debajo
struct EbonyHeader<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.ebony.ignoresSafeArea(edges: .top))
            .overlay(alignment: .bottom) { Rectangle().fill(Theme.felt).frame(height: 5) }
            .environment(\.colorScheme, .dark)
    }
}

/// Teclado pegado abajo, sobre ébano y con el fieltro rojo
struct KeyboardDock<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, 6)
            .padding(.bottom, 10)
            .padding(.top, 5)
            .frame(maxWidth: .infinity)
            .background(Theme.ebony.ignoresSafeArea(edges: .bottom))
            .overlay(alignment: .top) { Rectangle().fill(Theme.felt).frame(height: 5) }
    }
}

/// Barra fina de avance
struct KeyProgress: View {
    let value: Double
    var color: Color = Theme.leaf
    var track: Color = Theme.track
    var height: CGFloat = 14

    var body: some View {
        GeometryReader { geo in
            Capsule().fill(track)
                .overlay(alignment: .leading) {
                    Capsule().fill(color).frame(width: max(0, min(1, value)) * geo.size.width)
                }
        }
        .frame(height: height)
        .animation(.easeOut(duration: 0.3), value: value)
        .accessibilityElement()
        .accessibilityLabel(L("Avance"))
        .accessibilityValue(L("{0} por ciento", Int(max(0, min(1, value)) * 100)))
    }
}

/// Botón redondo de icono (volver, cerrar, profe…)
struct RoundIconButton: View {
    let symbol: String
    let label: String
    var filled = false
    var onDark = false
    let action: () -> Void

    var body: some View {
        Button(action: action) { RoundIcon(symbol: symbol, filled: filled, onDark: onDark) }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
    }
}

struct RoundIcon: View {
    let symbol: String
    var filled = false
    var onDark = false

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .black, design: .rounded))
            .foregroundStyle(onDark ? Color.white : filled ? Theme.ink : Theme.grey)
            .frame(width: 44, height: 44)
            .background(filled ? (onDark ? Theme.ebonyKey : Theme.card) : Color.clear, in: Circle())
            .contentShape(Rectangle())
    }
}

/// Tres estrellas
struct StarRow: View {
    let stars: Int
    var size: CGFloat = 26
    var empty: Color = Theme.track

    var body: some View {
        HStack(spacing: size * 0.12) {
            ForEach(1...3, id: \.self) { i in
                Image(systemName: "star.fill")
                    .font(.system(size: size))
                    .foregroundStyle(i <= stars ? Theme.gold : empty)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(L("{0} de 3 estrellas", stars))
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
