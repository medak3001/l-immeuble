// L'Immeuble — couche « v2 » (17/12/2026), demandée par Mohamed pour rendre le jeu addictif :
// expéditions pas à pas (pousser plus loin ou rentrer), amitiés et brouilles entre voisins, demandes personnelles,
// incidents de nuit, score. Elle s'ajoute au moteur de base SANS le modifier : même graine = même partie de base
// (les tests de l'annexe B restent valables). Tout son état est dans `Extra`, avec son propre tirage.
import Foundation

// MARK: - Données
/// chaque voisin a un ami (dormir ensemble : +1 cœur chacun) et une brouille (dormir ensemble : -1 cœur chacun)
public let AMIS: [(String, String)] = [("odile", "gaston"), ("lila", "victor"), ("bako", "sofia"), ("karim", "pablo"), ("petrov", "ines"), ("fournier", "marius")]
public let BROUILLES: [(String, String)] = [("gaston", "lila"), ("marius", "petrov"), ("victor", "bako"), ("fournier", "karim"), ("odile", "pablo"), ("ines", "sofia")]
public func ami(_ id: String) -> String? { AMIS.first { $0.0 == id || $0.1 == id }.map { $0.0 == id ? $0.1 : $0.0 } }
public func brouille(_ id: String) -> String? { BROUILLES.first { $0.0 == id || $0.1 == id }.map { $0.0 == id ? $0.1 : $0.0 } }

/// ce qu'un voisin offre quand on tient sa demande (b bois, v vivres, p métal, c cœur pour tous)
public struct Cadeau: Codable, Sendable, Equatable {
    public var b = 0, v = 0, p = 0, c = 0
    public init(b: Int = 0, v: Int = 0, p: Int = 0, c: Int = 0) { self.b = b; self.v = v; self.p = p; self.c = c }
}
public let CADEAUX: [String: Cadeau] = [
    "odile": Cadeau(v: 3), "gaston": Cadeau(b: 3), "marius": Cadeau(b: 5), "ines": Cadeau(c: 1), "bako": Cadeau(v: 5), "lila": Cadeau(c: 1),
    "fournier": Cadeau(p: 3), "sofia": Cadeau(v: 4), "karim": Cadeau(b: 4), "victor": Cadeau(b: 2, p: 2), "petrov": Cadeau(b: 2, v: 2), "pablo": Cadeau(p: 3)]

public enum TypeDemande: String, Codable, Sendable, CaseIterable { case chaud, ami, sortie, reconfort, piece }
public struct Demande: Codable, Sendable, Equatable {
    public let qui: String
    public let type: TypeDemande
    public let limite: Int          // dernier jour (inclus) pour la tenir
}
public struct DemandeResolue: Codable, Sendable, Equatable { public let qui: String; public let type: TypeDemande; public let tenue: Bool; public let cadeau: Cadeau? }

public let TRESORS = ["conserves", "outils", "buches", "couvertures", "remede"]

public struct Trouvaille: Codable, Sendable, Equatable {
    public var v = 0, b = 0, p = 0
    public var tresor: String? = nil      // un des TRESORS, ou "curio_<lieu>_<0|1>" (objet à collectionner)
    public init(v: Int = 0, b: Int = 0, p: Int = 0, tresor: String? = nil) { self.v = v; self.b = b; self.p = p; self.tresor = tresor }
}
public enum IssueExpedition: String, Codable, Sendable { case rentre, perdu }
public struct Expedition: Codable, Sendable, Equatable {
    public let qui: String
    public let lieu: Int
    public var sac: [Trouvaille] = []
    public var issue: IssueExpedition? = nil
    public var pas: Int { sac.count }
    public static let pasMax = 5
}

