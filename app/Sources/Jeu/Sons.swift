import AVFoundation

/// Sons (partie 10) : ambiance feu / vent qui suit l'immeuble (plus il est vide, plus il résonne), effets ponctuels.
/// Pas de musique continue ni de voix. Un fichier absent ne fait jamais planter le jeu.
@MainActor final class Sons {
    static let shared = Sons()
    private var boucles: [String: AVAudioPlayer] = [:]
    private var effets: [AVAudioPlayer] = []
    var actifs: Bool { !UserDefaults.standard.bool(forKey: "sonsCoupes") }

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    private func lecteur(_ nom: String) -> AVAudioPlayer? {
        guard let u = Bundle.main.url(forResource: nom, withExtension: "mp3") else { return nil }
        return try? AVAudioPlayer(contentsOf: u)
    }

    func effet(_ nom: String, volume: Float = 0.8, delai: TimeInterval = 0) {
        guard actifs, let p = lecteur(nom) else { return }
        p.volume = volume
        effets.append(p); if effets.count > 16 { effets.removeFirst() }
        if delai > 0 { p.play(atTime: p.deviceCurrentTime + delai) } else { p.play() }
    }

    /// boucle d'ambiance ; volume 0 l'arrête en douceur
    func boucle(_ nom: String, volume: Float) {
        if !actifs || volume <= 0 { boucles[nom]?.setVolume(0, fadeDuration: 1.2); return }
        let p = boucles[nom] ?? lecteur(nom)
        guard let p else { return }
        boucles[nom] = p
        p.numberOfLoops = -1
        if !p.isPlaying { p.volume = 0; p.play() }
        p.setVolume(volume, fadeDuration: 1.5)
    }

    func toutCouper() { for p in boucles.values { p.setVolume(0, fadeDuration: 0.5) } }

    // MARK: - raccourcis du jeu
    func demontage(_ etape: Int) { effet(["sfx_demonte_meubles", "sfx_demonte_parquet", "sfx_demonte_volets"][min(etape, 2)], volume: 0.9) ; effet("sfx_bois_reserve", volume: 0.6, delai: 1.6) }
    func feu(_ allume: Bool) { effet(allume ? "sfx_allumette" : "sfx_eteindre", volume: 0.7) }
    /// le violoncelle de Lila, certains soirs, seulement si elle est encore là
    func violoncelle(_ jour: Int) { effet(jour % 2 == 0 ? "vlc_lila_1" : "vlc_lila_2", volume: 0.5, delai: 1.5) }
    func tap() { effet("sfx_tap", volume: 0.35) }

    /// ambiance selon l'état de l'immeuble : vide (0…1), poêles allumés, tempête, soir
    func ambiance(vide: Double, feux: Int, tempete: Bool, soir: Bool) {
        boucle("amb_vent", volume: Float(0.15 + 0.45 * vide))
        boucle("amb_tempete", volume: tempete ? 0.55 : 0)
        boucle("amb_feu", volume: soir ? Float(min(0.6, 0.12 * Double(feux))) : 0)
        boucle("amb_soupe", volume: soir ? 0.18 : 0)
        boucle("amb_craquements", volume: Float(0.08 + 0.25 * vide))
    }
}
