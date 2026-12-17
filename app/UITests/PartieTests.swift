import XCTest

/// Ticket 2 : des parties de 30 jours jouées entièrement par l'interface, sans blocage, avec reprise après fermeture brutale.
final class PartieTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func cap(_ nom: String) {
        try? FileManager.default.createDirectory(atPath: "/tmp/immeuble", withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/immeuble/\(nom).png"))
    }

    func toucher(_ app: XCUIApplication, _ id: String, _ attente: TimeInterval = 0.4) -> Bool {
        let e = app.descendants(matching: .any)[id].firstMatch
        guard e.exists, e.isHittable else { return false }
        e.tap(); usleep(UInt32(attente * 1_000_000)); return true
    }

    func jour(_ app: XCUIApplication) -> Int {
        let t = app.staticTexts["jour"].label
        return Int(t.components(separatedBy: CharacterSet.decimalDigits.inverted).first { !$0.isEmpty } ?? "0") ?? 0
    }

    /// joue jusqu'à la fin ; `couper` : jour auquel on tue l'appli en plein soir pour vérifier la reprise
    func jouer(graine: Int, mode: String, couper: Int? = nil, langue: String = "fr") {
        let app = XCUIApplication()
        app.launchArguments = ["-sansCine", "-gesteAuto", "-nuitRapide", "-nuitAuto", "-sansGuide", "-reset", "-graine", "\(graine)", "-mode", mode, "-pasPremiere", "-enJeu", "-langueJeu", langue, "-toutDebloque"]
        app.launch()
        var coupe = false
        for tour in 0..<700 {
            if app.buttons["bouton_rejouer"].exists { cap("\(mode)_\(graine)_fin"); return }
            if toucher(app, "bouton_commencer") || toucher(app, "bouton_matin") { continue }
            if toucher(app, "pillards_donner") || toucher(app, "bouton_suite") { continue }
            if app.buttons["choix_0"].exists { if app.buttons["choix_0"].isEnabled { _ = toucher(app, "choix_0") } else if app.buttons["choix_1"].isEnabled { _ = toucher(app, "choix_1") } else { XCTAssertTrue(toucher(app, "choix_rien"), "événement sans issue"); cap("\(mode)_\(graine)_evt_rien") }; continue }
            if app.buttons["bouton_bilan"].exists {
                if tour % 7 == 0 { cap("\(mode)_\(graine)_bilan_\(jour(app))") }
                _ = toucher(app, "bouton_bilan", 0.6); continue
            }
            if app.buttons["bouton_soir"].exists {
                // journée : on démonte une pièce encore habitable si le bois manque, puis on passe au soir
                let j = jour(app)
                if j % 2 == 1 {
                    for p in [9, 10, 11, 6, 7, 8, 3, 4, 5, 0, 1, 2] {
                        if toucher(app, "piece_\(p)", 0.2), toucher(app, "bouton_demonter", 0.3) {
                            _ = toucher(app, "confirmer_demonter", 2.2); _ = toucher(app, "bouton_deselection"); break
                        }
                    }
                }
                // un jour sur trois : une expédition en ville (on fouille un pas de plus, puis on rentre)
                if j % 3 == 0, toucher(app, "action_sortir", 0.8) {
                    var parti = false
                    for q in ["sofia", "karim", "pablo", "marius", "bako", "odile"] where toucher(app, "sortie_\(q)", 0.5) {
                        for l in [5, 1, 0, 2, 4, 3] where toucher(app, "lieu_\(l)", 1.2) { parti = true; break }
                        break
                    }
                    if parti {
                        XCTAssertTrue(app.buttons["exp_rentrer"].waitForExistence(timeout: 5), "l'expédition ne s'ouvre pas")
                        if j % 2 == 0 { _ = toucher(app, "exp_pousser", 1.0) }
                        if j == 9 { cap("\(mode)_\(graine)_expedition") }
                        XCTAssertTrue(app.buttons["exp_rentrer"].waitForExistence(timeout: 5)); _ = toucher(app, "exp_rentrer", 0.8)
                        XCTAssertTrue(app.buttons["bouton_retour_ville"].waitForExistence(timeout: 5), "pas d'écran de retour"); _ = toucher(app, "bouton_retour_ville", 1.0)
                    } else { _ = toucher(app, "fermer_feuille", 0.8) }
                }
                if tour % 9 == 0 { cap("\(mode)_\(graine)_jour_\(j)") }
                _ = toucher(app, "bouton_soir", 0.8); continue
            }
            if app.buttons["bouton_nuit"].exists {
                if !toucher(app, "bouton_memes", 0.3) { for p in [3, 4, 5, 0, 1, 2] { _ = toucher(app, "poele_\(p)", 0.15) } }
                if let c = couper, !coupe, jour(app) >= c {
                    // fermeture brutale en plein soir : la partie doit reprendre au même point
                    cap("\(mode)_\(graine)_avant_coupure")
                    let j = jour(app)
                    app.terminate(); coupe = true; sleep(2)
                    app.launchArguments = ["-sansCine", "-gesteAuto", "-nuitRapide", "-nuitAuto", "-sansGuide", "-enJeu", "-toutDebloque"]; app.launch()
                    XCTAssertTrue(app.staticTexts["jour"].waitForExistence(timeout: 8), "la partie ne reprend pas")
                    XCTAssertEqual(jour(app), j, "reprise au mauvais jour")
                    cap("\(mode)_\(graine)_apres_coupure")
                    continue
                }
                _ = toucher(app, "bouton_nuit", 1.0); continue
            }
            usleep(300_000)
        }
        XCTFail("partie bloquée (\(mode), graine \(graine)) au jour \(jour(app))"); cap("\(mode)_\(graine)_BLOQUE")
    }

    func testPartieDoux() { jouer(graine: 11, mode: "doux", couper: 6) }
    func testPartieNormale() { jouer(graine: 2026, mode: "normal", couper: 14) }
    func testPartieGrandFroidAnglais() { jouer(graine: 77, mode: "rude", couper: 22, langue: "en") }
}
