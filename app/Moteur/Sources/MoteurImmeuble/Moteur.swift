// L'Immeuble — moteur de règles, sans affichage. Portage exact de l'annexe A du cahier des charges (v2, 16/12/2026).
// Même graine = même partie que le moteur JavaScript de référence. Aucune chaîne affichée ici : les textes sont dans
// des fichiers à part (FR/EN). Le code fait foi en cas d'écart avec un tableau du cahier des charges.
import Foundation

// MARK: - Constantes (REG)
public enum REG {
    public static let jours = 30, actions = 3, coeurMax = 5, coeurDepart = 4, bois = 12, vivres = 16, poele = 4, places = 3
    public static let gain = [5, 4, 4]
    public static let isol: [Double] = [3, 3, 2, 0]
    public static let chaud: Double = 5, dessus: Double = 2, cote: Double = 1, corps = 0.5
    public static let sortie = 4, bon = 4
}

// MARK: - Données
public struct Voisin: Sendable { public let id: String; public let piece: Int }
public let GENS: [Voisin] = [
    .init(id: "odile", piece: 1), .init(id: "gaston", piece: 0), .init(id: "marius", piece: 2), .init(id: "ines", piece: 3),
    .init(id: "bako", piece: 4), .init(id: "lila", piece: 5), .init(id: "fournier", piece: 6), .init(id: "sofia", piece: 7),
    .init(id: "karim", piece: 8), .init(id: "victor", piece: 9), .init(id: "petrov", piece: 10), .init(id: "pablo", piece: 11)]
/// identifiants des 12 pièces, dans l'ordre (indice = numéro de pièce ; étage = indice / 3)
public let PIECES = ["salon", "loge", "atelier", "cabinet", "cuisine", "musique", "horlogerie", "studio", "classe", "grandAppart", "couture", "mansarde"]

/// effets : b bois, v vivres, c coeur de tous, a actions du jour, u coeur d'un voisin au hasard, f froid du soir, d pièce abîmée
public struct Effet: Sendable {
    public var b = 0, v = 0, c = 0, a = 0, u = 0, f = 0, d = 0
    public init(b: Int = 0, v: Int = 0, c: Int = 0, a: Int = 0, u: Int = 0, f: Int = 0, d: Int = 0) { self.b = b; self.v = v; self.c = c; self.a = a; self.u = u; self.f = f; self.d = d }
}
public struct Evenement: Sendable { public let id: String; public let choix: [Effet] }
public let EVTS: [Evenement] = [
    .init(id: "piano", choix: [Effet(b: 7, c: -1), Effet(c: 1, a: -1)]),
    .init(id: "canalisation", choix: [Effet(a: -1), Effet(d: 1)]),
    .init(id: "camion", choix: [Effet(b: -5, v: 8), Effet()]),
    .init(id: "fenetre", choix: [Effet(b: -3), Effet(f: 1)]),
    .init(id: "dispute", choix: [Effet(v: -4, c: 1), Effet(u: -1)]),
    .init(id: "cave", choix: [Effet(v: 6, u: -1), Effet()]),
    .init(id: "enfants", choix: [Effet(b: -4, c: 1), Effet(u: -1)]),
    .init(id: "horloge", choix: [Effet(c: 1, a: -1), Effet(b: 4, u: -1)]),
    .init(id: "neige", choix: [Effet(a: -1), Effet(f: -1, d: 1)]),
    .init(id: "chienne", choix: [Effet(v: -3, c: 1), Effet(v: -1)]),
    .init(id: "journal", choix: [Effet(b: 3), Effet(u: 2)]),
    .init(id: "boulanger", choix: [Effet(b: -4, v: 7), Effet()]),
    .init(id: "anniversaire", choix: [Effet(v: -3, c: 1), Effet(u: 1)]),
    .init(id: "rampe", choix: [Effet(b: 9, c: -1), Effet(u: 1)]),
    .init(id: "grenier", choix: [Effet(u: 1), Effet(b: 3)]),
    .init(id: "soleil", choix: [Effet(b: 3), Effet(c: 1, a: -1)]),
    .init(id: "courrier", choix: [Effet(c: 1, a: -1), Effet()]),
    .init(id: "rideaux", choix: [Effet(c: 1, d: 1), Effet(f: -1)]),
    .init(id: "echange", choix: [Effet(v: 6, a: -1), Effet()]),
    .init(id: "poele", choix: [Effet(a: -1), Effet(b: -4)])]

