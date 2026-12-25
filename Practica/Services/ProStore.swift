import Foundation
import Observation
import StoreKit

/// Funciones de Práctica Pro. Para cambiar qué es gratis y qué es Pro, solo hay que tocar este archivo.
enum ProFeature: String, CaseIterable, Identifiable {
    case library, scores, unlimitedRoutines, unlimitedRecordings, fullStats

    var id: String { rawValue }

    var title: String {
        switch self {
        case .library: return L("Biblioteca completa con clases")
        case .scores: return L("Partituras en cada pieza")
        case .unlimitedRoutines: return L("Rutinas ilimitadas")
        case .unlimitedRecordings: return L("Grabaciones ilimitadas")
        case .fullStats: return L("Calendario y estadísticas completas")
        }
    }

    var detail: String {
        switch self {
        case .library: return L("Más de 900 obras clásicas en cuatro niveles, cada una con su clase paso a paso.")
        case .scores: return L("Adjunta PDF o fotos y léelas mientras practicas.")
        case .unlimitedRoutines: return L("Crea todas las rutinas por bloques que quieras.")
        case .unlimitedRecordings: return L("Graba todas tus sesiones y escucha cómo mejoras.")
        case .fullStats: return L("Meses, años, tiempo por pieza, qué trabajas y el calendario del año.")
        }
    }

    var symbol: String {
        switch self {
        case .library: return "books.vertical.fill"
        case .scores: return "doc.richtext"
        case .unlimitedRoutines: return "list.bullet.rectangle"
        case .unlimitedRecordings: return "waveform"
        case .fullStats: return "calendar"
        }
    }
}

/// La versión para Sideloadly se compila con SIDELOAD (ver .github/workflows/build.yml)
enum BuildConfig {
    #if SIDELOAD
    static let isSideload = true
    #else
    static let isSideload = false
    #endif
}

enum FreeLimits {
    static let routines = 1
    static let recordings = 10
}

/// Compra única "Práctica Pro" con StoreKit 2.
/// En la versión que instalas con Sideloadly (compilada con SIDELOAD) todo está desbloqueado,
/// porque sin App Store no se puede comprar.
@MainActor
@Observable
final class ProStore {
    static let productID = "com.guillem.practica.pro"

    private(set) var isPro: Bool
    private(set) var product: Product? = nil
    private(set) var isWorking = false
    var message: String? = nil
    let isSideloadBuild: Bool

    @ObservationIgnored private var updatesTask: Task<Void, Never>? = nil

    init() {
        isSideloadBuild = BuildConfig.isSideload
        isPro = BuildConfig.isSideload || UserDefaults.standard.bool(forKey: "pro.desbloqueado")
        guard !BuildConfig.isSideload else { return }
        updatesTask = Task { [weak self] in
            for await update in StoreKit.Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    await self?.refresh()
                }
            }
        }
        Task { [weak self] in
            await self?.refresh()
            await self?.loadProduct()
        }
    }

    func canUse(_ feature: ProFeature) -> Bool { isPro }

    var priceText: String { product?.displayPrice ?? "" }

    func loadProduct() async {
        guard !isSideloadBuild else { return }
        do {
            product = try await Product.products(for: [Self.productID]).first
        } catch {
            product = nil
        }
    }

    func refresh() async {
        guard !isSideloadBuild else { return }
        var owned = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productID, t.revocationDate == nil {
                owned = true
            }
        }
        isPro = owned
        UserDefaults.standard.set(owned, forKey: "pro.desbloqueado")
    }

    func purchase() async {
        guard !isSideloadBuild else { return }
        if product == nil { await loadProduct() }
        guard let product else {
            message = L("La compra no está disponible ahora mismo. Inténtalo más tarde.")
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let t) = verification {
                    await t.finish()
                    isPro = true
                    UserDefaults.standard.set(true, forKey: "pro.desbloqueado")
                } else {
                    message = L("No se ha podido verificar la compra.")
                }
            case .pending:
                message = L("La compra está pendiente de aprobación.")
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = L("Error en la compra: {0}", error.localizedDescription)
        }
    }

    func restore() async {
        guard !isSideloadBuild else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await AppStore.sync()
        } catch {
            message = L("No se han podido restaurar las compras.")
        }
        await refresh()
        if !isPro && message == nil { message = L("No hay ninguna compra de Práctica Pro en esta cuenta.") }
    }
}