public struct Incident: Codable, Sendable, Equatable, Identifiable {
    public let type: String          // vitre, poele, pleurs, visiteur, reserve, tuyau, toit, aurore
    public var piece: Int? = nil
    public var qui: String? = nil
    public var id: String { type + "_\(piece ?? -1)_" + (qui ?? "") }
    public init(type: String, piece: Int? = nil, qui: String? = nil) { self.type = type; self.piece = piece; self.qui = qui }
}
/// ce qu'une réponse à un incident a changé (pour l'affichage)
public struct SuiteIncident: Codable, Sendable, Equatable {
    public var b = 0, v = 0, p = 0
    public var coeurs: [String: Int] = [:]
    public var feuEteint: Int? = nil
    public var pieceAbimee: Int? = nil
    public var actionPerdue = false
    public var visiteurEntre = false
}

public struct Extra: Codable, Sendable {
    public var r: Alea
    public var atout: String? = nil
    public var expedition: Expedition? = nil
    public var demande: Demande? = nil
    public var resolues: [DemandeResolue] = []          // résolues depuis le dernier bilan (affichage)
    public var souvenirs: [String] = []                 // voisins dont on a tenu une demande (une fois chacun)
    public var curios: [String] = []
    public var tresors = 0
    public var demandesTenues = 0, demandesRatees = 0
    public var malusActions = 0                         // actions en moins au prochain matin
    public var cadeauVisiteur: Trouvaille? = nil        // laissé au matin par le voyageur
    public var duosNuit: [[String]] = []                // amis réunis la nuit dernière
    public var brouillesNuit: [[String]] = []
    /// couche v3 : le garde-manger (facultatif pour relire les sauvegardes d'avant)
    public var cuisine: Cuisine? = nil
    public var c: Cuisine { get { cuisine ?? Cuisine() } set { cuisine = newValue } }
    public init(_ graine: Int32) { r = Alea(graine ^ 0x2545F491) }
}

public let ATOUTS = ["bois", "vivres", "outils", "raquettes", "radio"]

/// nouvelle partie v2 : la partie de base + la couche, avec un atout de départ éventuel
public func nouvelleV2(_ graine: Int32, _ mode: Mode, atout: String? = nil) -> (Partie, Extra) {
    var s = nouvelleSurvie(graine, mode)
    var x = Extra(graine)
    x.atout = atout
    switch atout {
    case "bois": s.bois += 8
    case "vivres": s.vivres += 8
    case "outils": s.pieces += 4
    case "raquettes": s.objets.append("raquettes")
    case "radio": s.objets.append("radio")
    default: break
    }
    return (s, x)
}

extension Alea {
    mutating func entier(_ n: Int) -> Int { n <= 0 ? 0 : min(n - 1, Int(suivant() * Double(n))) }
    mutating func entre(_ ab: (Int, Int)) -> Int { ab.0 + entier(ab.1 - ab.0 + 1) }
}