public struct Lieu: Sendable { public let id: String; public let visites: Int; public let v, b, p: (Int, Int); public let risque: Double; public let soin: Int }
public let LIEUX: [Lieu] = [
    .init(id: "epicerie", visites: 4, v: (5, 8), b: (0, 0), p: (0, 1), risque: 0.15, soin: 0),
    .init(id: "ecole", visites: 3, v: (2, 4), b: (3, 5), p: (0, 1), risque: 0.1, soin: 0),
    .init(id: "quincaillerie", visites: 4, v: (0, 1), b: (1, 2), p: (3, 5), risque: 0.2, soin: 0),
    .init(id: "pharmacie", visites: 2, v: (1, 2), b: (0, 0), p: (0, 1), risque: 0.25, soin: 2),
    .init(id: "chantier", visites: 3, v: (0, 0), b: (6, 9), p: (2, 3), risque: 0.4, soin: 0),
    .init(id: "parc", visites: 99, v: (1, 3), b: (0, 2), p: (0, 0), risque: 0.05, soin: 0)]

public struct Objet: Sendable { public let id: String; public let p: Int; public let multiple: Bool }
public let OBJETS: [Objet] = [
    .init(id: "filtre", p: 4, multiple: false), .init(id: "pieges", p: 5, multiple: false), .init(id: "calfeutrage", p: 4, multiple: true),
    .init(id: "raquettes", p: 5, multiple: false), .init(id: "barricade", p: 6, multiple: false), .init(id: "radio", p: 4, multiple: false)]

public enum PILLARDS { public static let coeurs = 2, cibles = 4 }

public enum Mode: String, CaseIterable, Codable, Sendable {
    case doux, normal, rude   // « rude » = Grand froid
    public var pente: Double { self == .doux ? 0.16 : self == .normal ? 0.22 : 0.28 }
    public var tempete: Int { self == .doux ? 1 : self == .normal ? 2 : 3 }
    public var don: Int { self == .doux ? 4 : 7 }
    public var bois: Int { self == .doux ? 18 : 12 }
    public var vivres: Int { self == .doux ? 24 : 16 }
    public var coeur: Int { self == .doux ? 5 : 4 }
}

// MARK: - Tirage (alea) : entiers 32 bits avec débordement, identique à Math.imul / |0 / >>>
public struct Alea: Codable, Sendable {
    public var g: Int32
    public init(_ graine: Int32) { g = graine }
    public mutating func suivant() -> Double {
        g = g &+ 0x6D2B79F5
        var t = Int32(bitPattern: UInt32(bitPattern: g ^ Int32(bitPattern: UInt32(bitPattern: g) >> 15)) &* UInt32(bitPattern: 1 | g))
        t = (t &+ Int32(bitPattern: UInt32(bitPattern: t ^ Int32(bitPattern: UInt32(bitPattern: t) >> 7)) &* UInt32(bitPattern: 61 | t))) ^ t
        let u = UInt32(bitPattern: t ^ Int32(bitPattern: UInt32(bitPattern: t) >> 14))
        return Double(u) / 4294967296
    }
}

/// équivalent de `x | 0` pour un nombre positif (troncature)
@inline(__always) func tronque(_ x: Double) -> Int { Int(x) }
/// Math.round : arrondi au plus proche, .5 vers +∞
@inline(__always) func arrondi(_ x: Double) -> Int { Int((x + 0.5).rounded(.down)) }

public func METEO(_ j: Int, _ pente: Double = 0.22) -> Int { 3 + arrondi(Double(j) * pente) + [0, 0, 1, 0, -1, 0, 2][j % 7] }

// MARK: - État d'une partie
public struct Habitant: Codable, Sendable { public let id: String; public var piece: Int; public var coeur: Int; public var parti: Int }
public struct Menace: Codable, Sendable { public let j: Int; public let t: String }   // t : "tempete" | "pillards"

public struct Partie: Codable, Sendable {
    public var graine: Int32
    public var r: Alea
    public var jour = 1, bois = REG.bois, vivres = REG.vivres, act = REG.actions
    public var demonte = [Int](repeating: 0, count: 12)
    public var feux: [Int] = []
    public var froidBonus = 0
    public var vus: [String] = []
    public var ordre: [Int]
    public var gens: [Habitant]
    public var sorti = false
    // couche survie
    public var mode: Mode = .normal
    public var pente = 0.22
    public var r2: Alea
    public var pieces = 2                  // métal
    public var objets: [String] = []
    public var calfeutre: [Int] = []
    public var visites: [Int]
    public var menaces: [Menace] = []
}

