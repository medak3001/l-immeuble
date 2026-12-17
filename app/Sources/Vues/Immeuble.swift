import SwiftUI
import MoteurImmeuble

/// Plan de l'immeuble peint : la coque (toit, rue, piliers) et les 12 ouvertures où viennent se poser les pièces.
/// Les rectangles sont mesurés sur l'image de la coque (fractions), fichier immeuble_plan.json.
struct PlanImmeuble: Decodable {
    let largeur: Double, hauteur: Double            // taille de l'image de coque (pixels)
    let pieces: [[Double]]                           // 12 × [x0, y0, x1, y1] en fractions, indice = numéro de pièce
    let poele: [Double]                              // position de la porte du poêle dans une pièce (fractions de la pièce)
    let sol: Double                                  // hauteur du sol dans une pièce (fraction)
    static let courant: PlanImmeuble = {
        guard let u = Bundle.main.url(forResource: "immeuble_plan", withExtension: "json"), let d = try? Data(contentsOf: u),
              let p = try? JSONDecoder().decode(PlanImmeuble.self, from: d) else { fatalError("immeuble_plan.json manquant") }
        return p
    }()
    func rect(_ p: Int, dans t: CGSize) -> CGRect {
        let r = pieces[p]; return CGRect(x: r[0] * t.width, y: r[1] * t.height, width: (r[2] - r[0]) * t.width, height: (r[3] - r[1]) * t.height)
    }
}

enum Moment { case jour, soir, tempete }

/// l'immeuble entier, dessiné à la taille donnée (ratio de la coque)
struct ImmeubleVue: View {
    @Environment(Jeu.self) private var jeu
    var moment: Moment
    var selection: Int? = nil
    var surbrillance: Set<Int> = []
    var toucherPiece: ((Int) -> Void)? = nil
    var toucherVoisin: ((String) -> Void)? = nil
    var voisinChoisi: String? = nil
    private let plan = PlanImmeuble.courant

    var body: some View {
        GeometryReader { g in
            let t = g.size
            ZStack(alignment: .topLeading) {
                Image(moment == .jour ? "coque_jour" : moment == .soir ? "coque_soir" : "coque_tempete")
                    .resizable().frame(width: t.width, height: t.height)
                ForEach(0..<12, id: \.self) { p in
                    let r = plan.rect(p, dans: t)
                    PieceVue(piece: p, moment: moment, choisie: selection == p, allumable: surbrillance.contains(p),
                             toucherVoisin: toucherVoisin, voisinChoisi: voisinChoisi)
                        .frame(width: r.width, height: r.height)
                        .contentShape(Rectangle())
                        .onTapGesture { toucherPiece?(p) }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(accessibilite(p))
                        .accessibilityAddTraits(.isButton)
                        .accessibilityIdentifier("piece_\(p)")
                        .position(x: r.midX, y: r.midY)
                }
                Neige(intensite: moment == .tempete ? 1 : 0.35, vent: moment == .tempete ? 1 : 0.15).allowsHitTesting(false)
            }
        }
        .aspectRatio(plan.largeur / plan.hauteur, contentMode: .fit)
    }

    private func accessibilite(_ p: Int) -> String {
        let noms = jeu.occupants(p).map { T("gens.\($0.id).nom") }.joined(separator: ", ")
        return "\(T("piece.\(PIECES[p])")). \(noms). \(T("temp", jeu.s.temperature(p)))"
    }
}

/// une pièce : l'image de son état (meublée → ouverte au vent), le feu du poêle, ses occupants
struct PieceVue: View {
    @Environment(Jeu.self) private var jeu
    let piece: Int
    var moment: Moment
    var choisie = false
    var allumable = false
    var toucherVoisin: ((String) -> Void)?
    var voisinChoisi: String?
    private let plan = PlanImmeuble.courant

