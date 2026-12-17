import SwiftUI
import MoteurImmeuble

/// le feu d'un poêle : la lueur chaude qui envahit la pièce et la flamme qui danse derrière la porte vitrée
struct FeuPoele: View {
    let taille: CGSize
    let poele: [Double]   // [x, y] de la porte du poêle (fractions de la pièce)
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let vac = 0.82 + 0.1 * sin(t * 7.3) + 0.06 * sin(t * 13.1 + 1.3) + 0.04 * sin(t * 2.1)
            let c = CGPoint(x: poele[0] * taille.width, y: poele[1] * taille.height)
            ZStack {
                // lueur de la pièce (le feu éclaire tout l'intérieur)
                RadialGradient(colors: [Color(red: 1, green: 0.55, blue: 0.2).opacity(0.55 * vac), Color(red: 1, green: 0.45, blue: 0.15).opacity(0.18 * vac), .clear],
                               center: UnitPoint(x: poele[0], y: poele[1]), startRadius: 2, endRadius: taille.width * 0.95)
                    .blendMode(.screen)
                // flamme derrière la porte
                Ellipse().fill(RadialGradient(colors: [Color(red: 1, green: 0.95, blue: 0.6), Color(red: 1, green: 0.5, blue: 0.1), .clear],
                                              center: .bottom, startRadius: 0, endRadius: taille.width * 0.05))
                    .frame(width: taille.width * 0.05, height: taille.width * 0.06 * vac)
                    .position(x: c.x, y: c.y)
                    .blur(radius: 1.5)
                    .blendMode(.screen)
            }
            .allowsHitTesting(false)
        }
    }
}

/// neige qui tombe devant l'immeuble (tempête : rafales obliques et denses)
struct Neige: View {
    var intensite: Double
    var vent: Double
    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, s in
                let t = tl.date.timeIntervalSinceReferenceDate
                let n = Int(90 + 260 * intensite)
                for i in 0..<n {
                    let a = Double(i) * 12.9898, b = Double(i) * 78.233
                    let r1 = (sin(a) * 43758.5453).truncatingRemainder(dividingBy: 1), r2 = (sin(b) * 12345.678).truncatingRemainder(dividingBy: 1)
                    let vit = 18 + abs(r2) * 30 + 70 * vent
                    let y = (abs(r1) * s.height + t * vit).truncatingRemainder(dividingBy: s.height + 20) - 10
                    let x = (abs(r2) * s.width + t * vit * vent * 1.6 + sin(t * 0.8 + Double(i)) * 8).truncatingRemainder(dividingBy: s.width + 20) - 10
                    let d = 1.2 + abs(r1) * 2.4
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(.white.opacity(0.35 + abs(r2) * 0.5)))
                }
            }
        }
    }
}

/// démontage (~2 s) : les morceaux se détachent un à un, la poussière retombe, le bois file vers la réserve
struct Demontage: View {
    let depart: Date
    let taille: CGSize
    let etape: Int
    var body: some View {
        TimelineView(.animation) { tl in
            let e = tl.date.timeIntervalSince(depart)
            Canvas { ctx, s in
                guard e < 2.6 else { return }
                // planches : partent du sol de la pièce, montent en arc puis sortent par le haut à droite (vers la réserve)
                for i in 0..<9 {
                    let t0 = Double(i) * 0.13, u = (e - t0) / 1.1
                    guard u > 0, u < 1 else { continue }
                    let x0 = s.width * (0.2 + 0.07 * Double(i)), y0 = s.height * 0.78
                    let x = x0 + (s.width * 1.05 - x0) * u * u
                    let y = y0 - s.height * 0.9 * u + s.height * 0.25 * u * u
                    var p = Path(roundedRect: CGRect(x: -s.width * 0.06, y: -s.height * 0.012, width: s.width * 0.12, height: s.height * 0.024), cornerRadius: 1)
                    p = p.applying(CGAffineTransform(rotationAngle: u * 4 + Double(i)).concatenating(CGAffineTransform(translationX: x, y: y)))
                    ctx.fill(p, with: .color(Color(red: 0.55, green: 0.36, blue: 0.2).opacity(1 - u * 0.6)))
                }
                // poussière qui retombe
                for i in 0..<60 {
                    let r1 = abs(sin(Double(i) * 91.7)), r2 = abs(sin(Double(i) * 17.3))
                    let u = min(1, e / 2.4)
                    let x = s.width * (0.1 + 0.8 * r1) + sin(e * 2 + Double(i)) * 6
                    let y = s.height * (0.35 + 0.5 * r2) + u * s.height * 0.15
                    let a = (1 - u) * 0.45 * (0.4 + r2)
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 3 + r1 * 4, height: 3 + r1 * 4)), with: .color(Color(white: 0.85).opacity(a)))
                }
            }
            .allowsHitTesting(false)
        }
    }
}