// MARK: - Moteur de base
public func nouvelle(_ graine: Int32) -> Partie {
    var r = Alea(graine)
    var ordre = Array(0..<EVTS.count)
    for i in stride(from: ordre.count - 1, to: 0, by: -1) { let k = tronque(r.suivant() * Double(i + 1)); ordre.swapAt(i, k) }
    return Partie(graine: graine, r: r, ordre: ordre, gens: GENS.map { Habitant(id: $0.id, piece: $0.piece, coeur: REG.coeurDepart, parti: 0) },
                  r2: Alea(0), visites: LIEUX.map(\.visites))
}

public func dist(_ a: Int, _ b: Int) -> Int { abs(a / 3 - b / 3) + abs(a % 3 - b % 3) }

/// tri stable (comme Array.prototype.sort de JavaScript)
func triStable<T>(_ a: [T], _ avant: (T, T) -> Int) -> [T] {
    a.enumerated().sorted { let c = avant($0.element, $1.element); return c != 0 ? c < 0 : $0.offset < $1.offset }.map(\.element)
}

public extension Partie {
    func la(_ id: String) -> Int? { gens.firstIndex { $0.id == id && $0.parti == 0 } }
    func a(_ id: String) -> Bool { la(id) != nil }
    var presents: [Int] { gens.indices.filter { gens[$0].parti == 0 } }
    func dans(_ p: Int) -> [Int] { presents.filter { gens[$0].piece == p } }
    mutating func coeur(_ i: Int, _ n: Int) { gens[i].coeur = max(0, min(REG.coeurMax, gens[i].coeur + n)) }
    func habitable(_ p: Int) -> Bool { demonte[p] < 3 }

    /// quand une pièce devient inhabitable, ses occupants vont dans la plus proche qui a de la place ;
    /// sinon ils restent dans la cage d'escalier (la même pièce, glaciale)
    mutating func reloger(_ p: Int) {
        for g in dans(p) {
            let cands = triStable((0..<12).filter { $0 != p && demonte[$0] < 3 && dans($0).count < REG.places }) { dist($0, p) - dist($1, p) }
            if let c = cands.first { gens[g].piece = c }
        }
    }

    /// un événement un jour sur deux, dès le jour 2
    var evenement: Evenement? { jour % 2 == 0 ? EVTS[ordre[(jour / 2 - 1) % EVTS.count]] : nil }

    mutating func choisir(_ k: Int) {
        guard let ev = evenement else { return }
        let e = ev.choix[k]
        bois = max(0, bois + e.b); vivres = max(0, vivres + e.v); act = max(0, act + e.a); froidBonus += e.f
        if e.c != 0 { for g in presents { coeur(g, e.c) } }
        if e.u != 0 { let p = presents; if !p.isEmpty { let i = p[tronque(r.suivant() * Double(p.count))]; coeur(i, e.u) } }
        if e.d != 0 {
            let p = (0..<12).filter { demonte[$0] < 3 }
            if !p.isEmpty { let q = p[tronque(r.suivant() * Double(p.count))]; demonte[q] += 1; if demonte[q] > 2 { reloger(q) } }
        }
    }
    func possible(_ k: Int) -> Bool {
        guard let ev = evenement else { return false }
        let e = ev.choix[k]; return bois + e.b >= 0 && vivres + e.v >= 0 && act + e.a >= 0
    }

    @discardableResult mutating func demonter(_ p: Int) -> Int {
        if act == 0 || demonte[p] > 2 { return 0 }
        let n = REG.gain[demonte[p]] + (a("marius") ? 2 : 0)
        act -= 1; demonte[p] += 1; bois += n
        if demonte[p] > 2 { reloger(p) }
        if let h = GENS.first(where: { $0.piece == p }), let o = la(h.id) { coeur(o, -1) }
        return n
    }

    @discardableResult mutating func reconforter(_ id: String) -> Bool {
        guard act > 0, let g = la(id), !vus.contains(id) else { return false }
        act -= 1; vus.append(id); coeur(g, a("odile") ? 2 : 1); return true
    }

    @discardableResult mutating func deplacer(_ id: String, _ p: Int) -> Bool {
        guard habitable(p), dans(p).count < REG.places, let g = la(id) else { return false }
        gens[g].piece = p; return true
    }

