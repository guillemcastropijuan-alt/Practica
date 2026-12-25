import SwiftUI

/// Diccionario musical con buscador
struct GlossaryView: View {
    @State private var search = ""

    private var results: [Glossary.Term] {
        let q = search.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Language.locale)
        guard !q.isEmpty else { return Glossary.sorted }
        return Glossary.sorted.filter {
            ($0.word + " " + $0.meaning).folding(options: [.diacriticInsensitive, .caseInsensitive],
                                                  locale: Language.locale).contains(q)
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
                Text(L("No está en el diccionario. Pregúntaselo al profe."))
                    .foregroundStyle(.secondary)
            }
        }
        .searchable(text: $search, prompt: L("Buscar una palabra"))
        .navigationTitle(L("Diccionario"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                AskTutorButton().labelStyle(.iconOnly)
            }
        }
    }
}
