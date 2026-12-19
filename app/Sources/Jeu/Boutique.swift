import Foundation
import StoreKit

/// Achat unique (partie 13) : jours 11 à 30, les 3 difficultés et toutes les fins. Le prix vient de StoreKit, jamais écrit dans le code.
@MainActor @Observable
final class Boutique {
    static let shared = Boutique()
    static let produitID = "immeuble.hiver.complet"
    /// builds de test (TestFlight) entièrement débloqués ; METTRE false pour la version finale App Store
    static let buildTest = false
    /// Sortie gratuite (décision de Mohamed, 19/12) : tout est débloqué et l'achat n'apparaît nulle part.
    /// Le code d'achat reste en place : le jour où l'appli devient payante (achat intégré), il suffit de mettre false.
    static let gratuit = true

    private(set) var produit: Product?
    private(set) var debloque = UserDefaults.standard.bool(forKey: "hiverComplet")
    var enCours = false
    var erreur: String?

    var prix: String? { produit?.displayPrice }

    func demarrer() async {
        if ProcessInfo.processInfo.arguments.contains("-reset") { definir(false) }
        Task { for await maj in Transaction.updates { if case .verified(let t) = maj { await traiter(t); await t.finish() } } }
        produit = try? await Product.products(for: [Boutique.produitID]).first
        await verifierDroits()
    }

    func verifierDroits() async {
        var ok = false
        for await r in Transaction.currentEntitlements {
            if case .verified(let t) = r, t.productID == Boutique.produitID, t.revocationDate == nil { ok = true }
        }
        // hors ligne, un achat déjà fait reste acquis (mode avion, partie 14)
        if ok { definir(true) }
    }

    private func traiter(_ t: Transaction) async { if t.productID == Boutique.produitID { definir(t.revocationDate == nil) } }
    private func definir(_ v: Bool) { debloque = v; UserDefaults.standard.set(v, forKey: "hiverComplet") }

    func acheter() async {
        guard let p = produit else { erreur = "indisponible"; return }
        enCours = true; defer { enCours = false }
        do {
            switch try await p.purchase() {
            case .success(let v): if case .verified(let t) = v { definir(true); await t.finish() }
            default: break
            }
        } catch { erreur = error.localizedDescription }
    }

    func restaurer() async {
        enCours = true; defer { enCours = false }
        try? await AppStore.sync()
        await verifierDroits()
    }
}