    var coutFeu: Int { max(0, feux.count * REG.poele - (!feux.isEmpty && a("fournier") ? 1 : 0)) }

    @discardableResult mutating func feu(_ p: Int) -> Bool {
        guard habitable(p) else { return false }
        if let i = feux.firstIndex(of: p) { feux.remove(at: i); return true }
        feux.append(p)
        if coutFeu > bois { feux.removeLast(); return false }
        return true
    }

    var froid: Int { max(1, METEO(jour, pente) + froidBonus) }
    var soupe: Int { max(1, Int((Double(presents.count) / 3).rounded(.up)) + 2 - (a("bako") ? 1 : 0) - (objets.contains("filtre") ? 1 : 0)) }

    /// degrés ressentis : 4 et plus on reprend un coeur, 0 ou 1 stable, négatif on en perd un, sous -5 on en perd deux
    func degres(_ p: Int) -> Int {
        let e = p / 3, c = p % 3, f = { (q: Int) in feux.contains(q) }
        let ici = dans(p)
        var t = REG.isol[demonte[p]] - Double(froid) + Double(ici.count) * REG.corps
        if f(p) { t += REG.chaud }
        if e > 0 && f(p - 3) { t += REG.dessus }
        if e > 0 && demonte[p - 3] > 2 { t -= 1 }
        if c > 0 && f(p - 1) { t += REG.cote }
        if c < 2 && f(p + 1) { t += REG.cote }
        if ici.contains(where: { gens[$0].id == "gaston" }) { t += 1 }
        if ici.contains(where: { gens[$0].id == "petrov" }) { t += 2 }
        if e == 3 { t -= a("pablo") ? 0 : 1 }
        if calfeutre.contains(p) { t += 1 }
        return Int(t.rounded(.down)) + 1
    }

    /// temperature affichee au joueur (°C) : 12 + 2 x degres ressentis
    func temperature(_ p: Int) -> Int { 12 + 2 * degres(p) }

    @discardableResult mutating func nuit() -> BilanNuit {
        let s = soupe, faim = vivres < s
        bois -= coutFeu; vivres = max(0, vivres - s)
        var bilan = presents.map { g -> (Int, Int) in
            let t = degres(gens[g].piece)
            var d = t >= REG.bon ? 1 : t >= 0 ? 0 : t >= -5 ? -1 : -2
            if faim { d -= 1 }
            if d < -1 && dans(gens[g].piece).contains(where: { gens[$0].id == "ines" }) { d = -1 }
            return (g, d)
        }
        if let l = la("lila"), jour % 3 == 0 { let p = gens[l].piece; for k in bilan.indices where gens[bilan[k].0].piece == p { bilan[k].1 += 1 } }
        let variations = bilan.map { (g, d) -> (String, Int) in let a0 = gens[g].coeur; coeur(g, d); return (gens[g].id, gens[g].coeur - a0) }
        let partis = presents.filter { gens[$0].coeur <= 0 }
        for g in partis { gens[g].parti = jour }
        jour += 1; act = REG.actions; sorti = false; vus = []; feux = []; froidBonus = 0
        var note: String? = nil
        if jour == 10 && a("victor") { bois += 6; note = "victor_reserve" }
        return BilanNuit(faim: faim, variations: variations, partis: partis.map { gens[$0].id }, note: note)
    }

    var integrite: Int { arrondi(100 - Double(demonte.reduce(0, +)) / 36 * 100) }
    var finie: Bool { jour > REG.jours || presents.isEmpty }
    var fin: Fin {
        let n = presents.count, i = integrite
        return n == 0 ? .vide : n >= 10 && i >= 25 ? .printemps : n >= 9 ? .carcasse : n >= 5 ? .fidele : .murs
    }
}

public struct BilanNuit: Sendable { public let faim: Bool; public let variations: [(String, Int)]; public let partis: [String]; public let note: String? }
public enum Fin: String, Sendable { case printemps, carcasse, fidele, murs, vide }

