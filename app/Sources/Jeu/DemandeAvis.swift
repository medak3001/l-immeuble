import StoreKit
import UIKit

/// Demande de note App Store (17/12, accord de Mohamed) : les notes et avis comptent dans le classement de recherche d'Apple.
/// Règles : jamais au lancement, seulement après une réussite ; à partir de la `seuil`-ième ; une seule fois par version.
/// Apple décide seul d'afficher ou non la fenêtre (3 fois par an au plus). Aucune donnée ne sort de l'appareil.
enum DemandeAvis {
    static func reussite(seuil: Int = 3, delai: Double = 2.0) {
        let d = UserDefaults.standard, a = ProcessInfo.processInfo.arguments
        let n = d.integer(forKey: "avis_reussites") + 1
        d.set(n, forKey: "avis_reussites")
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        guard n >= seuil, d.string(forKey: "avis_version") != v else { return }
        #if DEBUG
        // en développement et pendant les essais automatiques la fenêtre s'afficherait à chaque fois : seulement sur demande
        guard a.contains("-avisTest") else { return }
        #else
        guard !a.contains("-sansAvis") else { return }
        #endif
        d.set(v, forKey: "avis_version")
        DispatchQueue.main.asyncAfter(deadline: .now() + delai) {
            guard let s = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }) else { return }
            if #available(iOS 16.0, *) { AppStore.requestReview(in: s) } else { SKStoreReviewController.requestReview(in: s) }
        }
    }
}
