import SwiftUI

/// Visita guiada: cómo funciona la app en cuatro pantallas
struct AppTourView: View {
    var onFinish: () -> Void
    @State private var page = 0

    private struct Stop {
        let symbol: String
        let color: Color
        let title: String
        let text: String
    }

    private let stops: [Stop] = [
        Stop(symbol: "checklist", color: Theme.green, title: "Cada día, tu plan",
             text: "En Inicio tienes «Tu plan de hoy»: una lección, el reto de lectura, un entrenador de un minuto y tu pieza. Unos 15 minutos. Marca cada cosa y mantén la racha."),
        Stop(symbol: "graduationcap.fill", color: Theme.purple, title: "Aprende paso a paso",
             text: "En Aprender está todo el temario: leer notas, técnica, ritmo, acordes, escalas, oído e improvisación. Y las piezas clásicas, con clase guiada: verás dónde va cada dedo con las manos animadas."),
        Stop(symbol: "hand.tap.fill", color: Theme.levelColor(.intermediate), title: "Tócala tú",
             text: "En las animaciones de manos pulsa «Tócala tú»: la app espera a que toques cada nota, en la pantalla o en tu piano (te escucha por el micrófono)."),
        Stop(symbol: "bubble.left.and.text.bubble.right.fill", color: Theme.levelColor(.advanced), title: "Y si te atascas, pregunta",
             text: "El profe responde tus dudas de técnica y teoría. En Herramientas tienes metrónomo, grabadora, entrenadores y un diccionario de música."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                ForEach(Array(stops.enumerated()), id: \.offset) { index, stop in
                    VStack(spacing: 22) {
                        Spacer()
                        Image(systemName: stop.symbol)
                            .font(.system(size: 54, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 130, height: 130)
                            .background(stop.color, in: Circle())
                        Text(stop.title)
                            .font(.title.weight(.bold))
                            .foregroundStyle(Theme.purpleDark)
                            .multilineTextAlignment(.center)
                        Text(stop.text)
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 28)
                        Spacer()
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button(page < stops.count - 1 ? "Siguiente" : "¡A tocar!") {
                if page < stops.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    onFinish()
                }
            }
            .buttonStyle(PillButtonStyle(color: page < stops.count - 1 ? Theme.purple : Theme.green))
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
            if page < stops.count - 1 {
                Button("Saltar") { onFinish() }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)
            }
        }
        .themedBackground()
        .fontDesign(.rounded)
    }
}