// MARK: - Couche survie : sorties en ville, fabrication, menaces
public func nouvelleSurvie(_ graine: Int32, _ mode: Mode = .normal) -> Partie {
    var s = nouvelle(graine)
    s.mode = mode; s.pente = mode.pente; s.bois = mode.bois; s.vivres = mode.vivres
    for i in s.gens.indices { s.gens[i].coeur = mode.coeur }
    var r = Alea(graine ^ 0x5bd1e995)
    s.pieces = 2; s.objets = []; s.calfeutre = []; s.visites = LIEUX.map(\.visites)
    func a(_ b: Int) -> Int { b + tronque(r.suivant() * 3) }
    let m1 = a(7), m2 = a(12), m3 = a(17), m4 = a(21), m5 = a(26)
    s.menaces = [.init(j: m1, t: "tempete"), .init(j: m2, t: "pillards"), .init(j: m3, t: "tempete"), .init(j: m4, t: "pillards"), .init(j: m5, t: "tempete")]
    s.r2 = r
    return s
}

public enum ReponsePillards: String, Sendable { case donner, refuser }
public struct ResultatPillards: Sendable { public var repousses = false; public var v = 0, b = 0; public var touches: [String] = [] }
public struct ResultatSortie: Sendable { public let v, b, p: Int; public let blesse: Bool }

public extension Partie {
    mutating func entre(_ ab: (Int, Int)) -> Int { ab.0 + tronque(r2.suivant() * Double(ab.1 - ab.0 + 1)) }
    func aObjet(_ id: String) -> Bool { objets.contains(id) }
    /// une tempête dure 2 jours : aucune sortie, et du froid en plus selon le mode
    var tempete: Bool { menaces.contains { $0.t == "tempete" && (jour == $0.j || jour == $0.j + 1) } }
    var pillards: Bool { menaces.contains { $0.t == "pillards" && jour == $0.j } }
    var annonce: [Menace] { menaces.filter { $0.j > jour && $0.j - jour <= (aObjet("radio") ? 4 : 1) } }

    /// à appeler une fois au début de chaque journée, avant l'événement
    mutating func matin() { if tempete { froidBonus += mode.tempete }; if aObjet("pieges") { vivres += 1 } }

    /// choix : donner (vivres d'abord, puis bois) ou refuser ; la barricade règle tout
    @discardableResult mutating func affronter(_ choix: ReponsePillards) -> ResultatPillards {
        var res = ResultatPillards()
        if aObjet("barricade") { res.repousses = true; return res }
        if choix == .donner {
            let v = min(vivres, mode.don), b = min(bois, mode.don - v)
            vivres -= v; bois -= b; res.v = v; res.b = b; return res
        }
        let c = Array(triStable(presents) { gens[$1].coeur - gens[$0].coeur }.prefix(PILLARDS.cibles))
        for g in c { coeur(g, -min(PILLARDS.coeurs, gens[g].coeur - 1)) }
        res.touches = c.map { gens[$0].id }; return res
    }

    /// une sortie par jour. Blessure : un coeur de plus en moins, jamais le dernier
    @discardableResult mutating func explorer(_ id: String, _ l: Int) -> ResultatSortie? {
        guard act > 0, !sorti, !tempete, let g = la(id), visites[l] > 0, !(gens[g].coeur < 2 && id != "sofia") else { return nil }
        let L = LIEUX[l]
        act -= 1; sorti = true; visites[l] -= 1
        let v = entre(L.v) + (id == "sofia" && L.v.1 > 0 ? 2 : 0)
        let b = entre(L.b) + (id == "karim" ? 2 : 0)
        let p = entre(L.p) + (id == "pablo" ? 1 : 0)
        vivres += v; bois += b; pieces += p
        let blesse = r2.suivant() < L.risque && !aObjet("raquettes")
        if id != "sofia" { coeur(g, -1) }
        if blesse { coeur(g, gens[g].coeur > 1 ? -1 : 0) }
        if L.soin > 0, let m = triStable(presents, { gens[$0].coeur - gens[$1].coeur }).first { coeur(m, L.soin) }
        return ResultatSortie(v: v, b: b, p: p, blesse: blesse)
    }

    @discardableResult mutating func fabriquer(_ id: String, _ piece: Int? = nil) -> Bool {
        guard let o = OBJETS.first(where: { $0.id == id }), act > 0, pieces >= o.p else { return false }
        if o.multiple {
            guard let piece, !calfeutre.contains(piece), habitable(piece) else { return false }
            calfeutre.append(piece)
        } else {
            if aObjet(id) { return false }
            objets.append(id)
        }
        act -= 1; pieces -= o.p; return true
    }

    /// démonter rend aussi une pièce de métal à partir du parquet
    @discardableResult mutating func demonterSurvie(_ p: Int) -> Int {
        let d = demonte[p], n = demonter(p)
        if n > 0 && d > 0 { pieces += 1 }
        return n
    }
}
