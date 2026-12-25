import Foundation

/// El idioma de la app. Los textos se escriben en castellano en el código y cada idioma trae
/// una tabla «castellano → traducción» en Idiomas/textos-xx.json; lo que falte se ve en castellano.
enum Language {
    static let code: String = {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "idioma") { return forced }
        #endif
        let first = Bundle.main.preferredLocalizations.first ?? "en"
        return String(first.prefix(2))
    }()

    static let isSpanish = code == "es"

    fileprivate static let table: [String: String] = {
        guard !isSpanish, let url = Bundle.main.url(forResource: "textos-\(code)", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }()

    /// Fechas y números: los del iPhone si están en el mismo idioma que la app
    static let locale: Locale = {
        let device = Locale.current
        if device.language.languageCode?.identifier == code { return device }
        return Locale(identifier: ["es": "es_ES", "en": "en_US", "fr": "fr_FR", "de": "de_DE", "it": "it_IT", "pt": "pt_BR"][code] ?? code)
    }()

    /// Do-re-mi en latín; C-D-E en inglés y alemán (donde el si es H)
    static let usesLetters = code == "en" || code == "de"

    /// Nombre en inglés, para pedirle a la IA que conteste en él
    static let englishName = Locale(identifier: "en").localizedString(forLanguageCode: code) ?? "English"

    static var tableCount: Int { table.count }
}

/// El texto en el idioma de la app. Los huecos son {0}, {1}…, y cada idioma puede cambiarlos de sitio.
func L(_ text: String, _ values: Any...) -> String {
    let format = Language.table[text] ?? text
    guard !values.isEmpty else { return format }
    var out = ""
    var rest = Substring(format)
    while let open = rest.firstIndex(of: "{") {
        out += rest[..<open]
        let after = rest.index(after: open)
        if let close = rest[after...].firstIndex(of: "}"), let i = Int(rest[after..<close]), values.indices.contains(i) {
            out += "\(values[i])"
            rest = rest[rest.index(after: close)...]
        } else {
            out += "{"
            rest = rest[after...]
        }
    }
    return out + rest
}

extension String {
    /// En mitad de una frase: «do» en castellano, pero «C» en inglés y los nombres alemanes con mayúscula
    var inSentence: String { Language.usesLetters ? self : lowercased() }
}
