import Foundation
import SwiftUI
import MoteurImmeuble

/// Le déroulé d'une journée (cahier des charges, partie 4) : matin → (pillards) → (événement) → journée (3 actions) → soir → nuit → bilan
enum Phase: String, Codable {
    case ouverture, matin, pillards, evenement, journee, soir, bilan, achat, fin
}

struct Sauvegarde: Codable {
    var partie: Partie
    var phase: Phase
    var feuxHier: [Int]
    var premiere: Bool
    var dernierBilan: BilanCodable?
    var journal: [String]
    var demontesJour1: [Int]
}

/// bilan de nuit, version enregistrable
struct BilanCodable: Codable, Equatable {
    var nuit: Int
    var faim: Bool
    var variations: [String: Int]
    var partis: [String]
    var note: String?
}

@MainActor @Observable
final class Jeu {
    var s: Partie
    var phase: Phase = .matin { didSet { if phase != oldValue { message = nil } } }
    var feuxHier: [Int] = []
    /// première partie : les actions s'ouvrent jour après jour, sans tutoriel (partie 4)
    var premiere = true
    var bilan: BilanCodable?
    var message: String?
    /// pièce en cours de démontage (animation ~2 s)
    var demontage: (piece: Int, etape: Int, depart: Date)?
    var dernierRetourVille: String?
    var journal: [String] = []

    static let fichier = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("hiver.json")
    static var testsDebloques: Bool { ProcessInfo.processInfo.arguments.contains("-toutDebloque") || Boutique.buildTest }

    init(partie: Partie, premiere: Bool) {
        s = partie; self.premiere = premiere
    }

    // MARK: - Partie
    static func nouvelle(mode: Mode, premiere: Bool, graine: Int32? = nil) -> Jeu {
        let g = graine ?? Int32.random(in: 1...Int32.max)
        let j = Jeu(partie: nouvelleSurvie(g, mode), premiere: premiere)
        j.phase = .ouverture
        j.enregistrer()
        return j
    }

    static func charger() -> Jeu? {
        guard let d = try? Data(contentsOf: fichier), let sv = try? JSONDecoder().decode(Sauvegarde.self, from: d) else { return nil }
        let j = Jeu(partie: sv.partie, premiere: sv.premiere)
        j.phase = sv.phase; j.feuxHier = sv.feuxHier; j.bilan = sv.dernierBilan; j.journal = sv.journal
        return j
    }

    func enregistrer() {
        let sv = Sauvegarde(partie: s, phase: phase, feuxHier: feuxHier, premiere: premiere, dernierBilan: bilan, journal: journal, demontesJour1: [])
        if let d = try? JSONEncoder().encode(sv) { try? d.write(to: Jeu.fichier, options: .atomic) }
    }
    static func effacer() { try? FileManager.default.removeItem(at: fichier) }

    // MARK: - Ouvertures progressives (première partie seulement)
    func ouvert(_ a: String) -> Bool {
        guard premiere else { return true }
        switch a {
        case "sortir": return s.jour >= 2
        case "reconforter": return s.jour >= 3
        case "fabriquer": return s.jour >= 4
        default: return true
        }
    }

    // MARK: - Matin
    /// appelé une fois au début de chaque journée (après l'ouverture ou le bilan)
    func commencerJour() {
        s.matin()
        phase = .matin
        enregistrer()
    }
    func apresMatin() {
        if s.pillards { phase = .pillards }
        else if s.evenement != nil { phase = .evenement }
        else { phase = .journee }
        enregistrer()
    }
    func repondrePillards(_ r: ReponsePillards) -> ResultatPillards {
        let res = s.affronter(r)
        phase = s.evenement != nil ? .evenement : .journee
        enregistrer(); return res
    }
    func choisir(_ k: Int) {
        guard s.possible(k) else { return }
        s.choisir(k); phase = .journee; enregistrer()
    }
    /// aucun choix n'est payable (réserves vides) : on laisse passer, sans effet, plutôt que de bloquer la partie
    func laisserPasser() { phase = .journee; enregistrer() }

    // MARK: - Actions de la journée
    @discardableResult func demonter(_ p: Int) -> Int {
        let etape = s.demonte[p]
        let n = s.demonterSurvie(p)
        if n > 0 { demontage = (p, etape, Date()); Sons.shared.demontage(etape) }
        enregistrer(); return n
    }
    func explorer(_ id: String, _ l: Int) -> ResultatSortie? {
        let r = s.explorer(id, l)
        if r != nil { enregistrer() }
        return r
    }
    @discardableResult func fabriquer(_ id: String, _ piece: Int? = nil) -> Bool { let ok = s.fabriquer(id, piece); if ok { enregistrer() }; return ok }
    @discardableResult func reconforter(_ id: String) -> Bool { let ok = s.reconforter(id); if ok { enregistrer() }; return ok }

    func passerAuSoir() {
        phase = .soir
        enregistrer()
    }

    // MARK: - Soir
    @discardableResult func deplacer(_ id: String, _ p: Int) -> Bool { let ok = s.deplacer(id, p); if ok { enregistrer() }; return ok }
    @discardableResult func basculerFeu(_ p: Int) -> Bool {
        let ok = s.feu(p)
        if !ok { message = T("soir.manque") } else { Sons.shared.feu(s.feux.contains(p)) }
        enregistrer(); return ok
    }
    func memesPoeles() {
        for p in s.feux { s.feu(p) }   // éteint tout
        for p in feuxHier where s.habitable(p) { s.feu(p) }
        enregistrer()
    }

    // MARK: - Nuit
    func laisserTomberLaNuit() {
        feuxHier = s.feux
        let nuit = s.jour
        let b = s.nuit()
        bilan = BilanCodable(nuit: nuit, faim: b.faim, variations: Dictionary(uniqueKeysWithValues: b.variations.map { ($0.0, $0.1) }), partis: b.partis, note: b.note)
        phase = .bilan
        enregistrer()
    }
    func apresBilan() {
        if s.finie { phase = .fin; premiereFinie(); enregistrer(); return }
        if s.jour == 11 && !Boutique.shared.debloque && !Jeu.testsDebloques { phase = .achat; enregistrer(); return }
        commencerJour()
    }
    func apresAchat() { if Boutique.shared.debloque || Jeu.testsDebloques { commencerJour() } }
    private func premiereFinie() { UserDefaults.standard.set(true, forKey: "unHiverJoue") }

    // MARK: - Aides d'affichage
    func occupants(_ p: Int) -> [Habitant] { s.dans(p).map { s.gens[$0] } }
    var presents: [Habitant] { s.presents.map { s.gens[$0] } }
}