// MARK: - Expéditions : pousser plus loin ou rentrer
/// risque (0…1) de tout perdre au pas suivant : nul au premier pas, puis il grimpe
public func dangerExpedition(_ s: Partie, lieu: Int, pasFaits: Int) -> Double {
    guard pasFaits >= 1 else { return 0 }
    let d = min(0.85, LIEUX[lieu].risque * 0.6 + 0.12 * Double(pasFaits))
    return s.aObjet("raquettes") ? d * 0.6 : d
}
public func peutPartir(_ s: Partie, _ x: Extra, _ id: String, _ l: Int) -> Bool {
    guard x.expedition == nil, s.act > 0, !s.sorti, !s.tempete, let g = s.la(id), s.visites[l] > 0 else { return false }
    return s.gens[g].coeur >= 2 || id == "sofia"
}
/// départ : coûte une action, une sortie par jour ; le premier pas est sûr
@discardableResult public func partir(_ s: inout Partie, _ x: inout Extra, _ id: String, _ l: Int) -> Bool {
    guard peutPartir(s, x, id, l) else { return false }
    s.act -= 1; s.sorti = true; s.visites[l] -= 1
    x.expedition = Expedition(qui: id, lieu: l)
    if let d = x.demande, d.type == .sortie, d.qui == id { tenir(&s, &x) }
    _ = fouiller(&s, &x)
    return true
}
/// ce qu'on trouve à un pas : la part du butin grossit avec la profondeur, et les trésors deviennent probables
func fouiller(_ s: inout Partie, _ x: inout Extra) -> Trouvaille {
    guard var e = x.expedition else { return Trouvaille() }
    let L = LIEUX[e.lieu], k = e.pas
    let part = [1.0, 0.4, 0.5, 0.7, 1.0][min(k, 4)]
    func q(_ ab: (Int, Int)) -> Int { ab.1 <= 0 ? 0 : Int((Double(x.r.entre(ab)) * part).rounded(.up)) }
    var t = Trouvaille(v: q(L.v), b: q(L.b), p: q(L.p))
    if k == 0 {
        if e.qui == "sofia" && L.v.1 > 0 { t.v += 2 }
        if e.qui == "karim" { t.b += 2 }
        if e.qui == "pablo" { t.p += 1 }
    }
    let chance = [0.0, 0.18, 0.3, 0.45, 1.0][min(k, 4)]
    if x.r.suivant() < chance {
        // un objet à collectionner tant qu'il en reste dans ce lieu, sinon un trésor utile
        let libres = (0..<2).map { "curio_\(L.id)_\($0)" }.filter { c in !x.curios.contains(c) && !e.sac.contains { $0.tresor == c } }
        if let c = libres.first, x.r.suivant() < 0.5 { t.tresor = c } else { t.tresor = TRESORS[x.r.entier(TRESORS.count)] }
    }
    e.sac.append(t); x.expedition = e
    return t
}
public enum PasExpedition: Sendable, Equatable { case trouve(Trouvaille), perdu }
/// pousser plus loin : on risque le sac entier
@discardableResult public func pousser(_ s: inout Partie, _ x: inout Extra) -> PasExpedition? {
    guard let e = x.expedition, e.issue == nil, e.pas < Expedition.pasMax else { return nil }
    if x.r.suivant() < dangerExpedition(s, lieu: e.lieu, pasFaits: e.pas) {
        var f = e; f.issue = .perdu; x.expedition = f
        return .perdu
    }
    return .trouve(fouiller(&s, &x))
}
public struct RetourExpedition: Sendable, Equatable { public let qui: String; public let lieu: Int; public let total: Trouvaille; public let tresors: [String]; public let perdu: Bool; public let soigne: String?; public var frais = 0 }
/// fin de l'expédition : on rentre avec le sac, ou les mains vides et blessé. La fatigue du trajet reste (sauf Sofia).
@discardableResult public func rentrer(_ s: inout Partie, _ x: inout Extra) -> RetourExpedition? {
    guard let e = x.expedition else { return nil }
    x.expedition = nil
    let perdu = e.issue == .perdu
    var tot = Trouvaille(); var tres: [String] = []; var soigne: String? = nil; var frais = 0
    if let g = s.la(e.qui) {
        if e.qui != "sofia" { s.coeur(g, s.gens[g].coeur > 1 ? -1 : 0) }
        if perdu { s.coeur(g, s.gens[g].coeur > 1 ? -1 : 0) }
    }
    if !perdu {
        frais = Int(Double(e.sac.reduce(0) { $0 + $1.v }) * partFraiche(LIEUX[e.lieu].id))
        for t in e.sac { tot.v += t.v; tot.b += t.b; tot.p += t.p; if let z = t.tresor { tres.append(z) } }
        for z in tres {
            x.tresors += 1
            switch z {
            case "conserves": tot.v += 5
            case "outils": tot.p += 4
            case "buches": tot.b += 6
            case "couvertures": for g in s.presents { s.coeur(g, 1) }
            case "remede": if let m = triStable(s.presents, { s.gens[$0].coeur - s.gens[$1].coeur }).first { s.coeur(m, 2) }
            default: if !x.curios.contains(z) { x.curios.append(z) }
            }
        }
        s.vivres += tot.v; s.bois += tot.b; s.pieces += tot.p
        if frais > 0 { var c = x.c; c.frais += frais; x.c = c }
        if LIEUX[e.lieu].soin > 0, let m = triStable(s.presents, { s.gens[$0].coeur - s.gens[$1].coeur }).first { s.coeur(m, LIEUX[e.lieu].soin); soigne = s.gens[m].id }
    }
    return RetourExpedition(qui: e.qui, lieu: e.lieu, total: tot, tresors: tres, perdu: perdu, soigne: soigne, frais: frais)
}

