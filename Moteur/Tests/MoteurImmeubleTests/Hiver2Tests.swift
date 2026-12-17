import XCTest
@testable import MoteurImmeuble

/// couche v2 (17/12) : expéditions, demandes, incidents, nuit. Le moteur de base n'est pas touché (MoteurTests reste la référence).
final class Hiver2Tests: XCTestCase {
    func testPremierPasSurEtPerteTotale() {
        for g in 1...200 {
            var (s, x) = nouvelleV2(Int32(g), .normal)
            let l = g % 6
            XCTAssertTrue(partir(&s, &x, "sofia", l))
            XCTAssertEqual(x.expedition?.pas, 1)
            XCTAssertEqual(dangerExpedition(s, lieu: l, pasFaits: 0), 0)
            let avant = (s.bois, s.vivres, s.pieces)
            var perdu = false
            while let e = x.expedition, e.issue == nil, e.pas < Expedition.pasMax { if pousser(&s, &x) == .perdu { perdu = true } }
            let r = rentrer(&s, &x)!
            XCTAssertNil(x.expedition)
            if perdu { XCTAssertTrue(r.perdu); XCTAssertEqual(s.bois, avant.0); XCTAssertEqual(s.vivres, avant.1); XCTAssertEqual(s.pieces, avant.2) }
            else { XCTAssertEqual(r.tresors.count >= 1, true, "le fond du lieu donne toujours un trésor"); XCTAssertGreaterThanOrEqual(s.bois + s.vivres + s.pieces, avant.0 + avant.1 + avant.2) }
            XCTAssertFalse(partir(&s, &x, "karim", l), "une seule sortie par jour")
        }
    }
    func testDangerCroissant() {
        let (s, _) = nouvelleV2(7, .normal)
        for l in 0..<6 { for k in 1..<4 { XCTAssertLessThan(dangerExpedition(s, lieu: l, pasFaits: k), dangerExpedition(s, lieu: l, pasFaits: k + 1)) } }
    }
    /// 300 hivers joués au hasard jusqu'au bout : jamais de blocage, jamais de valeur négative, même graine = même hiver
    func testHiversAuHasard() {
        func jouer(_ g: Int32) -> (Int, Int, Int, Int) {
            var (s, x) = nouvelleV2(g, [.doux, .normal, .rude][Int(g) % 3], atout: Int(g) % 4 == 0 ? ATOUTS[Int(g) % ATOUTS.count] : nil)
            var h = Alea(g &* 31)
            var gardeFou = 0
            while !s.finie {
                gardeFou += 1; XCTAssertLessThan(gardeFou, 40)
                s.matin(); matinV2(&s, &x)
                if s.pillards { s.affronter(h.suivant() < 0.5 ? .donner : .refuser) }
                if s.evenement != nil { if s.possible(0) { s.choisir(0) } else if s.possible(1) { s.choisir(1) } }
                if h.suivant() < 0.6, let q = s.presents.first(where: { s.gens[$0].coeur >= 2 }) {
                    let l = Int(h.suivant() * 6)
                    if partir(&s, &x, s.gens[q].id, l) {
                        while let e = x.expedition, e.issue == nil, e.pas < Expedition.pasMax, h.suivant() < 0.55 { pousser(&s, &x) }
                        rentrer(&s, &x)
                    }
                }
                if h.suivant() < 0.5, let q = s.presents.last, s.reconforter(s.gens[q].id) { apresReconfort(&s, &x, s.gens[q].id) }
                while s.act > 0 && s.bois < 14 { let p = Int(h.suivant() * 12); if s.demonterSurvie(p) > 0 { apresDemontage(&s, &x, p) } else if !(0..<12).contains(where: { s.demonte[$0] < 3 }) { break } }
                for p in 0..<12 where !s.dans(p).isEmpty && h.suivant() < 0.6 { s.feu(p) }
                for i in incidentsDeNuit(s, &x) { repondre(&s, &x, i, h.suivant() < 0.5 ? 0 : 1) }
                let b = nuitV2(&s, &x)
                XCTAssertGreaterThanOrEqual(s.bois, 0); XCTAssertGreaterThanOrEqual(s.vivres, 0); XCTAssertGreaterThanOrEqual(s.pieces, 0)
                XCTAssertEqual(b.variations.count >= 0, true)
            }
            XCTAssertGreaterThanOrEqual(score(s, x), 0)
            return (s.jour, s.presents.count, score(s, x), x.demandesTenues + x.demandesRatees)
        }
        var demandes = 0
        for g in 1...300 { let a = jouer(Int32(g)), b = jouer(Int32(g)); XCTAssertTrue(a == b, "hiver \(g) non déterministe"); demandes += a.3 }
        XCTAssertGreaterThan(demandes, 300, "les voisins doivent demander des choses")
    }
    func testIncidentsToujoursJouables() {
        for g in 1...300 {
            var (s, x) = nouvelleV2(Int32(g), .normal)
            s.jour = 1 + g % 28; if g % 2 == 0 { s.feu(3); s.feu(4) }
            let inc = incidentsDeNuit(s, &x)
            XCTAssertFalse(inc.isEmpty); XCTAssertLessThanOrEqual(inc.count, 3)
            XCTAssertEqual(Set(inc.map(\.type)).count, inc.count, "pas deux fois le même incident dans la nuit")
            for i in inc { repondre(&s, &x, i, g % 2) }
            XCTAssertGreaterThanOrEqual(s.bois, 0); XCTAssertGreaterThanOrEqual(s.vivres, 0)
        }
    }
    func testAmisEtBrouilles() {
        for id in GENS.map(\.id) { XCTAssertNotNil(ami(id)); XCTAssertNotNil(brouille(id)); XCTAssertNotEqual(ami(id), brouille(id)) }
        var (s, x) = nouvelleV2(3, .doux)
        for i in s.gens.indices { s.gens[i].coeur = 3 }
        XCTAssertTrue(s.deplacer("gaston", 1))            // Odile (loge) et Gaston : amis
        for p in 0..<12 { s.feu(p) }
        s.bois = 100; for p in 0..<12 where !s.feux.contains(p) { s.feu(p) }
        let b = nuitV2(&s, &x)
        XCTAssertTrue(b.duos.contains { Set($0) == ["odile", "gaston"] })
        XCTAssertGreaterThanOrEqual(b.variations["odile"] ?? 0, 1)
    }
}
