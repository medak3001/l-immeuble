import XCTest

/// 17/12 : les gestes au doigt, faits pour de vrai (pas de mode automatique)
final class GestesTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    func cap(_ nom: String) {
        try? FileManager.default.createDirectory(atPath: "/tmp/immeuble_gestes", withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/immeuble_gestes/\(nom).png"))
    }
    func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }
    @discardableResult func t(_ app: XCUIApplication, _ id: String, _ s: Double = 0.8) -> Bool {
        let e = el(app, id); guard e.waitForExistence(timeout: 5) else { return false }
        e.tap(); usleep(UInt32(s * 1_000_000)); return true
    }
    func lancer(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sansCine", "-sansGuide", "-sansChrono", "-reset", "-graine", "2026", "-mode", "normal", "-pasPremiere", "-enJeu", "-langueJeu", "fr", "-toutDebloque"] + extra
        app.launch(); sleep(3); t(app, "bouton_commencer"); t(app, "bouton_matin"); sleep(1); return app
    }
    func bois(_ app: XCUIApplication) -> Int { Int(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Bois '")).firstMatch.label.components(separatedBy: " ").last ?? "") ?? -1 }
    func tirer(_ e: XCUIElement, dx: CGFloat, dy: CGFloat) {
        let a = e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        a.press(forDuration: 0.08, thenDragTo: a.withOffset(CGVector(dx: dx, dy: dy)))
    }
    /// les trois étapes du démontage d'une même pièce : vis, lattes, volets ; annuler ne coûte rien
    func testDemontageAuDoigt() {
        let app = lancer()
        let avant = bois(app)
        t(app, "piece_11"); t(app, "bouton_demonter"); t(app, "confirmer_demonter")
        XCTAssertTrue(el(app, "vis_0").waitForExistence(timeout: 4), "pas de vis à dévisser"); cap("1_vis_debut")
        t(app, "geste_annuler"); XCTAssertEqual(bois(app), avant, "annuler le geste ne doit rien démonter")
        t(app, "bouton_demonter"); t(app, "confirmer_demonter")
        for k in 0..<5 { for _ in 0..<3 { el(app, "vis_\(k)").tap(); usleep(150_000) }; if k == 2 { cap("1_vis_milieu") } }
        sleep(3); XCTAssertGreaterThan(bois(app), avant, "les meubles démontés doivent donner du bois")
        let b1 = bois(app)
        t(app, "bouton_demonter"); t(app, "confirmer_demonter")
        XCTAssertTrue(el(app, "latte_0").waitForExistence(timeout: 4), "pas de lattes"); cap("2_lattes_debut")
        for k in 0..<6 { tirer(el(app, "latte_\(k)"), dx: 0, dy: -120); usleep(300_000); if k == 2 { cap("2_lattes_milieu") } }
        sleep(3); XCTAssertGreaterThan(bois(app), b1, "le parquet arraché doit donner du bois")
        let b2 = bois(app)
        t(app, "bouton_demonter"); t(app, "confirmer_demonter")
        XCTAssertTrue(el(app, "volet_0").waitForExistence(timeout: 4), "pas de volets"); cap("3_volets_debut")
        tirer(el(app, "volet_0"), dx: -140, dy: 0); usleep(400_000); cap("3_volets_milieu"); tirer(el(app, "volet_1"), dx: 140, dy: 0)
        sleep(3); XCTAssertGreaterThan(bois(app), b2, "les volets décrochés doivent donner du bois")
    }
    func nuit(_ type: String, _ faire: (XCUIApplication) -> Void) {
        let app = lancer(["-incident", type])
        t(app, "bouton_soir", 2); t(app, "poele_0", 0.3)
        t(app, "bouton_nuit", 0.5)
        XCTAssertTrue(app.buttons["incident_0"].waitForExistence(timeout: 12), "pas d'incident \(type)")
        app.buttons["incident_0"].tap(); sleep(1)
        XCTAssertTrue(el(app, "geste").waitForExistence(timeout: 4), "le geste \(type) ne s'ouvre pas"); cap("n_\(type)_debut")
        faire(app); usleep(400_000); cap("n_\(type)_fin")
        XCTAssertTrue(el(app, "incident_suite").waitForExistence(timeout: 6), "le geste \(type) ne se termine pas")
        XCTAssertTrue(app.buttons["bouton_bilan"].waitForExistence(timeout: 25), "pas de bilan après \(type)")
    }
    func testVitre() {
        nuit("vitre") { app in
            for k in 0..<3 { self.tirer(self.el(app, "planche_\(k)"), dx: CGFloat(1 - k) * 60, dy: -180 + CGFloat(k) * 30); usleep(350_000) }
            self.cap("n_vitre_planches")
            for k in 0..<3 { for _ in 0..<2 { self.el(app, "clou_\(k)").tap(); usleep(200_000) } }
        }
    }
    func testToit() {
        nuit("toit") { app in
            let z = self.el(app, "toit_neige")
            for r in 0..<3 {
                let y = 0.26 + 0.17 * Double(r)
                z.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: y)).press(forDuration: 0.05, thenDragTo: z.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: y)))
                if r == 0 { self.cap("n_toit_milieu") }
            }
        }
    }
    func testPoele() {
        nuit("poele") { app in
            let porte = self.el(app, "porte_poele").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            for k in 0..<3 {
                self.el(app, "buche_\(k)").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.08, thenDragTo: porte)
                usleep(350_000); if k == 1 { self.cap("n_poele_milieu") }
            }
        }
    }
    /// l'expédition au doigt : dégager le chemin, ouvrir les caisses, fouiller plus loin, rouvrir des caisses
    func testExpeditionAuDoigt() {
        let app = lancer(["-chemin", "0"])
        t(app, "action_sortir"); t(app, "sortie_sofia"); XCTAssertTrue(t(app, "lieu_0", 1.5), "lieu")
        XCTAssertTrue(el(app, "branche_0").waitForExistence(timeout: 4), "pas de chemin à dégager"); cap("e_chemin_debut")
        tirer(el(app, "branche_1"), dx: 150, dy: 0); usleep(300_000); tirer(el(app, "branche_0"), dx: -150, dy: 0); usleep(300_000); cap("e_chemin_milieu")
        balayer(app, [(0.24, 0.8), (0.52, 0.86), (0.78, 0.8), (0.5, 0.64)])
        XCTAssertTrue(el(app, "caisse_0").waitForExistence(timeout: 5), "pas de caisses à ouvrir"); sleep(1); cap("e_caisses_fermees")
        XCTAssertFalse(app.buttons["exp_pousser"].exists, "on ne doit pas pouvoir avancer avant d'avoir fouillé")
        for k in 0..<3 { el(app, "caisse_\(k)").tap(); usleep(450_000); if k == 1 { cap("e_caisses_milieu") } }
        XCTAssertTrue(app.buttons["exp_pousser"].waitForExistence(timeout: 4), "après la fouille on doit pouvoir continuer"); cap("e_apres_fouille")
        app.buttons["exp_pousser"].tap(); sleep(3)
        if el(app, "caisse_0").exists { for k in 0..<3 { el(app, "caisse_\(k)").tap(); usleep(450_000) }; sleep(1); cap("e_pas2") }
        XCTAssertTrue(t(app, "exp_rentrer", 2), "rentrer"); XCTAssertTrue(t(app, "bouton_retour_ville"), "retour")
    }
    func balayer(_ app: XCUIApplication, _ pts: [(Double, Double)]) {
        let z = el(app, "chemin_neige")
        for (x, y) in pts { z.coordinate(withNormalizedOffset: CGVector(dx: x - 0.08, dy: y)).press(forDuration: 0.05, thenDragTo: z.coordinate(withNormalizedOffset: CGVector(dx: x + 0.08, dy: y))) }
    }
    /// les deux autres chemins : la grille gelée (glace à casser) et la barricade (caisses à écarter)
    func testCheminGrille() {
        let app = lancer(["-chemin", "1"])
        t(app, "action_sortir"); t(app, "sortie_sofia"); XCTAssertTrue(t(app, "lieu_1", 1.5), "lieu")
        XCTAssertTrue(el(app, "glace_0").waitForExistence(timeout: 4), "pas de glace à casser"); cap("c1_debut")
        for k in 0..<3 { for i in 0..<3 { el(app, "glace_\(k)").tap(); usleep(220_000); if k == 0 && i == 1 { cap("c1_coup") } } }
        cap("c1_milieu"); balayer(app, [(0.3, 0.84), (0.7, 0.84)])
        XCTAssertTrue(el(app, "caisse_0").waitForExistence(timeout: 5), "le chemin de la grille ne se termine pas")
    }
    func testCheminBarricade() {
        let app = lancer(["-chemin", "2"])
        t(app, "action_sortir"); t(app, "sortie_sofia"); XCTAssertTrue(t(app, "lieu_5", 1.5), "lieu")
        XCTAssertTrue(el(app, "caisse_2").waitForExistence(timeout: 4), "pas de barricade"); cap("c2_debut")
        tirer(el(app, "caisse_2"), dx: 160, dy: 0); usleep(300_000); tirer(el(app, "caisse_0"), dx: -160, dy: 0); usleep(300_000); cap("c2_milieu")
        tirer(el(app, "caisse_1"), dx: 160, dy: 0); usleep(300_000); tirer(el(app, "branche_3"), dx: -160, dy: 0); usleep(300_000)
        balayer(app, [(0.2, 0.86), (0.82, 0.86)])
        XCTAssertTrue(el(app, "exp_fouillez").waitForExistence(timeout: 5), "la barricade ne se termine pas")
    }
    /// fabriquer à l'établi : quatre morceaux à replacer, trois rivets à frapper ; renoncer ne coûte rien
    func testFabrication() {
        let app = lancer(["-metal", "9"])
        func metal() -> Int { Int(app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Métal '")).firstMatch.label.components(separatedBy: " ").last ?? "") ?? -1 }
        XCTAssertEqual(metal(), 9)
        t(app, "action_fabriquer"); XCTAssertTrue(t(app, "objet_filtre"), "objet")
        XCTAssertTrue(el(app, "morceau_0").waitForExistence(timeout: 4), "pas d'assemblage"); cap("f_debut")
        t(app, "geste_annuler"); t(app, "fermer_feuille"); XCTAssertEqual(metal(), 9, "renoncer ne doit rien coûter")
        t(app, "action_fabriquer"); t(app, "objet_filtre")
        for k in 0..<4 {
            el(app, "morceau_\(k)").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.08, thenDragTo: el(app, "fente_\(k)").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)))
            usleep(350_000); if k == 1 { cap("f_milieu") }
        }
        XCTAssertTrue(el(app, "rivet_0").waitForExistence(timeout: 3), "pas de rivets après l'assemblage"); cap("f_rivets")
        for k in 0..<3 { for i in 0..<2 { el(app, "rivet_\(k)").tap(); usleep(180_000); if k == 1 && i == 0 { cap("f_frappe") } } }
        sleep(3); XCTAssertEqual(metal(), 5, "le filtre coûte 4 métal"); cap("f_fin")
    }
    /// la cinématique de la tempête : elle se joue, on peut la passer, et le matin suit
    func testCinematique() {
        let app = XCUIApplication()
        app.launchArguments = ["-cine", "-sansGuide", "-reset", "-graine", "2026", "-mode", "normal", "-pasPremiere", "-enJeu", "-langueJeu", "fr", "-toutDebloque"]
        app.launch(); sleep(3); t(app, "bouton_commencer", 0.3)
        XCTAssertTrue(app.buttons["cine_passer"].waitForExistence(timeout: 5), "la cinématique ne démarre pas")
        sleep(2); cap("v_02s"); sleep(4); cap("v_06s"); sleep(4); cap("v_10s"); sleep(3); cap("v_13s")
        XCTAssertTrue(app.buttons["bouton_matin"].waitForExistence(timeout: 8), "après le film, le matin doit s'afficher")
        XCTAssertFalse(app.buttons["cine_passer"].exists, "le film doit se fermer tout seul")
        app.terminate()
        app.launchArguments = ["-cine", "-sansGuide", "-reset", "-graine", "2026", "-mode", "normal", "-pasPremiere", "-enJeu", "-langueJeu", "fr", "-toutDebloque"]
        app.launch(); sleep(3); t(app, "bouton_commencer", 1.5)
        XCTAssertTrue(t(app, "cine_passer"), "bouton passer"); XCTAssertTrue(app.buttons["bouton_matin"].waitForExistence(timeout: 4), "passer doit mener au matin")
    }
}
