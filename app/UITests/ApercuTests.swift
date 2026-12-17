import XCTest

/// aperçu visuel des écrans principaux (contrôle à l'oeil avant toute livraison)
final class ApercuTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    func cap(_ nom: String) {
        try? FileManager.default.createDirectory(atPath: "/tmp/immeuble_apercu", withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/immeuble_apercu/\(nom).png"))
    }
    func t(_ app: XCUIApplication, _ id: String, _ s: UInt32 = 1) { let e = app.descendants(matching: .any)[id].firstMatch; if e.waitForExistence(timeout: 4) { e.tap(); sleep(s) } }
    func testParcours() {
        var app = XCUIApplication(); app.launchArguments = ["-sansGuide", "-reset", "-langueJeu", "fr"]; app.launch(); sleep(3); cap("01_accueil")
        app.terminate()
        app = XCUIApplication(); app.launchArguments = ["-sansGuide", "-reset", "-graine", "2026", "-mode", "normal", "-pasPremiere", "-enJeu", "-langueJeu", "fr", "-toutDebloque"]; app.launch(); sleep(3)
        cap("02_ouverture"); t(app, "bouton_commencer"); cap("03_matin"); t(app, "bouton_matin"); sleep(1); cap("04_journee")
        t(app, "piece_5"); cap("05_selection"); t(app, "bouton_demonter"); cap("06_confirmer"); t(app, "confirmer_demonter", 0); usleep(900_000); cap("07_demontage"); sleep(2); cap("08_apres"); t(app, "bouton_deselection")
        t(app, "action_sortir"); cap("09_ville_qui"); t(app, "sortie_sofia"); cap("10_ville_plan"); t(app, "lieu_0", 2); cap("11_ville_retour")
        t(app, "bouton_retour_ville"); sleep(1)
        t(app, "action_fabriquer"); cap("12_atelier"); t(app, "fermer_feuille"); sleep(1)
        t(app, "bouton_soir", 2); cap("13_soir")
        for p in [0, 1, 4] { t(app, "poele_\(p)", 0) }; sleep(2); cap("14_soir_feux")
        t(app, "bouton_nuit", 2); cap("15_bilan")
        t(app, "bouton_bilan", 2); cap("16_matin2"); t(app, "bouton_matin"); sleep(1); cap("17_evenement")
    }
}
