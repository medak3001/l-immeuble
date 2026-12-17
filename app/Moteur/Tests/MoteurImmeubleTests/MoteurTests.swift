import XCTest
@testable import MoteurImmeuble

/// Ticket 1 : le portage Swift doit donner EXACTEMENT les mêmes parties que le moteur JavaScript de référence (annexe A).
final class MoteurTests: XCTestCase {
    func fixture(_ nom: String) throws -> Any {
        let u = try XCTUnwrap(Bundle.module.url(forResource: nom, withExtension: "json", subdirectory: "Fixtures"))
        return try JSONSerialization.jsonObject(with: Data(contentsOf: u))
    }

    /// rejoue une liste d'actions ; appelle `apresNuit` après chaque nuit avec le jour qui vient de finir
    func rejouer(_ s: inout Partie, _ actions: [[Any]], apresNuit: (Int, Partie) -> Void) {
        for a in actions {
            let c = a[0] as! String
            switch c {
            case "j": s.matin()
            case "p": s.affronter(ReponsePillards(rawValue: a[1] as! String)!)
            case "e": s.choisir(a[1] as! Int)
            case "d": s.demonterSurvie(a[1] as! Int)
            case "s": s.explorer(a[1] as! String, a[2] as! Int)
            case "c": s.reconforter(a[1] as! String)
            case "k": s.fabriquer(a[1] as! String, a.count > 2 ? a[2] as? Int : nil)
            case "m": s.deplacer(a[1] as! String, a[2] as! Int)
            case "f": s.feu(a[1] as! Int)
            case "n": let j = s.jour; s.nuit(); apresNuit(j, s)
            default: XCTFail("action inconnue \(c)")
            }
        }
    }

    func etat(_ s: Partie) -> String {
        [String(s.jour), String(s.bois), String(s.vivres), String(s.pieces), String(s.act), s.demonte.map(String.init).joined(),
         s.gens.map { "\($0.coeur).\($0.piece).\($0.parti)" }.joined(separator: ","), s.objets.joined(separator: "+"),
         s.calfeutre.map(String.init).joined(separator: "+"), s.visites.map(String.init).joined()].joined(separator: "|")
    }

    func testAleaIdentiqueAuJavaScript() {
        // premières valeurs de alea(2026) calculées par le moteur JS
        var r = Alea(2026)
        let v = (0..<3).map { _ in r.suivant() }
        XCTAssertEqual(v.map { ($0 * 1e9).rounded() }, ATTENDU_ALEA_2026)
    }

    /// Annexe B : graine 2026, mode normal — bois, vivres, métal, voisins, immeuble aux jours 10, 20, 30, fin « murs »
    func testPartieTemoin() throws {
        let t = try fixture("temoin") as! [String: Any]
        var s = nouvelleSurvie(Int32(t["graine"] as! Int), Mode(rawValue: t["mode"] as! String)!)
        var releves: [Int: [Int]] = [:]
        rejouer(&s, t["actions"] as! [[Any]]) { j, p in if [10, 20, 30].contains(j) { releves[j] = [p.bois, p.vivres, p.pieces, p.presents.count, p.integrite] } }
        XCTAssertEqual(releves[10], [0, 9, 11, 12, 58], "jour 10")
        XCTAssertEqual(releves[20], [1, 9, 29, 12, 22], "jour 20")
        XCTAssertEqual(releves[30], [1, 2, 29, 3, 22], "jour 30")
        XCTAssertEqual(s.fin, .murs)
    }

    /// 300 parties tirées au hasard (3 modes, joueurs soigneux ou distraits) : état complet identique après CHAQUE nuit
    func testTroisCentsPartiesIdentiquesAuJavaScript() throws {
        let parties = try fixture("parties_js") as! [[String: Any]]
        var nuits = 0
        for (k, p) in parties.enumerated() {
            var s = nouvelleSurvie(Int32(p["graine"] as! Int), Mode(rawValue: p["mode"] as! String)!)
            let attendus = p["etats"] as! [String]
            var i = 0, ecart = false
            rejouer(&s, p["actions"] as! [[Any]]) { _, q in
                if !ecart, i < attendus.count, etat(q) != attendus[i] { XCTFail("partie \(k) nuit \(i + 1)\n swift \(etat(q))\n js    \(attendus[i])"); ecart = true }
                i += 1
            }
            nuits += i
            XCTAssertEqual(s.fin.rawValue, p["fin"] as! String, "fin partie \(k)")
            XCTAssertEqual(s.integrite, p["integrite"] as! Int, "intégrité partie \(k)")
        }
        print("comparé : \(parties.count) parties, \(nuits) nuits")
    }

    func testMeteoEtTemperature() {
        XCTAssertEqual((1...30).map { METEO($0) }, ATTENDU_METEO)
        let s = nouvelleSurvie(1, .normal)
        for p in 0..<12 { XCTAssertEqual(s.temperature(p), 12 + 2 * s.degres(p)) }
    }

    func testSauvegardeCodable() throws {
        var s = nouvelleSurvie(42, .doux); s.matin(); s.demonterSurvie(3); s.feu(0)
        let d = try JSONEncoder().encode(s); let s2 = try JSONDecoder().decode(Partie.self, from: d)
        XCTAssertEqual(etat(s), etat(s2))
        var a = s, b = s2; a.nuit(); b.nuit(); XCTAssertEqual(etat(a), etat(b), "la graine reprend au même point après reprise")
    }
}
