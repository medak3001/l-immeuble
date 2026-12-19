import Foundation
import SwiftUI
import MoteurImmeuble

/// Le déroulé d'une journée (cahier des charges, partie 4) : matin → (pillards) → (événement) → journée (3 actions) → soir → nuit → bilan
enum Phase: String, Codable {
    case ouverture, matin, pillards, evenement, journee, soir, nuit, bilan, achat, fin
}

struct Sauvegarde: Codable {
    var partie: Partie
    var phase: Phase
    var feuxHier: [Int]
    var premiere: Bool
    var dernierBilan: BilanCodable?
    var journal: [String]
    var demontesJour1: [Int]
    // couche v2 (17/12) : facultatif pour relire les anciennes sauvegardes
    var extra: Extra?
    var defi: String?
    var inscrit: Bool?
}

/// bilan de nuit, version enregistrable
struct BilanCodable: Codable, Equatable {
    var nuit: Int
    var faim: Bool
    var variations: [String: Int]
    var partis: [String]
    var note: String?
    var duos: [[String]]? = nil
    var brouilles: [[String]]? = nil
    var demandes: [DemandeResolue]? = nil
    var cadeau: Trouvaille? = nil
    var repas: Repas? = nil
}

@MainActor @Observable
final class Jeu {
    var s: Partie
    /// couche v2 : expéditions, demandes, incidents de nuit
    var x: Extra
    /// défi du jour (clé de date) si cette partie en est un
    var defi: String?
    /// déjà inscrite au carnet (fin de partie)
    var inscrit = false
    /// incidents de la nuit en cours (non enregistrés : une nuit interrompue reprend au soir)
    var incidentsNuit: [Incident] = []
    /// film à montrer avant la carte du matin
    enum Cinematique { case longue, courte }
    var cinematique: Cinematique?
    /// demande posée ce matin (pour la carte du matin)
    var demandeDuMatin: Demande?
    /// gains du dernier hiver inscrit au carnet (écran de fin)
    var gains: GainsCarnet?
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
    static var testsDebloques: Bool { ProcessInfo.processInfo.arguments.contains("-toutDebloque") || Boutique.buildTest || Boutique.gratuit }

    init(partie: Partie, extra: Extra, premiere: Bool) {
        s = partie; x = extra; self.premiere = premiere
    }

    // MARK: - Partie
    static func nouvelle(mode: Mode, premiere: Bool, graine: Int32? = nil, atout: String? = nil, defi: String? = nil) -> Jeu {
        let g = graine ?? Int32.random(in: 1...Int32.max)
        let (p, e) = nouvelleV2(g, mode, atout: atout)
        let j = Jeu(partie: p, extra: e, premiere: premiere)
        j.defi = defi
        j.phase = .ouverture
        j.enregistrer()
        return j
    }

    static func charger() -> Jeu? {
        guard let d = try? Data(contentsOf: fichier), let sv = try? JSONDecoder().decode(Sauvegarde.self, from: d) else { return nil }
        let j = Jeu(partie: sv.partie, extra: sv.extra ?? Extra(sv.partie.graine), premiere: sv.premiere)
        j.defi = sv.defi; j.inscrit = sv.inscrit ?? false
        j.phase = sv.phase == .nuit ? .soir : sv.phase; j.feuxHier = sv.feuxHier; j.bilan = sv.dernierBilan; j.journal = sv.journal
        return j
    }