// MARK: - Demandes des voisins
/// au matin : tous les 3 jours, un voisin présent demande quelque chose (2 jours pour le faire)
public func matinV2(_ s: inout Partie, _ x: inout Extra) {
    if x.malusActions > 0 { s.act = max(0, s.act - x.malusActions); x.malusActions = 0 }
    if let c = x.cadeauVisiteur { s.vivres += c.v; s.bois += c.b; s.pieces += c.p; x.cadeauVisiteur = nil }
    do { var c = x.c; if s.aObjet("pieges") { c.frais += 1 }; c.frais = min(c.frais, s.vivres); c.ration = 1; c.marmite = false; x.c = c }
    guard x.demande == nil, s.jour >= 2, s.jour % 3 == 2, s.jour <= 27 else { return }
    let p = s.presents; guard !p.isEmpty else { return }
    let g = p[x.r.entier(p.count)], id = s.gens[g].id
    var types: [TypeDemande] = [.chaud, .reconfort]
    if let a = ami(id), s.a(a) { types.append(.ami) }
    if !s.tempete && (s.gens[g].coeur >= 3 || id == "sofia") { types.append(.sortie) }
    if let chez = GENS.first(where: { $0.id == id })?.piece, s.demonte[chez] < 2 { types.append(.piece) }
    x.demande = Demande(qui: id, type: types[x.r.entier(types.count)], limite: s.jour + 1)
}
/// la demande est tenue : +2 cœurs pour lui, son cadeau, et un souvenir pour le carnet
func tenir(_ s: inout Partie, _ x: inout Extra) {
    guard let d = x.demande else { return }
    x.demande = nil; x.demandesTenues += 1
    if let g = s.la(d.qui) { s.coeur(g, 2) }
    let c = CADEAUX[d.qui] ?? Cadeau()
    s.bois += c.b; s.vivres += c.v; s.pieces += c.p
    if c.c != 0 { for g in s.presents { s.coeur(g, c.c) } }
    if !x.souvenirs.contains(d.qui) { x.souvenirs.append(d.qui) }
    x.resolues.append(DemandeResolue(qui: d.qui, type: d.type, tenue: true, cadeau: c))
}
func rater(_ s: inout Partie, _ x: inout Extra) {
    guard let d = x.demande else { return }
    x.demande = nil; x.demandesRatees += 1
    if let g = s.la(d.qui) { s.coeur(g, s.gens[g].coeur > 1 ? -1 : 0) }
    x.resolues.append(DemandeResolue(qui: d.qui, type: d.type, tenue: false, cadeau: nil))
}
/// à appeler après un réconfort réussi
public func apresReconfort(_ s: inout Partie, _ x: inout Extra, _ id: String) {
    if let d = x.demande, d.type == .reconfort, d.qui == id { tenir(&s, &x) }
}
/// à appeler après un démontage : démonter la pièce qu'on avait promis de garder brise la promesse
public func apresDemontage(_ s: inout Partie, _ x: inout Extra, _ piece: Int) {
    if let d = x.demande, d.type == .piece, GENS.first(where: { $0.id == d.qui })?.piece == piece { rater(&s, &x) }
}
/// la demande en cours serait-elle tenue si la nuit tombait maintenant ? (affichage du soir)
public func demandeEnBonneVoie(_ s: Partie, _ x: Extra) -> Bool? {
    guard let d = x.demande, let g = s.la(d.qui) else { return nil }
    switch d.type {
    case .chaud: return s.degres(s.gens[g].piece) >= REG.bon
    case .ami: return ami(d.qui).flatMap { s.la($0) }.map { s.gens[$0].piece == s.gens[g].piece } ?? false
    case .piece: return true
    default: return nil
    }
}

