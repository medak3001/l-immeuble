import SwiftUI
import MoteurImmeuble

@main
struct ImmeubleApp: App {
    var body: some Scene { WindowGroup { Racine() } }
}

/// racine : l'accueil ou la partie ; sauvegarde automatique après chaque action (Jeu.enregistrer)
struct Racine: View {
    @State private var jeu: Jeu? = Racine.demarrage()
    @State private var enJeu = false
    @AppStorage("langueJeu") private var langue = Langue.courante.rawValue

    static func demarrage() -> Jeu? {
        let a = ProcessInfo.processInfo.arguments
        if a.contains("-reset") { Jeu.effacer(); Carnet.effacer(); UserDefaults.standard.removeObject(forKey: "unHiverJoue"); for g in ["journee", "soir"] { UserDefaults.standard.removeObject(forKey: "guide_\(g)") } }
        if let i = a.firstIndex(of: "-graine"), i + 1 < a.count, let g = Int32(a[i + 1]) {
            let m = a.firstIndex(of: "-mode").flatMap { Mode(rawValue: a[$0 + 1]) } ?? .normal
            let j = Jeu.nouvelle(mode: m, premiere: !a.contains("-pasPremiere"), graine: g)
            if let k = a.firstIndex(of: "-metal"), k + 1 < a.count, let n = Int(a[k + 1]) { j.s.pieces = n; j.enregistrer() }
            if let k = a.firstIndex(of: "-frais"), k + 1 < a.count, let n = Int(a[k + 1]) { var c = j.x.c; c.frais = n; j.x.c = c; j.s.vivres += n; j.enregistrer() }
            return j
        }
        return Jeu.charger()
    }

    var body: some View {
        Group {
            if enJeu, let j = jeu {
                JeuVue(accueil: { j.enregistrer(); enJeu = false }).environment(j)
            } else {
                AccueilVue(partie: jeu, continuer: { enJeu = true }, nouvelHiver: { m, atout, defi in
                    jeu = Jeu.nouvelle(mode: m, premiere: !UserDefaults.standard.bool(forKey: "unHiverJoue"), graine: defi.map(Carnet.graineDuJour), atout: atout, defi: defi); enJeu = true
                })
            }
        }
        .id(langue)
        .preferredColorScheme(.dark)
        .task { await Boutique.shared.demarrer() }
        .onAppear {
            let a = ProcessInfo.processInfo.arguments
            if a.contains("-enJeu") && jeu != nil { enJeu = true }
            // capture de l'écran d'achat pour la revue App Store (jamais utilisé en jeu)
            if a.contains("-ecranAchat"), let j = jeu { j.phase = .achat; enJeu = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: .retourAccueil)) { _ in jeu = Jeu.charger(); enJeu = false }
    }
}
