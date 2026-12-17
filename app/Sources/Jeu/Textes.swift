import Foundation
import SwiftUI

/// Textes du jeu, en dehors du code (textes_fr.json / textes_en.json). La langue du jeu est indépendante de celle du téléphone.
enum Langue: String, CaseIterable, Identifiable {
    case fr, en
    var id: String { rawValue }
    var nom: String { self == .fr ? "Français" : "English" }
    static var courante: Langue {
        if let s = UserDefaults.standard.string(forKey: "langueJeu"), let l = Langue(rawValue: s) { return l }
        return (Locale.preferredLanguages.first ?? "fr").hasPrefix("fr") ? .fr : .en
    }
}

enum Textes {
    private static var cache: [Langue: [String: String]] = [:]
    static func table(_ l: Langue) -> [String: String] {
        if let t = cache[l] { return t }
        guard let u = Bundle.main.url(forResource: "textes_\(l.rawValue)", withExtension: "json"),
              let d = try? Data(contentsOf: u), let t = try? JSONDecoder().decode([String: String].self, from: d) else { return [:] }
        cache[l] = t; return t
    }
}

/// texte traduit ; les arguments remplacent %d / %@ dans l'ordre
func T(_ cle: String, _ args: CVarArg...) -> String {
    let brut = Textes.table(Langue.courante)[cle] ?? Textes.table(.fr)[cle] ?? cle
    return args.isEmpty ? brut : String(format: brut, arguments: args)
}
