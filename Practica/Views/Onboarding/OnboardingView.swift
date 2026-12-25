import SwiftUI

/// Bienvenida: una sola pregunta y a tocar
struct OnboardingView: View {
    @Environment(Store.self) private var store

    var body: some View {
        VStack(spacing: 0) {
            keys
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(L("¿Cuánto piano sabes?")).heavy(.largeTitle).accessibilityAddTraits(.isHeader)
                    VStack(spacing: 14) {
                        option(L("Nada"), L("Desde cero"), level: 1, part: 1)
                        option(L("Un poco"), L("Leo algunas notas"), level: 2, part: 3)
                        option(L("Bastante"), L("Ya toco piezas"), level: 3, part: 6)
                    }
                    Text(L("Con esto elijo por dónde empiezas. Lo puedes cambiar cuando quieras."))
                        .strong(.callout)
                        .foregroundStyle(Theme.grey)
                }
                .padding(24)
                .padding(.top, 8)
            }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.background.ignoresSafeArea())
    }

    private var keys: some View {
        let tones: [(KeyTone, CGFloat)] = [(.ivory, 130), (.yellow, 165), (.ivory, 140), (.purple, 110), (.ivory, 150), (.green, 175)]
        return HStack(alignment: .top, spacing: 8) {
            ForEach(tones.indices, id: \.self) { i in
                Color.clear
                    .frame(maxWidth: .infinity)
                    .frame(height: tones[i].1)
                    .keyShape(tones[i].0, radius: 14, edge: 7, flatTop: true)
            }
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .frame(height: 215, alignment: .top)
        .background(Theme.ebony.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.felt).frame(height: 5) }
        .accessibilityHidden(true)
    }

    private func option(_ title: String, _ subtitle: String, level: Int, part: Int) -> some View {
        Button {
            store.updateSettings {
                $0.learningLevel = level
                $0.needsFoundations = level == 1
                $0.startPart = part
                $0.dailyGoalMinutes = 15
                $0.onboardingDone = true
                $0.tourDone = true
            }
            store.saveNow()
        } label: {
            HStack {
                Text(title).heavy(.title3)
                Spacer()
                Text(subtitle).strong(.subheadline).opacity(0.7)
            }
            .padding(.horizontal, 10)
        }
        .buttonStyle(KeyButtonStyle(tone: .white, height: 72, radius: 20, edge: 6))
    }
}