// MARK: - Nuit : incidents, amitiés, brouilles
/// les incidents de cette nuit (tirés quand la nuit tombe) : 1 le plus souvent, 2 quand l'hiver durcit, 1 de plus en tempête
public func incidentsDeNuit(_ s: Partie, _ x: inout Extra) -> [Incident] {
    var n = 1
    if s.jour >= 12 && x.r.suivant() < 0.5 { n += 1 }
    if s.tempete { n += 1 }
    if s.jour == 1 { n = 1 }
    var types = ["vitre", "pleurs", "visiteur", "tuyau"]
    if !s.feux.isEmpty { types.append("poele"); types.append("poele") }
    if s.vivres >= 3 { types.append("reserve") }
    if s.tempete && (9..<12).contains(where: { s.habitable($0) }) { types.append("toit") }
    var res: [Incident] = []
    if s.jour > 1 && x.r.suivant() < 0.08 { res.append(Incident(type: "aurore")) }
    let occupees = (0..<12).filter { !s.dans($0).isEmpty }
    while res.count < n && !types.isEmpty {
        let t = types.remove(at: x.r.entier(types.count)); types.removeAll { $0 == t }
        switch t {
        case "vitre": if !occupees.isEmpty { res.append(Incident(type: t, piece: occupees[x.r.entier(occupees.count)])) }
        case "poele": res.append(Incident(type: t, piece: s.feux[x.r.entier(s.feux.count)]))
        case "pleurs":
            let faibles = triStable(s.presents) { s.gens[$0].coeur - s.gens[$1].coeur }.prefix(3)
            if !faibles.isEmpty { res.append(Incident(type: t, qui: s.gens[Array(faibles)[x.r.entier(faibles.count)]].id)) }
        case "toit": let h = (9..<12).filter { s.habitable($0) }; res.append(Incident(type: t, piece: h[x.r.entier(h.count)]))
        default: res.append(Incident(type: t))
        }
    }
    return res
}
/// le choix 0 (agir) est-il payable ?
public func peutAgir(_ s: Partie, _ i: Incident) -> Bool {
    switch i.type {
    case "vitre", "poele": return s.bois - s.coutFeu >= 2
    case "pleurs": return s.vivres - s.soupe >= 1
    case "visiteur": return s.vivres - s.soupe >= 2
    case "tuyau": return s.pieces >= 1
    default: return true
    }
}
/// choix 0 : agir (ça coûte) ; choix 1 : laisser (c'est aussi ce qui arrive si on ne répond pas à temps)
@discardableResult public func repondre(_ s: inout Partie, _ x: inout Extra, _ i: Incident, _ choix: Int) -> SuiteIncident {
    var r = SuiteIncident()
    let agir = choix == 0 && peutAgir(s, i)
    func perd(_ g: Int, _ s: inout Partie, _ r: inout SuiteIncident) { if s.gens[g].coeur > 1 { s.coeur(g, -1); r.coeurs[s.gens[g].id, default: 0] -= 1 } }
    let fort = triStable(s.presents) { s.gens[$1].coeur - s.gens[$0].coeur }.first
    switch i.type {
    case "vitre":
        if agir { s.bois -= 2; r.b = -2 } else if let p = i.piece { for g in s.dans(p) { perd(g, &s, &r) } }
    case "poele":
        if agir { s.bois -= 2; r.b = -2 } else if let p = i.piece, let k = s.feux.firstIndex(of: p) { s.feux.remove(at: k); r.feuEteint = p }
    case "pleurs":
        guard let q = i.qui, let g = s.la(q) else { break }
        if agir { s.vivres -= 1; r.v = -1; let a0 = s.gens[g].coeur; s.coeur(g, 1); if s.gens[g].coeur > a0 { r.coeurs[q] = 1 } } else { perd(g, &s, &r) }
    case "visiteur":
        if agir {
            s.vivres -= 2; r.v = -2; r.visiteurEntre = true
            if x.r.suivant() < 0.7 { x.cadeauVisiteur = [Trouvaille(b: 5), Trouvaille(p: 3), Trouvaille(v: 6)][x.r.entier(3)] }
        }
    case "reserve":
        if agir { if let g = fort { perd(g, &s, &r) } } else { let n = min(3, s.vivres); s.vivres -= n; r.v = -n }
    case "tuyau":
        if agir { s.pieces -= 1; r.p = -1 } else { x.malusActions += 1; r.actionPerdue = true }
    case "toit":
        if agir { if let g = fort { perd(g, &s, &r) } }
        else if let p = i.piece, s.demonte[p] < 3 { s.demonte[p] += 1; r.pieceAbimee = p; if s.demonte[p] > 2 { s.reloger(p) } }
    case "aurore":
        if choix == 0 { for g in s.presents { let a0 = s.gens[g].coeur; s.coeur(g, 1); if s.gens[g].coeur > a0 { r.coeurs[s.gens[g].id] = 1 } } }
    default: break
    }
    return r
}

