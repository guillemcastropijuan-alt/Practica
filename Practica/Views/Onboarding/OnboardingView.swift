import SwiftUI

/// Bienvenida la primera vez: qué es la app, tu nivel y cuánto quieres practicar
struct OnboardingView: View {
    @Environment(Store.self) private var store
    @State private var page = 0
    @State private var name = ""
    @State private var level = 1
    @State private var goal = 15
    @State private var reading = 0

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $page) {
                welcome.tag(0)
                levelPage.tag(1)
                readingPage.tag(2)
                goalPage.tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button(page < 3 ? "Siguiente" : "Empezar a tocar") {
                if page < 3 {
                    withAnimation { page += 1 }
                } else {
                    finish()
                }
            }
            .buttonStyle(PillButtonStyle())
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .fontDesign(.rounded)
    }

    private var welcome: some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                Circle().fill(Theme.purpleSoft).frame(width: 170, height: 170)
                Circle().fill(Theme.purple).frame(width: 120, height: 120)
                Image(systemName: "pianokeys").font(.system(size: 50, weight: .bold)).foregroundStyle(.white)
            }
            Text("Bienvenido a Práctica")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
                .multilineTextAlignment(.center)
            Text("Aprende piano paso a paso con obras clásicas, escúchalas a tu ritmo y ve cómo mejoras cada día.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            TextField("¿Cómo te llamas? (opcional)", text: $name)
                .textInputAutocapitalization(.words)
                .padding(14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 30)
            Spacer()
            Spacer()
        }
    }

    private var levelPage: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("¿Cuánto sabes tocar?")
                .font(.title.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
            Text("Así empezamos por las lecciones que te tocan. Puedes cambiarlo cuando quieras.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            VStack(spacing: 10) {
                option(1, "Nunca he tocado", "Empiezo desde cero", "sparkles")
                option(2, "Sé lo básico", "Leo notas y toco piezas sencillas", "music.note")
                option(3, "Toco desde hace tiempo", "Piezas clásicas de nivel medio", "music.quarternote.3")
                option(4, "Toco bastante bien", "Quiero obras de concierto", "star.fill")
            }
            .padding(.horizontal, 24)
            Spacer()
            Spacer()
        }
    }

    private func option(_ value: Int, _ title: String, _ subtitle: String, _ icon: String) -> some View {
        Button {
            level = value
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(level == value ? Color.white : Theme.purple)
                    .frame(width: 44, height: 44)
                    .background(level == value ? Theme.purple : Theme.purpleSoft, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if level == value {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.purple).font(.title3)
                }
            }
            .padding(12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(level == value ? Theme.purple : Color.clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var readingPage: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("¿Sabes leer partituras?")
                .font(.title.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
            Text("Si no, empezamos por aprender las notas y el ritmo antes de tu primera obra.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            VStack(spacing: 10) {
                readingOption(0, "No, nada", "Quiero aprender desde las notas", "questionmark.circle")
                readingOption(1, "Un poco", "Me cuesta, quiero repasar", "book")
                readingOption(2, "Sí, leo bien", "Ir directo a las obras", "checkmark.circle")
            }
            .padding(.horizontal, 24)
            Spacer()
            Spacer()
        }
    }

    private func readingOption(_ value: Int, _ title: String, _ subtitle: String, _ icon: String) -> some View {
        Button {
            reading = value
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(reading == value ? Color.white : Theme.purple)
                    .frame(width: 44, height: 44)
                    .background(reading == value ? Theme.purple : Theme.purpleSoft, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if reading == value {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.purple).font(.title3)
                }
            }
            .padding(12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(reading == value ? Theme.purple : Color.clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
    }

    private var goalPage: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("¿Cuánto quieres tocar al día?")
                .font(.title.weight(.bold))
                .foregroundStyle(Theme.purpleDark)
                .multilineTextAlignment(.center)
            Text("Poco cada día funciona mejor que mucho un día suelto.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            HStack(spacing: 10) {
                ForEach([10, 15, 30, 45], id: \.self) { minutes in
                    Button {
                        goal = minutes
                    } label: {
                        VStack(spacing: 4) {
                            Text("\(minutes)").font(.title.weight(.bold))
                            Text("min").font(.caption)
                        }
                        .foregroundStyle(goal == minutes ? Color.white : Theme.purpleDark)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(goal == minutes ? Theme.purple : Theme.card,
                                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            Text(goalText)
                .font(.subheadline)
                .foregroundStyle(Theme.purple)
            Spacer()
            Spacer()
        }
    }

    private var goalText: String {
        switch goal {
        case 10: return "Tranquilo: perfecto para empezar"
        case 15: return "Un buen ritmo para avanzar"
        case 30: return "En serio: vas a notar el cambio"
        default: return "Intenso: ¡a por todas!"
        }
    }

    private func finish() {
        store.updateSettings {
            $0.userName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            $0.learningLevel = level
            $0.dailyGoalMinutes = goal
            $0.onboardingDone = true
            // Sin lectura (o si nunca ha tocado): primero los primeros pasos
            $0.needsFoundations = reading < 2 || level == 1
        }
        store.saveNow()
    }
}