    func enregistrer() {
        let sv = Sauvegarde(partie: s, phase: phase, feuxHier: feuxHier, premiere: premiere, dernierBilan: bilan, journal: journal, demontesJour1: [], extra: x, defi: defi, inscrit: inscrit)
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
        case "cuisiner": return s.jour >= 5
        default: return true
        }
    }

    // MARK: - Matin
    /// appelé une fois au début de chaque journée (après l'ouverture ou le bilan)
    func commencerJour() {
        s.matin()
        let avant = x.demande
        matinV2(&s, &x)
        demandeDuMatin = x.demande != avant ? x.demande : nil
        if ProcessInfo.processInfo.arguments.contains("-cine") && s.jour == 1 { cinematique = .longue }
        // la tempête arrive ce matin : cinématique (entière la première fois de l'hiver, courte ensuite)
        if let m = s.menaces.first(where: { $0.t == "tempete" && $0.j == s.jour }), !ProcessInfo.processInfo.arguments.contains("-sansCine") {
            cinematique = s.menaces.filter { $0.t == "tempete" }.map(\.j).min() == m.j ? .longue : .courte
        }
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
        if n > 0 { demontage = (p, etape, Date()); Sons.shared.demontage(etape); let r = x.demandesRatees; apresDemontage(&s, &x, p); if x.demandesRatees > r, let d = x.resolues.last { message = T("dem.trahie", T("gens.\(d.qui).nom")) } }
        enregistrer(); return n
    }
    // expéditions pas à pas : on part (premier pas sûr), puis on pousse ou on rentre
    @discardableResult func partirEnVille(_ id: String, _ l: Int) -> Bool { let n = x.demandesTenues; let ok = partir(&s, &x, id, l); if ok { merci(n); enregistrer() }; return ok }
    /// une demande vient d'être tenue en plein jour : on le dit tout de suite
    private func merci(_ avant: Int) {
        if x.demandesTenues > avant, let d = x.resolues.last { message = T("dem.merci", T("gens.\(d.qui).nom"), Demandes.cadeau(d.cadeau ?? Cadeau())); Sons.shared.effet("sfx_coeur") }
    }
    func pousserPlusLoin() -> PasExpedition? { let r = pousser(&s, &x); enregistrer(); return r }
    func rentrerDeVille() -> RetourExpedition? { let r = rentrer(&s, &x); enregistrer(); return r }
    var dangerSuivant: Double { x.expedition.map { dangerExpedition(s, lieu: $0.lieu, pasFaits: $0.pas) } ?? 0 }
    @discardableResult func fabriquer(_ id: String, _ piece: Int? = nil) -> Bool { let ok = s.fabriquer(id, piece); if ok { enregistrer() }; return ok }
    @discardableResult func reconforter(_ id: String) -> Bool { let n = x.demandesTenues; let ok = s.reconforter(id); if ok { apresReconfort(&s, &x, id); merci(n); enregistrer() }; return ok }

    // le garde-manger : marmite, bocaux, ration du soir
    @discardableResult func cuisinerMarmite() -> Bool { let ok = cuisiner(&s, &x); if ok { message = T("cuisine.marmite.ok"); enregistrer() }; return ok }
    @discardableResult func mettreEnBocaux() -> Int { let n = conserver(&s, &x); if n > 0 { message = T("cuisine.bocaux.ok", n); enregistrer() }; return n }
    func ration(_ r: Int) { MoteurImmeuble.choisirRation(s, &x, r); enregistrer() }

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
    /// la nuit tombe : les incidents sont tirés, le joueur y répond (NuitVue), puis finirNuit() fait le bilan
    func laisserTomberLaNuit() {
        feuxHier = s.feux
        incidentsNuit = incidentsDeNuit(s, &x)
        // tests et captures : forcer un incident précis
        let args = ProcessInfo.processInfo.arguments
        if let k = args.firstIndex(of: "-incident"), k + 1 < args.count {
            let t = args[k + 1]
            incidentsNuit = [Incident(type: t, piece: t == "poele" ? s.feux.first : t == "toit" ? 9 : (0..<12).first { !s.dans($0).isEmpty }, qui: t == "pleurs" ? presents.first?.id : nil)]
        }
        phase = .nuit
    }
    func repondreIncident(_ i: Incident, _ choix: Int) -> SuiteIncident { repondre(&s, &x, i, choix) }
    func finirNuit() {
        guard phase == .nuit else { return }
        let nuit = s.jour
        let b = nuitV2(&s, &x)
        bilan = BilanCodable(nuit: nuit, faim: b.faim, variations: b.variations, partis: b.partis, note: b.note,
                             duos: b.duos, brouilles: b.brouilles, demandes: b.demandes, cadeau: b.cadeauVisiteur, repas: b.repas)
        incidentsNuit = []
        phase = .bilan
        enregistrer()
    }
    func apresBilan() {
        if s.finie { inscrireAuCarnet(); phase = .fin; premiereFinie(); enregistrer(); return }
        if s.jour == 11 && !Boutique.shared.debloque && !Jeu.testsDebloques { phase = .achat; enregistrer(); return }
        commencerJour()
    }
    func apresAchat() { if Boutique.shared.debloque || Jeu.testsDebloques { commencerJour() } }
    /// fin d'hiver : score, étoiles et flocons vont au carnet (une seule fois)
    func inscrireAuCarnet() {
        guard !inscrit else { return }
        inscrit = true
        gains = Carnet.inscrire(self)
    }
    private func premiereFinie() { UserDefaults.standard.set(true, forKey: "unHiverJoue") }

    // MARK: - Aides d'affichage
    func occupants(_ p: Int) -> [Habitant] { s.dans(p).map { s.gens[$0] } }
    var presents: [Habitant] { s.presents.map { s.gens[$0] } }
}