public struct BilanV2: Sendable {
    public let faim: Bool
    public let variations: [String: Int]      // cœurs gagnés ou perdus sur toute la nuit (incidents exclus)
    public let partis: [String]
    public let note: String?
    public let duos: [[String]], brouilles: [[String]]
    public let demandes: [DemandeResolue]
    public let cadeauVisiteur: Trouvaille?
    public var repas = Repas()
}
/// la nuit complète : amitiés et brouilles, demandes du soir, puis la nuit du moteur de base
@discardableResult public func nuitV2(_ s: inout Partie, _ x: inout Extra) -> BilanV2 {
    // demandes qui se jugent la nuit
    if let d = x.demande, let g = s.la(d.qui) {
        switch d.type {
        case .chaud: if s.degres(s.gens[g].piece) >= REG.bon { tenir(&s, &x) }
        case .ami: if let a = ami(d.qui).flatMap({ s.la($0) }), s.gens[a].piece == s.gens[g].piece { tenir(&s, &x) }
        case .piece: if s.jour >= d.limite { tenir(&s, &x) }
        default: break
        }
    } else if x.demande != nil { x.demande = nil }       // le voisin est parti entre-temps
    if let d = x.demande, s.jour >= d.limite { rater(&s, &x) }
    let avant = Dictionary(uniqueKeysWithValues: s.presents.map { (s.gens[$0].id, s.gens[$0].coeur) })
    func ensemble(_ p: (String, String)) -> Bool { if let a = s.la(p.0), let b = s.la(p.1) { return s.gens[a].piece == s.gens[b].piece }; return false }
    let duos = AMIS.filter(ensemble), brouilles = BROUILLES.filter(ensemble)
    for d in duos { for id in [d.0, d.1] { if let g = s.la(id) { s.coeur(g, 1) } } }
    for d in brouilles { for id in [d.0, d.1] { if let g = s.la(id), s.gens[g].coeur > 1 { s.coeur(g, -1) } } }
    let feuxCeSoir = s.feux
    var repas = servirRepas(&s, &x)
    let b = s.nuit()
    apresRepas(&s, &x, feuxCeSoir, &repas)
    var variations: [String: Int] = [:]
    for (id, c0) in avant { if let g = s.gens.first(where: { $0.id == id }) { variations[id] = g.coeur - c0 } }
    x.duosNuit = duos.map { [$0.0, $0.1] }; x.brouillesNuit = brouilles.map { [$0.0, $0.1] }
    let res = x.resolues; x.resolues = []
    let cadeau = x.cadeauVisiteur
    return BilanV2(faim: b.faim, variations: variations, partis: b.partis, note: b.note, duos: x.duosNuit, brouilles: x.brouillesNuit, demandes: res, cadeauVisiteur: cadeau, repas: repas)
}

