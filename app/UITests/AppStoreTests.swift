import XCTest

/// Captures App Store : vraies captures du jeu, langue et dossier passés par TEST_RUNNER_LANGUE / TEST_RUNNER_DOSSIER.
final class AppStoreTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }
    var langue: String { ProcessInfo.processInfo.environment["LANGUE"] ?? "fr" }
    var dossier: String { ProcessInfo.processInfo.environment["DOSSIER"] ?? "/tmp/immeuble_as" }
    func cap(_ nom: String) {
        try? FileManager.default.createDirectory(atPath: dossier, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dossier)/\(nom).png"))
    }
    @discardableResult func t(_ app: XCUIApplication, _ id: String, _ s: Double = 1) -> Bool {
        let e = app.descendants(matching: .any)[id].firstMatch
        guard e.waitForExistence(timeout: 6) else { return false }
        e.tap(); usleep(UInt32(s * 1_000_000)); return true
    }
    /// écran d'achat (capture demandée par la revue de l'achat intégré)
    func testAchat() {
        let app = XCUIApplication(); app.launchArguments = ["-sansCine", "-sansGuide", "-reset", "-graine", "2026", "-mode", "normal", "-pasPremiere", "-ecranAchat", "-langueJeu", langue, "-sansAvis"]; app.launch(); sleep(5); cap("99_achat")
    }
    func testCaptures() {
        let acc = XCUIApplication(); acc.launchArguments = ["-sansCine", "-gesteAuto", "-sansGuide", "-reset", "-langueJeu", langue, "-toutDebloque", "-carnetPlein", "-sansAvis"]; acc.launch(); sleep(4); cap("06_accueil")
        acc.terminate()
        let app = XCUIApplication(); app.launchArguments = ["-sansCine", "-gesteAuto", "-sansGuide", "-sansChrono", "-reset", "-graine", "2026", "-mode", "normal", "-pasPremiere", "-enJeu", "-langueJeu", langue, "-toutDebloque", "-sansAvis"]; app.launch(); sleep(3)
        t(app, "bouton_commencer"); t(app, "bouton_matin"); sleep(1); cap("01_journee")
        t(app, "piece_5"); if t(app, "fiche_lila", 1.2) { cap("03_voisin") }; t(app, "fermer_feuille"); t(app, "bouton_deselection")
        t(app, "action_sortir"); t(app, "sortie_sofia"); cap("04_ville"); t(app, "lieu_0", 2.5)
        if app.buttons["exp_pousser"].waitForExistence(timeout: 4) { app.buttons["exp_pousser"].tap(); sleep(3) }
        t(app, "exp_rentrer", 2.5); t(app, "bouton_retour_ville")
        t(app, "bouton_soir", 2); t(app, "voisin_gaston", 1); t(app, "piece_1", 1)
        for p in [0, 1, 4] { t(app, "poele_\(p)", 0.3) }; sleep(1); cap("02_soir")
        t(app, "bouton_nuit", 0.5)
        if app.buttons["incident_0"].waitForExistence(timeout: 12) { usleep(600_000); cap("05_nuit") }
    }
}
