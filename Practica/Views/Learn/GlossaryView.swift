import SwiftUI

/// Diccionario musical con buscador
struct GlossaryView: View {
    @State private var search = ""

    private var results: [Glossary.Term] {
        let q = search.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "es_ES"))
        guard !q.isEmpty else { return Glossary.terms }
        return Glossary.terms.filter {
            ($0.word + " " + $0.meaning).folding(options: [.diacriticInsensitive, .caseInsensitive],
                                                  locale: Locale(identifier: "es_ES")).contains(q)
        }
    }

    var body: some View {
        List {
            ForEach(results) { term in
                VStack(alignment: .leading, spacing: 4) {
                    Text(term.word).font(.headline).foregroundStyle(Theme.purpleDark)
                    Text(term.meaning).font(.subheadline)
                }
                .padding(.vertical, 2)
            }
            if results.isEmpty {
                Text("No está en el diccionario. Pregúntaselo al profe.")
                    .foregroundStyle(.secondary)
            }
        }
        .searchable(text: $search, prompt: "Buscar una palabra")
        .navigationTitle("Diccionario")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                AskTutorButton().labelStyle(.iconOnly)
            }
        }
    }
}
