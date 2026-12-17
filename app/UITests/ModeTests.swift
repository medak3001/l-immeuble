import XCTest

/// 17/12 : la carte « Quel hiver ? » tient dans l'écran (retour de Mohamed : elle débordait à gauche)
final class ModeTests: XCTestCase {
    func testCarteModesDansEcran() {
        let app = XCUIApplication()
        app.launchArguments = ["-reset", "-toutDebloque"]
        app.launch()
        XCTAssertTrue(app.buttons["bouton_nouveau"].waitForExistence(timeout: 8))
        app.buttons["bouton_nouveau"].tap()
        let doux = app.buttons["mode_doux"]
        XCTAssertTrue(doux.waitForExistence(timeout: 4))
        let ecran = app.windows.firstMatch.frame
        for m in ["doux", "normal", "rude"] {
            let f = app.buttons["mode_\(m)"].frame
            XCTAssertGreaterThanOrEqual(f.minX, ecran.minX, "mode \(m) déborde à gauche")
            XCTAssertLessThanOrEqual(f.maxX, ecran.maxX, "mode \(m) déborde à droite")
        }
        try? FileManager.default.createDirectory(atPath: "/tmp/immeuble_apercu", withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/immeuble_apercu/00_modes.png"))
        // puis la carte guide de la première journée
        doux.tap()
        for b in ["bouton_commencer", "bouton_matin"] { if app.buttons[b].waitForExistence(timeout: 5) { app.buttons[b].tap(); sleep(1) } }
        XCTAssertTrue(app.buttons["guide_compris"].waitForExistence(timeout: 5), "pas de guide pour la première journée")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/immeuble_apercu/00_guide_journee.png"))
        app.buttons["guide_compris"].tap(); sleep(1)
        if app.buttons["bouton_soir"].waitForExistence(timeout: 4) { app.buttons["bouton_soir"].tap(); sleep(1) }
        XCTAssertTrue(app.buttons["guide_compris"].waitForExistence(timeout: 5), "pas de guide pour le premier soir")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/immeuble_apercu/00_guide_soir.png"))
    }
}
