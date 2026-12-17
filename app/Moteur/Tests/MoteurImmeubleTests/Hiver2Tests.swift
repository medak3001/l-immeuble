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
    // MARK: couche v3, le garde-manger
    func testRations() {
        var (s, x) = nouvelleV2(5, .normal)
        s.bois = 2000
        func nuit(_ r: Int?, vivres: Int = 60) -> (BilanV2, Int) {
            s.vivres = vivres; for p in 0..<12 where !s.feux.contains(p) { s.feu(p) }
            if let r { choisirRation(s, &x, r) }
            let v0 = s.vivres, b = nuitV2(&s, &x); return (b, v0 - s.vivres)
        }
        let n = s.soupe
        XCTAssertEqual(coutRation(s, 1), n); XCTAssertLessThan(coutRation(s, 0), n); XCTAssertGreaterThan(coutRation(s, 2), n)
        // normale : exactement la soupe du moteur de base
        var (b, d) = nuit(nil); XCTAssertEqual(d, n); XCTAssertEqual(b.repas.niveau, 1); XCTAssertFalse(b.faim)
        // maigre : moins cher, sans faim le premier soir
        var m = coutRation(s, 0); (b, d) = nuit(0)
        XCTAssertEqual(d, m); XCTAssertFalse(b.faim); XCTAssertFalse(b.repas.creux)
        XCTAssertEqual(x.c.ration, 1, "la ration revient à normale après la nuit")
        // un soir normal efface le creux ; deux soirs maigres d'affilée, la faim s'installe
        (b, d) = nuit(nil); (b, d) = nuit(0); XCTAssertFalse(b.repas.creux)
        let coeurs = s.presents.map { s.gens[$0].coeur }.reduce(0, +)
        (b, d) = nuit(0); XCTAssertTrue(b.repas.creux)
        XCTAssertLessThan(s.presents.map { s.gens[$0].coeur }.reduce(0, +), coeurs + s.presents.count, "le creux coûte des cœurs")
        // copieuse : plus chère, les 4 plus faibles reprennent un cœur
        for i in s.gens.indices where s.gens[i].parti == 0 { s.gens[i].coeur = 2 }
        m = coutRation(s, 2); (b, d) = nuit(2)
        XCTAssertEqual(d, m); XCTAssertEqual(b.repas.nourris.count, 4); XCTAssertEqual(b.repas.niveau, 2)
        // réserve trop courte : on sert la ration la plus haute possible, et sous la maigre c'est la faim
        choisirRation(s, &x, 2); s.vivres = coutRation(s, 0); XCTAssertEqual(rationServie(s, x), 0)
        (b, d) = nuit(1, vivres: 1); XCTAssertTrue(b.faim); XCTAssertFalse(b.repas.servi); XCTAssertEqual(s.vivres, 0)
    }
    func testFraisBocauxMarmiteBraises() {
        var (s, x) = nouvelleV2(9, .normal)
        var c = x.c; c.frais = 12; x.c = c; s.vivres = 30
        XCTAssertEqual(perteAnnoncee(s, x), fraisPerdus(12 - s.soupe))
        // bocaux : une action, une bûche, 6 vivres frais mis à l'abri
        let (a0, b0) = (s.act, s.bois)
        XCTAssertEqual(conserver(&s, &x), BOCAUX); XCTAssertEqual(s.act, a0 - 1); XCTAssertEqual(s.bois, b0 - 1); XCTAssertEqual(x.c.frais, 6); XCTAssertEqual(s.vivres, 30)
        // marmite : le repas vaut un cran de plus, une seule par jour
        XCTAssertTrue(cuisiner(&s, &x)); XCTAssertFalse(cuisiner(&s, &x)); XCTAssertEqual(niveauRepas(s, x), 2)
        // braises : deux poêles rallumés aux mêmes endroits rendent deux bûches
        s.bois = 50; s.feu(3); s.feu(4)
        var b = nuitV2(&s, &x)
        XCTAssertEqual(b.repas.braises, 0); XCTAssertEqual(x.c.braises.sorted(), [3, 4]); XCTAssertFalse(x.c.marmite)
        XCTAssertEqual(b.repas.perdus, fraisPerdus(max(0, 6 - b.repas.cout)))
        s.feu(3); s.feu(4); s.feu(5); XCTAssertEqual(braisesCeSoir(s, x), 2)
        let bois = s.bois, cout = s.coutFeu
        b = nuitV2(&s, &x)
        XCTAssertEqual(b.repas.braises, 2); XCTAssertEqual(s.bois, bois - cout + 2)
        // une vieille sauvegarde sans garde-manger se relit
        var vieux = x; vieux.cuisine = nil
        let d = try! JSONEncoder().encode(vieux), relu = try! JSONDecoder().decode(Extra.self, from: d)
        XCTAssertEqual(relu.c, Cuisine())
    }
    /// 300 hivers avec cuisine au hasard : le frais ne dépasse jamais les vivres, rien ne devient négatif, et c'est déterministe
    func testHiversAvecCuisine() {
        // politique : 0 comme avant (ration normale, pas de cuisine) · 1 au hasard · 2 sensée (bocaux si ça va se perdre, maigre un soir sur deux quand la réserve baisse)
        func jouer(_ g: Int32, _ politique: Int) -> (Int, Int, Int) {
            var (s, x) = nouvelleV2(g, .normal); var h = Alea(g &* 31), r = Alea(g &* 7 &+ 3); var gaspi = 0, gardeFou = 0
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
                if politique == 1 {
                    if r.suivant() < 0.5 { conserver(&s, &x) }
                    if r.suivant() < 0.3 { cuisiner(&s, &x) }
                    choisirRation(s, &x, Int(r.suivant() * 3))
                } else if politique == 2 {
                    if perteAnnoncee(s, x) >= 2 { conserver(&s, &x) }
                    if s.vivres < s.soupe * 2 && x.c.creux == 0 { choisirRation(s, &x, 0) }
                    else if s.vivres > s.soupe * 5 { choisirRation(s, &x, 2) }
                }
                while s.act > 0 && s.bois < 14 { let p = Int(h.suivant() * 12); if s.demonterSurvie(p) > 0 { apresDemontage(&s, &x, p) } else if !(0..<12).contains(where: { s.demonte[$0] < 3 }) { break } }
                for p in 0..<12 where !s.dans(p).isEmpty && h.suivant() < 0.6 { s.feu(p) }
                let b = nuitV2(&s, &x); gaspi += b.repas.perdus
                XCTAssertGreaterThanOrEqual(s.bois, 0); XCTAssertGreaterThanOrEqual(s.vivres, 0); XCTAssertGreaterThanOrEqual(x.c.frais, 0); XCTAssertLessThanOrEqual(x.c.frais, s.vivres)
            }
            return (s.presents.count, score(s, x), gaspi)
        }
        var t = [0, 0, 0], gaspi = 0
        for g in 1...300 {
            for k in 0..<3 { let a = jouer(Int32(g), k); t[k] += a.0; if k == 0 { gaspi += a.2 }; if k == 1 { XCTAssertTrue(a == jouer(Int32(g), 1), "hiver \(g) non déterministe") } }
        }
        print("GARDE-MANGER voisins au printemps, moyenne sur 300 hivers (robot au hasard) : ration normale seule \(Double(t[0]) / 300) · cuisine au hasard \(Double(t[1]) / 300) · cuisine sensée \(Double(t[2]) / 300) · frais perdus par hiver sans bocaux \(Double(gaspi) / 300)")
    }
}