/// les voisins présents dans la pièce, posés sur le sol ; ils respirent, grelottent quand il fait froid, dorment la nuit
struct Occupants: View {
    @Environment(Jeu.self) private var jeu
    let piece: Int
    let taille: CGSize
    let sol: Double
    var toucher: ((String) -> Void)?
    var choisi: String?
    var froid: Bool
    var nuit: Bool
    var body: some View {
        let gens = jeu.occupants(piece)
        let faim = jeu.s.vivres < jeu.s.soupe || (jeu.bilan?.faim ?? false)
        TimelineView(.animation(minimumInterval: 1 / 30)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            ZStack(alignment: .topLeading) {
                ForEach(Array(gens.enumerated()), id: \.element.id) { k, g in
                    let h = taille.height * 0.5
                    let x = taille.width * [0.3, 0.5, 0.68][min(k, 2)]
                    let po = pose(g, faim: faim)
                    let ph = Double(k) * 1.7
                    // chaque état a sa façon de bouger : respiration calme, grelottement, ventre qui tiraille, épaules qui tombent
                    let respire = 1 + 0.012 * sin(t * 1.6 + ph)
                    let tremble = po == "froid" ? sin(t * 42 + ph) * 1.1 + sin(t * 17 + ph) * 0.5 : 0
                    let plie = po == "faim" ? (sin(t * 1.3 + ph) > 0.6 ? 4.0 * (sin(t * 1.3 + ph) - 0.6) : 0) : 0   // se plie un instant, de temps en temps
                    let affaisse = po == "triste" ? 0.98 + 0.01 * sin(t * 0.7 + ph) : 1
                    Image("v_\(g.id)_\(po)")
                        .resizable().scaledToFit()
                        .frame(height: h)
                        .scaleEffect(x: 1, y: respire * affaisse, anchor: .bottom)
                        .rotationEffect(.degrees(plie), anchor: .bottom)
                        .offset(x: tremble)
                        .shadow(color: choisi == g.id ? Color.orange : .black.opacity(0.35), radius: choisi == g.id ? 6 : 2)
                        .brightness(nuit ? -0.12 : 0)
                        .contentShape(Rectangle())
                        .onTapGesture { toucher?(g.id) }
                        .accessibilityIdentifier("voisin_\(g.id)")
                        .position(x: x, y: taille.height * sol - h / 2)
                }
            }
        }
    }
    private func pose(_ g: Habitant, faim: Bool) -> String {
        if g.coeur <= 1 { return "triste" }
        // le soir : la température réelle de la pièce ; le jour : ce qu'il a vécu la nuit dernière
        let aFroid = jeu.phase == .soir ? froid : (jeu.bilan.map { ($0.variations[g.id] ?? 0) < 0 && !$0.faim } ?? false) || jeu.s.tempete
        if aFroid { return "froid" }
        if faim { return "faim" }
        if g.coeur >= 5 { return "content" }
        return "debout"
    }
}