    var body: some View {
        let etat = jeu.s.demonte[piece]
        let feu = jeu.s.feux.contains(piece)
        GeometryReader { g in
            ZStack(alignment: .topLeading) {
                ImageEtat(piece: piece, etat: etat, nuit: moment != .jour)
                if feu && moment != .jour {
                    RadialGradient(colors: [Color(red: 1, green: 0.55, blue: 0.2).opacity(0.55), Color(red: 1, green: 0.45, blue: 0.15).opacity(0.18), .clear],
                                   center: UnitPoint(x: plan.poele[0], y: plan.poele[1]), startRadius: 0, endRadius: g.size.width * 0.95)
                        .blendMode(.screen).allowsHitTesting(false).transition(.opacity)
                }
                if feu { FeuPoele(taille: g.size, poele: plan.poele) }
                if let d = jeu.demontage, d.piece == piece { Demontage(depart: d.depart, taille: g.size, etape: d.etape) }
                Occupants(piece: piece, taille: g.size, sol: plan.sol, toucher: toucherVoisin, choisi: voisinChoisi, froid: jeu.s.degres(piece) < 0, nuit: moment != .jour)
                if jeu.phase == .soir && jeu.s.habitable(piece) { BadgeTemperature(t: jeu.s.temperature(piece), deg: jeu.s.degres(piece), taille: g.size) }
                if jeu.phase == .soir && jeu.s.habitable(piece) {
                    Button { Sons.shared.tap(); jeu.basculerFeu(piece) } label: {
                        ZStack {
                            Circle().fill(feu ? Color(red: 1, green: 0.55, blue: 0.15) : .black.opacity(0.65))
                            Circle().stroke(feu ? .white.opacity(0.9) : Color(red: 1, green: 0.75, blue: 0.4), lineWidth: 1.5)
                            Image(systemName: feu ? "flame.fill" : "flame").font(.system(size: max(11, g.size.width * 0.1), weight: .bold)).foregroundStyle(.white)
                        }
                        .frame(width: max(30, g.size.width * 0.2), height: max(30, g.size.width * 0.2))
                        .shadow(color: feu ? .orange : .clear, radius: 6)
                    }
                    .buttonStyle(.plain)
                    .position(x: g.size.width * 0.84, y: g.size.height * 0.14)
                    .accessibilityIdentifier("poele_\(piece)")
                    .accessibilityLabel(T(feu ? "poele.eteindre" : "poele.allumer"))
                }
                if jeu.phase == .soir || jeu.phase == .nuit { LiensPiece(piece: piece, taille: g.size, choisi: voisinChoisi) }
                if !jeu.s.habitable(piece) { Image(systemName: "wind").font(.system(size: g.size.width * 0.12, weight: .bold)).foregroundStyle(.white.opacity(0.8)).position(x: g.size.width * 0.5, y: g.size.height * 0.15) }
                if choisie { RoundedRectangle(cornerRadius: 3).stroke(Color(red: 1, green: 0.78, blue: 0.4), lineWidth: 3).shadow(color: .orange, radius: 8) }
                if allumable { RoundedRectangle(cornerRadius: 3).stroke(.white.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])) }
            }
            .clipped()
        }
    }
}

/// l'image peinte de la pièce dans son état ; le passage d'un état à l'autre se fait en fondu pendant le démontage
struct ImageEtat: View {
    let piece: Int, etat: Int, nuit: Bool
    var body: some View {
        Image("p_\(PIECES[piece])_\(min(etat, 3))_\(nuit ? "n" : "j")")
            .resizable()
            .transition(.opacity)
            .id("\(piece)-\(etat)-\(nuit)")
            .animation(.easeInOut(duration: 1.2), value: etat)
    }
}

/// la température de la pièce le soir : le chiffre ET une couleur (jamais la couleur seule), plus un pictogramme
struct BadgeTemperature: View {
    let t: Int, deg: Int
    let taille: CGSize
    var body: some View {
        let c: Color = deg >= 4 ? Color(red: 1, green: 0.62, blue: 0.3) : deg >= 0 ? Color(red: 0.95, green: 0.9, blue: 0.75) : deg >= -5 ? Color(red: 0.55, green: 0.78, blue: 1) : Color(red: 0.35, green: 0.55, blue: 1)
        HStack(spacing: 2) {
            Image(systemName: deg >= 4 ? "flame.fill" : deg >= 0 ? "equal.circle.fill" : "snowflake")
            Text("\(t)°").monospacedDigit()
        }
        .font(.system(size: max(10, taille.width * 0.09), weight: .bold))
        .foregroundStyle(c)
        .padding(.horizontal, 5).padding(.vertical, 2)
        .background(Capsule().fill(.black.opacity(0.6)))
        .position(x: taille.width * 0.2, y: taille.height * 0.12)
        .allowsHitTesting(false)
    }
}
