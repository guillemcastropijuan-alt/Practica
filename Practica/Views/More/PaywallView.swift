import SwiftUI

struct PaywallView: View {
    var highlight: ProFeature? = nil
    @Environment(ProStore.self) private var pro
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(Color.accentColor.gradient)
                        .padding(.top, 20)
                    VStack(spacing: 6) {
                        Text(L("Práctica Pro")).font(.largeTitle.weight(.bold))
                        Text(L("Un solo pago. Sin suscripciones."))
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 10) {
                        ForEach(ProFeature.allCases) { feature in
                            HStack(alignment: .top, spacing: 14) {
                                Image(systemName: feature.symbol)
                                    .font(.title3)
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(feature.title).font(.headline)
                                    Text(feature.detail).font(.subheadline).foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(14)
                            .background(feature == highlight ? Color.accentColor.opacity(0.12) : Color(.secondarySystemGroupedBackground),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }

                    if pro.isPro {
                        Label(pro.isSideloadBuild ? L("Versión de prueba: todo desbloqueado") : L("Ya tienes Práctica Pro. ¡Gracias!"),
                              systemImage: "checkmark.seal.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                    } else {
                        Button {
                            Task { await pro.purchase() }
                        } label: {
                            Group {
                                if pro.isWorking {
                                    ProgressView()
                                } else {
                                    Text(pro.priceText.isEmpty ? L("Desbloquear Práctica Pro") : L("Desbloquear por {0}", pro.priceText))
                                }
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(pro.isWorking)

                        Button(L("Restaurar compras")) {
                            Task { await pro.restore() }
                        }
                        .disabled(pro.isWorking)
                    }

                    if pro.isSideloadBuild {
                        Text(L("Has instalado la app con Sideloadly, así que todo está desbloqueado. La compra funcionará cuando la app esté en el App Store."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    Text(L("Lo básico es gratis para siempre: sesiones, piezas, metrónomo, objetivo, racha y estadísticas de la semana. Tus datos nunca se bloquean."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Cerrar")) { dismiss() }
                }
            }
            .alert(L("Práctica Pro"), isPresented: messageBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(pro.message ?? "")
            }
        }
    }

    private var messageBinding: Binding<Bool> {
        Binding(get: { pro.message != nil }, set: { if !$0 { pro.message = nil } })
    }
}
