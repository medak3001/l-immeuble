import Foundation
import MoteurImmeuble

/// Le carnet : ce qui reste d'un hiver à l'autre (17/12). Tout est sur l'appareil, rien n'est envoyé.
struct Carnet: Codable {
    var flocons = 0
    var hivers = 0
    var meilleur: [String: Int] = [:]      // meilleur score par mode
    var etoiles: [String: Int] = [:]       // meilleures étoiles par mode
    var fins: [String] = []
    var souvenirs: [String] = []           // voisins dont on a tenu une demande
    var curios: [String] = []              // objets trouvés en ville
    var defis: [String: Int] = [:]         // date → meilleur score du défi du jour

    /// atouts de départ, débloqués avec les flocons cumulés
    static let seuils: [(String, Int)] = [("bois", 2), ("vivres", 5), ("outils", 9), ("raquettes", 14), ("radio", 20)]
    var atouts: [String] { Carnet.seuils.filter { flocons >= $0.1 }.map(\.0) }
    var prochain: (String, Int)? { Carnet.seuils.first { flocons < $0.1 } }

    static let fichier = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("carnet.json")
    static func charger() -> Carnet {
        if ProcessInfo.processInfo.arguments.contains("-carnetPlein") { var c = Carnet(); c.flocons = 30; c.hivers = 4; c.fins = ["fidele", "murs"]; c.souvenirs = ["lila", "bako", "odile"]; c.curios = ["curio_parc_0"]; c.etoiles = ["doux": 3, "normal": 2]; c.meilleur = ["doux": 1420, "normal": 1810]; return c }
        guard let d = try? Data(contentsOf: fichier), let c = try? JSONDecoder().decode(Carnet.self, from: d) else { return Carnet() }
        return c
    }
    func enregistrer() { if let d = try? JSONEncoder().encode(self) { try? d.write(to: Carnet.fichier, options: .atomic) } }
    static func effacer() { try? FileManager.default.removeItem(at: fichier) }

    @MainActor static func inscrire(_ jeu: Jeu) -> GainsCarnet {
        var c = charger()
        let avant = c.atouts
        let m = jeu.s.mode.rawValue, sc = MoteurImmeuble.score(jeu.s, jeu.x), et = MoteurImmeuble.etoiles(jeu.s), fl = MoteurImmeuble.flocons(jeu.s)
        let record = sc > (c.meilleur[m] ?? 0)
        c.hivers += 1; c.flocons += fl
        c.meilleur[m] = max(c.meilleur[m] ?? 0, sc); c.etoiles[m] = max(c.etoiles[m] ?? 0, et)
        if et >= 1 { DemandeAvis.reussite(seuil: 2) }   // note App Store : apres le 2e hiver reussi, une fois par version
        let fin = jeu.s.fin.rawValue
        let finNouvelle = !c.fins.contains(fin); if finNouvelle { c.fins.append(fin) }
        for q in jeu.x.souvenirs where !c.souvenirs.contains(q) { c.souvenirs.append(q) }
        for q in jeu.x.curios where !c.curios.contains(q) { c.curios.append(q) }
        if let d = jeu.defi { c.defis[d] = max(c.defis[d] ?? 0, sc) }
        c.enregistrer()
        return GainsCarnet(score: sc, etoiles: et, flocons: fl, record: record, finNouvelle: finNouvelle, atouts: c.atouts.filter { !avant.contains($0) })
    }

    // MARK: défi du jour : la même graine pour tout le monde, un jour donné
    static func cleDuJour(_ d: Date = Date()) -> String { let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian); f.dateFormat = "yyyy-MM-dd"; return f.string(from: d) }
    static func graineDuJour(_ cle: String) -> Int32 { Int32(cle.replacingOccurrences(of: "-", with: "")) ?? 20261217 }
    /// jours de suite avec un défi terminé (aujourd'hui ou hier compris)
    var serie: Int {
        var n = 0; var d = Date(); let cal = Calendar(identifier: .gregorian)
        if defis[Carnet.cleDuJour(d)] == nil { d = cal.date(byAdding: .day, value: -1, to: d)! }
        while defis[Carnet.cleDuJour(d)] != nil { n += 1; d = cal.date(byAdding: .day, value: -1, to: d)! }
        return n
    }
}

struct GainsCarnet { let score: Int, etoiles: Int, flocons: Int; let record: Bool, finNouvelle: Bool; let atouts: [String] }