// MARK: - Score
public func etoiles(_ s: Partie) -> Int { let n = s.presents.count; return n >= 10 ? 3 : n >= 6 ? 2 : n >= 1 ? 1 : 0 }
public func score(_ s: Partie, _ x: Extra) -> Int {
    let base = s.presents.count * 100 + s.presents.reduce(0) { $0 + s.gens[$1].coeur } * 10 + s.integrite * 4
        + x.souvenirs.count * 40 + x.tresors * 15 + x.demandesTenues * 30 + min(s.jour - 1, 30) * 5
    return Int(Double(base) * (s.mode == .doux ? 1 : s.mode == .normal ? 1.5 : 2))
}
/// flocons gagnés par un hiver (monnaie du carnet, pour débloquer les atouts)
public func flocons(_ s: Partie) -> Int { etoiles(s) * (s.mode == .doux ? 1 : s.mode == .normal ? 2 : 3) }


// MARK: - Couche v3 : le garde-manger (17/12, demande de Mohamed : « plus de complexité sur les vivres »)
// Les vivres ne sont plus un simple compteur : il y a du frais, qui se perd, et des conserves, qui tiennent.
// Chaque soir on choisit la ration. Le jour, on peut cuisiner une marmite ou mettre le frais en bocaux.
// Un poêle rallumé dans la même pièce que la veille repart sur ses braises : une bûche de moins.

public struct Cuisine: Codable, Sendable, Equatable {
    public var frais = 0            // part des vivres qui est fraîche (toujours ≤ vivres)
    public var ration = 1           // 0 maigre, 1 normale, 2 copieuse (choix du soir)
    public var marmite = false      // une marmite mijote : le repas de ce soir vaut un cran de plus
    public var creux = 0            // soirs maigres d'affilée
    public var braises: [Int] = []  // pièces chauffées la nuit dernière
    public var gaspille = 0, bocaux = 0, marmites = 0
    public init() {}
}
public struct Repas: Codable, Sendable, Equatable {
    public var servi = true
    public var ration = 1, niveau = 1, cout = 0
    public var perdus = 0           // vivres frais gâtés cette nuit
    public var braises = 0          // bûches économisées
    public var creux = false        // deuxième soir maigre : la faim s'installe
    public var nourris: [String] = []
    public init() {}
}

func partFraiche(_ lieu: String) -> Double { lieu == "parc" ? 1 : lieu == "epicerie" || lieu == "ecole" ? 0.5 : 0 }
/// ce que coûte le repas du soir selon la ration
public func coutRation(_ s: Partie, _ r: Int) -> Int { let n = s.soupe, d = (n + 1) / 2; return r <= 0 ? d : r == 1 ? n : n + d }
/// la ration réellement servie ce soir : celle choisie, ou la plus haute que la réserve permet
public func rationServie(_ s: Partie, _ x: Extra) -> Int { var r = x.c.ration; while r > 0 && s.vivres < coutRation(s, r) { r -= 1 }; return r }
/// 0 on reste sur sa faim · 1 repas correct · 2 les 4 plus faibles reprennent un cœur · 3 tout le monde
public func niveauRepas(_ s: Partie, _ x: Extra) -> Int { rationServie(s, x) + (x.c.marmite ? 1 : 0) }
public func choisirRation(_ s: Partie, _ x: inout Extra, _ r: Int) { var c = x.c; c.ration = max(0, min(2, r)); x.c = c }
/// vivres frais qui se gâtent en une nuit : un tiers, arrondi au-dessus
public func fraisPerdus(_ frais: Int) -> Int { (max(0, frais) + 2) / 3 }
/// ce qui se perdra cette nuit si on ne fait rien de plus
public func perteAnnoncee(_ s: Partie, _ x: Extra) -> Int {
    let r = rationServie(s, x), cout = coutRation(s, r)
    return s.vivres >= cout ? fraisPerdus(min(x.c.frais, s.vivres) - cout) : 0
}
/// bûches que les braises d'hier feront économiser avec les poêles choisis
public func braisesCeSoir(_ s: Partie, _ x: Extra) -> Int { s.feux.filter { x.c.braises.contains($0) }.count }

