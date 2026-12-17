import XCTest

/// aperçu visuel des écrans principaux, version v2 (contrôle à l'oeil avant toute livraison)
final class ApercuTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    func cap(_ nom: String) {
        try? FileManager.default.createDirectory(atPath: "/tmp/immeuble_apercu", withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/immeuble_apercu/\(nom).png"))
    }
    @discardableResult func t(_ app: XCUIApplication, _ id: String, _ s: Double = 1) -> Bool {
        let e = app.descendants(matching: .any)[id].firstMatch
        guard e.waitForExistence(timeout: 5) else { return false }
        e.tap(); usleep(UInt32(s * 1_000_000)); return true
    }
    func testParcours() {
        let app = XCUIApplication(); app.launchArguments = ["-sansCine", "-gesteAuto", "-sansGuide", "-sansChrono", "-reset", "-graine", "2026", "-mode", "normal", "-pasPremiere", "-enJeu", "-langueJeu", "fr", "-toutDebloque"]; app.launch(); sleep(3)
        t(app, "bouton_commencer"); t(app, "bouton_matin"); sleep(1); cap("04_journee")
        // fiche d'un voisin
        t(app, "piece_5"); cap("05_selection"); XCTAssertTrue(t(app, "fiche_lila"), "fiche du voisin"); cap("05_fiche"); t(app, "fermer_feuille"); t(app, "bouton_deselection")
        // expédition : on fouille jusqu'à perdre ou jusqu'au fond
        t(app, "action_sortir"); cap("09_ville_qui"); t(app, "sortie_sofia"); cap("10_ville_plan"); XCTAssertTrue(t(app, "lieu_0", 2.5), "lieu"); cap("11_exp_pas1")
        XCTAssertTrue(app.buttons["exp_pousser"].waitForExistence(timeout: 4), "pas de bouton pour fouiller plus loin")
        app.buttons["exp_pousser"].tap(); usleep(700_000); cap("12_exp_suspense"); sleep(2); cap("13_exp_pas2")
        if app.buttons["exp_pousser"].exists { app.buttons["exp_pousser"].tap(); sleep(3); cap("14_exp_pas3") }
        XCTAssertTrue(t(app, "exp_rentrer", 2.5), "rentrer"); cap("15_exp_retour"); XCTAssertTrue(t(app, "bouton_retour_ville"), "retour")
        // soir : deux amis dans la même pièce, puis la nuit et son incident
        t(app, "bouton_soir", 2); t(app, "voisin_gaston", 1); cap("16_soir_choisi"); t(app, "piece_1", 1)
        for p in [0, 1, 4] { t(app, "poele_\(p)", 0.3) }; sleep(1); cap("17_soir_feux")
        t(app, "bouton_nuit", 0.5); cap("18_nuit_calme")
        XCTAssertTrue(app.buttons["incident_0"].waitForExistence(timeout: 12), "pas d'incident la première nuit"); usleep(600_000); cap("19_incident")
        (app.buttons["incident_0"].isEnabled ? app.buttons["incident_0"] : app.buttons["incident_1"]).tap(); usleep(900_000); cap("20_incident_suite")
        XCTAssertTrue(app.buttons["bouton_bilan"].waitForExistence(timeout: 20), "pas de bilan après la nuit"); sleep(1); cap("21_bilan")
        t(app, "bouton_bilan", 2); cap("22_matin2_demande"); XCTAssertTrue(app.descendants(matching: .any)["demande_matin"].exists, "pas de demande au jour 2")
        t(app, "bouton_matin", 1); if app.buttons["choix_0"].exists { t(app, app.buttons["choix_0"].isEnabled ? "choix_0" : "choix_1", 1) }
        cap("23_journee2_puce"); XCTAssertTrue(app.descendants(matching: .any)["puce_demande"].exists, "la demande n'est pas rappelée")
    }
    func testCarnetEtAccueil() {
        let app = XCUIApplication(); app.launchArguments = ["-sansCine", "-gesteAuto", "-sansGuide", "-reset", "-langueJeu", "fr", "-toutDebloque", "-carnetPlein"]; app.launch(); sleep(3); cap("01_accueil")
        XCTAssertTrue(t(app, "bouton_carnet"), "carnet"); cap("02_carnet"); app.swipeUp(); sleep(1); cap("02_carnet_b"); t(app, "fermer_feuille")
        XCTAssertTrue(t(app, "bouton_defi"), "défi"); cap("03_defi"); app.buttons.matching(NSPredicate(format: "label == 'Annuler'")).firstMatch.tap(); sleep(1)
        XCTAssertTrue(t(app, "bouton_nouveau"), "nouveau"); XCTAssertTrue(t(app, "atout_bois", 0.5), "atouts"); cap("03_modes_atouts")
    }
}