public func peutCuisiner(_ s: Partie, _ x: Extra) -> Bool { s.act > 0 && s.bois >= 1 && !x.c.marmite && s.vivres >= coutRation(s, 0) }
/// la marmite : une action et une bûche, le repas de ce soir vaut un cran de plus
@discardableResult public func cuisiner(_ s: inout Partie, _ x: inout Extra) -> Bool {
    guard peutCuisiner(s, x) else { return false }
    s.act -= 1; s.bois -= 1; var c = x.c; c.marmite = true; c.marmites += 1; x.c = c; return true
}
public let BOCAUX = 6
public func peutConserver(_ s: Partie, _ x: Extra) -> Bool { s.act > 0 && s.bois >= 1 && min(x.c.frais, s.vivres) > 0 }
/// les bocaux : une action et une bûche, jusqu'à 6 vivres frais deviennent des conserves
@discardableResult public func conserver(_ s: inout Partie, _ x: inout Extra) -> Int {
    guard peutConserver(s, x) else { return 0 }
    var c = x.c; let n = min(BOCAUX, min(c.frais, s.vivres))
    s.act -= 1; s.bois -= 1; c.frais = min(c.frais, s.vivres) - n; c.bocaux += n; x.c = c; return n
}

/// avant la nuit du moteur de base : on sert la ration choisie (le moteur de base ne connaît que la soupe normale)
func servirRepas(_ s: inout Partie, _ x: inout Extra) -> Repas {
    var c = x.c, repas = Repas()
    c.frais = min(c.frais, s.vivres)
    let r = rationServie(s, x), cout = coutRation(s, r)
    repas.ration = r; repas.cout = cout
    guard s.vivres >= cout else {
        // même la ration maigre manque : c'est la faim du moteur de base
        repas.servi = false; repas.niveau = 0; repas.cout = s.vivres; c.frais = 0; c.creux += 1; x.c = c; return repas
    }
    let niveau = r + (c.marmite ? 1 : 0)
    repas.niveau = niveau
    s.vivres += s.soupe - cout          // la nuit de base retire « soupe » : au total on aura bien dépensé « cout »
    c.frais = max(0, c.frais - cout)    // on mange le frais d'abord
    if niveau == 0 {
        c.creux += 1
        if c.creux >= 2 { repas.creux = true; for g in s.presents { s.coeur(g, -1) } }
    } else { c.creux = 0 }
    if niveau >= 2 {
        let faibles = triStable(s.presents) { s.gens[$0].coeur - s.gens[$1].coeur }
        for g in (niveau >= 3 ? faibles : Array(faibles.prefix(4))) where s.gens[g].coeur < REG.coeurMax { s.coeur(g, 1); repas.nourris.append(s.gens[g].id) }
    }
    x.c = c
    return repas
}
/// après la nuit : le frais qui reste se gâte en partie, les braises rendent une bûche par poêle rallumé au même endroit
func apresRepas(_ s: inout Partie, _ x: inout Extra, _ feux: [Int], _ repas: inout Repas) {
    var c = x.c
    c.frais = min(c.frais, s.vivres)
    let perdus = fraisPerdus(c.frais)
    c.frais -= perdus; s.vivres -= perdus; c.gaspille += perdus; repas.perdus = perdus
    let gain = feux.filter { c.braises.contains($0) }.count
    s.bois += gain; repas.braises = gain
    c.braises = feux; c.ration = 1; c.marmite = false
    x.c = c
}
