import SwiftUI
import MoteurImmeuble

/// Le garde-manger (17/12, demande de Mohamed : plus de complexité sur les vivres, plus d'animation).
/// Il y a du frais, qui se perd, et des conserves, qui tiennent. Le jour on cuisine une marmite ou on met en bocaux, au doigt.
/// Le soir on choisit la ration.

// MARK: - La vapeur
struct Vapeur: View {
    var force = 1.0
    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSinceReferenceDate
                for i in 0..<max(1, Int(10 * force)) {
                    let f = (t * 0.22 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
                    let x = size.width * (0.5 + 0.2 * sin(Double(i) * 2.4 + f * 3))
                    let y = size.height * (0.62 - 0.56 * f)
                    let r = size.width * (0.05 + 0.1 * f)
                    var c = ctx
                    c.opacity = (1 - f) * 0.2 * min(1, f * 6)
                    c.addFilter(.blur(radius: r * 0.45))
                    c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: .color(.white))
                }
            }
        }.allowsHitTesting(false)
    }
}

// MARK: - La feuille du garde-manger
struct CuisineVue: View {
    @Environment(Jeu.self) private var jeu
    @Environment(\.dismiss) private var fermer
    @State private var geste: String?
    var body: some View {
        let frais = min(jeu.x.c.frais, jeu.s.vivres), conserves = jeu.s.vivres - frais, perte = perteAnnoncee(jeu.s, jeu.x)
        ZStack {
            Color(red: 0.09, green: 0.08, blue: 0.07).ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    Titre(t: T("cuisine.titre")); Spacer()
                    Button { fermer() } label: { Image(systemName: "xmark.circle.fill").font(.title2) }.foregroundStyle(.white.opacity(0.8)).frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("fermer_feuille")
                }
                ScrollView {
                    VStack(spacing: 10) {
                        Image("lieu_gardemanger").resizable().scaledToFill().frame(height: 150).frame(maxWidth: .infinity).clipped()
                            .overlay(LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom))
                            .overlay(alignment: .bottom) {
                                HStack(spacing: 10) {
                                    Etagere(image: "res_bocalplein", nombre: conserves, nom: T("cuisine.conserves"), note: T("cuisine.conserves.note"), couleur: Color(red: 1, green: 0.82, blue: 0.5)).accessibilityIdentifier("stock_conserves")
                                    Etagere(image: "res_carotte", nombre: frais, nom: T("cuisine.frais"), note: perte > 0 ? T("cuisine.frais.perte", perte) : T("cuisine.frais.note"), couleur: perte > 0 ? Color(red: 1, green: 0.55, blue: 0.4) : Color(red: 0.6, green: 0.9, blue: 0.55)).accessibilityIdentifier("stock_frais")
                                }.padding(8)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        Text(T("cuisine.regle")).font(.system(size: 13)).foregroundStyle(.white.opacity(0.8)).frame(maxWidth: .infinity, alignment: .leading)
                        carte("marmite", image: "res_bol", titre: T("cuisine.marmite"), effet: jeu.x.c.marmite ? T("cuisine.marmite.faite") : T("cuisine.marmite.effet"), ok: peutCuisiner(jeu.s, jeu.x), fait: jeu.x.c.marmite)
                        carte("bocaux", image: "res_bocal", titre: T("cuisine.bocaux"), effet: frais > 0 ? T("cuisine.bocaux.effet", min(BOCAUX, frais)) : T("cuisine.bocaux.rien"), ok: peutConserver(jeu.s, jeu.x), fait: false)
                    }
                }
            }.padding(16)
            // fond plein sous le geste : la feuille ne doit pas transparaître derrière
            if geste != nil { Color.black.ignoresSafeArea().zIndex(4) }
            if geste == "marmite" { GesteMarmite { ok in termine(ok) { jeu.cuisinerMarmite() } }.transition(.opacity).zIndex(5) }
            if geste == "bocaux" { GesteBocaux { ok in termine(ok) { jeu.mettreEnBocaux() > 0 } }.transition(.opacity).zIndex(5) }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(geste != nil)
    }
    /// le geste est fini : l'action n'est payée que s'il a été mené au bout
    private func termine(_ ok: Bool, _ action: () -> Bool) {
        if ok, action() { geste = nil; fermer() } else { withAnimation { geste = nil } }
    }
    private func carte(_ id: String, image: String, titre: String, effet: String, ok: Bool, fait: Bool) -> some View {
        Button { Sons.shared.tap(); withAnimation { geste = id } } label: {
            HStack(spacing: 12) {
                Image(image).resizable().scaledToFit().frame(width: 60, height: 60)
                VStack(alignment: .leading, spacing: 3) {
                    Text(titre).font(.system(size: 16, weight: .bold))
                    Text(effet).font(.system(size: 13)).opacity(0.85).multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                if fait { Label(T("atelier.fait"), systemImage: "checkmark.seal.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(.green) }
                else { VStack(alignment: .trailing, spacing: 2) { Label("1", systemImage: "circle.fill"); HStack(spacing: 3) { Text("1"); Image("res_bois").resizable().scaledToFit().frame(width: 16, height: 16) } }.font(.system(size: 13, weight: .bold)) }
            }
            .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.06)))
        }
        .buttonStyle(.plain).foregroundStyle(.white).disabled(!ok).opacity(ok || fait ? 1 : 0.5)
        .accessibilityIdentifier("cuisine_\(id)")
    }
}

struct Etagere: View {
    let image: String, nombre: Int, nom: String, note: String, couleur: Color
    var body: some View {
        HStack(spacing: 6) {
            Image(image).resizable().scaledToFit().frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(nombre)").font(.system(size: 22, weight: .heavy, design: .rounded)).monospacedDigit().contentTransition(.numericText())
                    Text(nom).font(.system(size: 13, weight: .semibold))
                }
                Text(note).font(.system(size: 11, weight: .semibold)).foregroundStyle(couleur).lineLimit(1).minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 5).frame(maxWidth: .infinity)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .ignore).accessibilityLabel("\(nom) \(nombre)")
    }
}

// MARK: - La marmite : trois légumes à jeter dedans, puis trois tours de cuillère
struct GesteMarmite: View {
    let fin: (Bool) -> Void
    @State private var dedans: Set<Int> = []
    @State private var glisse: [Int: CGSize] = [:]
    @State private var tourne = 0.0
    @State private var angle = 0.0
    @State private var dernier: Double?
    @State private var fait = 0
    @State private var termine = false
    @State private var rafales: [Rafale] = []
    static let tours = 3
    private let legumes = ["res_patate", "res_carotte", "res_oignon"]
    var body: some View {
        CadreGeste(titre: T("geste.marmite.titre"), aide: T(dedans.count < 3 ? "geste.marmite.aide1" : "geste.marmite.aide2"), fait: fait, total: 3 + Self.tours, annuler: termine ? nil : { fin(false) }) {
            GeometryReader { g in
                // la marmite peinte est centrée un peu au-dessus du milieu de l'image
                let s = g.size, o = CGPoint(x: s.width * 0.47, y: s.height * 0.4), R = s.width * 0.25
                let departs: [CGPoint] = [CGPoint(x: 0.1, y: 0.84), CGPoint(x: 0.9, y: 0.84), CGPoint(x: 0.9, y: 0.16)]
                ZStack {
                    Image("lieu_fourneau").resizable().scaledToFill().frame(width: s.width, height: s.height).clipped()
                    // la soupe tourne avec la cuillère
                    Circle().fill(AngularGradient(colors: [.white.opacity(0.0), .white.opacity(0.16), .white.opacity(0.0), .white.opacity(0.1), .white.opacity(0.0)], center: .center))
                        .frame(width: R * 1.7, height: R * 1.7).rotationEffect(.radians(tourne)).blendMode(.plusLighter).position(o).allowsHitTesting(false)
                    Vapeur(force: 0.5 + Double(fait) * 0.25).frame(width: R * 2.4, height: R * 2.6).position(x: o.x, y: o.y - R * 0.5)
                    Color.clear.frame(width: 30, height: 30).accessibilityElement().accessibilityIdentifier("marmite_centre").position(o).allowsHitTesting(false)
                    if dedans.count == 3 {
                        // repères pour les essais automatiques : quatre points autour de la marmite
                        ForEach(0..<4, id: \.self) { k in
                            Color.clear.frame(width: 20, height: 20).accessibilityElement().accessibilityIdentifier("touille_\(k)")
                                .position(x: o.x + cos(Double(k) * .pi / 2) * R * 0.75, y: o.y + sin(Double(k) * .pi / 2) * R * 0.75).allowsHitTesting(false)
                        }
                        Image("res_louche").resizable().scaledToFit().frame(width: R * 1.5, height: R * 1.5)
                            .rotationEffect(.radians(angle + .pi * 0.75)).offset(x: cos(angle) * R * 0.45, y: sin(angle) * R * 0.45)
                            .shadow(color: .black.opacity(0.6), radius: 5, y: 4).position(o).allowsHitTesting(false)
                        // l'avancement du tour en cours
                        Circle().trim(from: 0, to: (tourne / (2 * .pi)).truncatingRemainder(dividingBy: 1)).stroke(Color(red: 1, green: 0.8, blue: 0.4).opacity(0.85), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .frame(width: R * 2.15, height: R * 2.15).rotationEffect(.degrees(-90)).position(o).allowsHitTesting(false)
                        Color.white.opacity(0.001).contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance: 1).onChanged { v in remuer(atan2(v.location.y - o.y, v.location.x - o.x), o) }.onEnded { _ in dernier = nil })
                    }
                    ForEach(0..<3, id: \.self) { k in
                        if !dedans.contains(k) {
                            let dep = CGPoint(x: departs[k].x * s.width, y: departs[k].y * s.height), d = glisse[k] ?? .zero
                            Image(legumes[k]).resizable().scaledToFit().frame(width: R * 0.75, height: R * 0.75)
                                .shadow(color: .black.opacity(0.7), radius: 6, y: 5)
                                .scaleEffect(d == .zero ? 1 : 1.15)
                                .position(x: dep.x + d.width, y: dep.y + d.height).zIndex(3)
                                .gesture(DragGesture(minimumDistance: 2).onChanged { v in glisse[k] = v.translation }
                                    .onEnded { v in
                                        let x = dep.x + v.translation.width, y = dep.y + v.translation.height
                                        if hypot(x - o.x, y - o.y) < R * 1.05 {
                                            withAnimation(.easeIn(duration: 0.2)) { _ = dedans.insert(k) }
                                            fait += 1; Sons.shared.effet("sfx_bois_reserve", volume: 0.6); Gestes.vibre(); rafales.append(Rafale(point: CGPoint(x: x, y: y), genre: .neige))
                                        } else { withAnimation(.spring()) { glisse[k] = .zero } }
                                    })
                                .transition(.scale(scale: 0.2).combined(with: .opacity))
                                .accessibilityIdentifier("legume_\(k)")
                        }
                    }
                    if termine { Circle().stroke(Color(red: 1, green: 0.82, blue: 0.4), lineWidth: 4).frame(width: R * 2.2, height: R * 2.2).shadow(color: .orange, radius: 14).position(o).transition(.opacity) }
                    Eclats(rafales: rafales).zIndex(4)
                }
            }
        }
        .onAppear { if Gestes.auto { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { fin(true) } } }
    }
    private func remuer(_ a: Double, _ o: CGPoint) {
        guard !termine else { return }
        if let d = dernier {
            var da = a - d
            if da > .pi { da -= 2 * .pi }; if da < -.pi { da += 2 * .pi }
            if abs(da) < 1.2 {
                let avant = Int(tourne / (2 * .pi))
                tourne += abs(da); angle = a
                let apres = Int(tourne / (2 * .pi))
                if apres > avant && apres <= Self.tours {
                    fait += 1; Gestes.vibre(apres == Self.tours); Sons.shared.effet("sfx_coeur", volume: 0.35)
                    if apres >= Self.tours { termine = true; Sons.shared.effet("sfx_etoile", volume: 0.6, delai: 0.2); DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { fin(true) } }
                }
            }
        }
        dernier = a
    }
}

// MARK: - Les bocaux : remplir trois bocaux, puis serrer chaque couvercle
struct GesteBocaux: View {
    let fin: (Bool) -> Void
    @State private var pleins: Set<Int> = []
    @State private var poses: Set<Int> = []
    @State private var glisse: [Int: CGSize] = [:]
    @State private var serres: [Int: Int] = [:]
    @State private var fait = 0
    @State private var termine = false
    @State private var rafales: [Rafale] = []
    @State private var frappes: [Frappe] = []
    private let aliments = ["res_carotte", "res_patate", "res_oignon"]
    var body: some View {
        CadreGeste(titre: T("geste.bocaux.titre"), aide: T(pleins.count < 3 ? "geste.bocaux.aide1" : "geste.bocaux.aide2"), fait: fait, total: 6, annuler: termine ? nil : { fin(false) }) {
            GeometryReader { g in
                let s = g.size, L = min(s.width * 0.26, s.height * 0.42)
                let bocal: (Int) -> CGPoint = { k in CGPoint(x: s.width * (0.2 + 0.3 * Double(k)), y: s.height * 0.68) }
                ZStack {
                    Image("lieu_table").resizable().scaledToFill().frame(width: s.width, height: s.height).clipped().overlay(Color.black.opacity(0.15))
                    ForEach(0..<3, id: \.self) { k in
                        let plein = pleins.contains(k), c = serres[k] ?? 0, ici = bocal(k)
                        Button {
                            guard plein, c < 2, !termine else { return }
                            withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) { serres[k] = c + 1 }
                            Sons.shared.effet("sfx_vis", volume: 0.7); Gestes.vibre(c == 1); rafales.append(Rafale(point: CGPoint(x: ici.x, y: ici.y - L * 0.45), genre: .poussiere))
                            if c + 1 >= 2 {
                                fait += 1
                                if fait >= 6 { termine = true; Sons.shared.effet("sfx_etoile", volume: 0.6, delai: 0.2); DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { fin(true) } }
                            }
                        } label: {
                            Image(plein ? "res_bocalplein" : "res_bocal").resizable().scaledToFit().frame(width: L, height: L)
                                .rotationEffect(.degrees(Double(c) * (k % 2 == 0 ? 4 : -4) - (c == 2 ? (k % 2 == 0 ? 8 : -8) : 0)))
                                .scaleEffect(plein ? 1 + 0.03 * Double(c) : 0.96)
                                .shadow(color: c >= 2 ? Color.orange.opacity(0.7) : .black.opacity(0.6), radius: c >= 2 ? 10 : 6, y: 5)
                                .overlay(alignment: .top) { if plein && c < 2 { Image(systemName: "arrow.clockwise.circle.fill").font(.system(size: 22)).foregroundStyle(Color(red: 1, green: 0.8, blue: 0.4)).offset(y: -6).transition(.scale) } }
                                .overlay(alignment: .top) { if c >= 2 { Image(systemName: "checkmark.seal.fill").font(.system(size: 22)).foregroundStyle(.green).offset(y: -6).transition(.scale) } }
                        }
                        .buttonStyle(.plain).position(ici).accessibilityIdentifier("bocal_\(k)")
                    }
                    ForEach(0..<3, id: \.self) { k in
                        if !poses.contains(k) {
                            let dep = CGPoint(x: s.width * (0.2 + 0.3 * Double(k)), y: s.height * 0.2), d = glisse[k] ?? .zero
                            Image(aliments[k]).resizable().scaledToFit().frame(width: L * 0.7, height: L * 0.7)
                                .shadow(color: .black.opacity(0.7), radius: 6, y: 5).scaleEffect(d == .zero ? 1 : 1.15)
                                .position(x: dep.x + d.width, y: dep.y + d.height).zIndex(3)
                                .gesture(DragGesture(minimumDistance: 2).onChanged { v in glisse[k] = v.translation }
                                    .onEnded { v in
                                        let x = dep.x + v.translation.width, y = dep.y + v.translation.height
                                        if let b = (0..<3).first(where: { !pleins.contains($0) && abs(x - bocal($0).x) < L * 0.55 && abs(y - bocal($0).y) < L * 0.7 }) {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { _ = pleins.insert(b); _ = poses.insert(k) }
                                            fait += 1; Sons.shared.effet("sfx_bois_reserve", volume: 0.6); Gestes.vibre(); rafales.append(Rafale(point: bocal(b), genre: .poussiere))
                                        } else { withAnimation(.spring()) { glisse[k] = .zero } }
                                    })
                                .transition(.scale(scale: 0.2).combined(with: .opacity))
                                .accessibilityIdentifier("aliment_\(k)")
                        }
                    }
                    Eclats(rafales: rafales).zIndex(4)
                }
            }
        }
        .onAppear { if Gestes.auto { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { fin(true) } } }
    }
}

// MARK: - Le soir : choisir la ration
struct RationVue: View {
    @Environment(Jeu.self) private var jeu
    var body: some View {
        let servie = rationServie(jeu.s, jeu.x), niveau = niveauRepas(jeu.s, jeu.x), perte = perteAnnoncee(jeu.s, jeu.x)
        let faim = jeu.s.vivres < coutRation(jeu.s, 0)
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { r in
                    let possible = jeu.s.vivres >= coutRation(jeu.s, r), choisi = !faim && servie == r
                    Button { Sons.shared.tap(); withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { jeu.ration(r) } } label: {
                        VStack(spacing: 1) {
                            ZStack {
                                Image("res_bol").resizable().scaledToFit().frame(width: 26 + CGFloat(r) * 8, height: 26 + CGFloat(r) * 8)
                                if choisi { Vapeur(force: 0.4 + Double(r) * 0.3).frame(width: 44, height: 44).offset(y: -14) }
                            }.frame(height: 44)
                            Text(T("ration.\(r)")).font(.system(size: 12, weight: .bold))
                            HStack(spacing: 2) { Text("\(coutRation(jeu.s, r))").font(.system(size: 13, weight: .heavy, design: .rounded)).monospacedDigit(); Image("res_vivres").resizable().scaledToFit().frame(width: 14, height: 14) }
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 12).fill(choisi ? Color(red: 0.5, green: 0.28, blue: 0.1) : Color(red: 0.25, green: 0.17, blue: 0.11).opacity(0.9)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 1, green: 0.78, blue: 0.4).opacity(choisi ? 1 : 0.3), lineWidth: choisi ? 2 : 1))
                        .scaleEffect(choisi ? 1.03 : 1)
                    }
                    .buttonStyle(.plain).foregroundStyle(.white).disabled(!possible).opacity(possible ? 1 : 0.4)
                    .accessibilityIdentifier("ration_\(r)").accessibilityLabel("\(T("ration.\(r)")), \(coutRation(jeu.s, r))").accessibilityAddTraits(choisi ? .isSelected : [])
                }
            }
            HStack(spacing: 8) {
                Text(faim ? T("ration.faim") : niveau == 0 ? T(jeu.x.c.creux >= 1 ? "ration.effet.creux" : "ration.effet.0") : T("ration.effet.\(min(niveau, 3))")).accessibilityIdentifier("ration_effet")
                    .foregroundStyle(faim || (niveau == 0 && jeu.x.c.creux >= 1) ? Color(red: 1, green: 0.6, blue: 0.5) : niveau >= 2 ? Color(red: 0.6, green: 0.9, blue: 0.55) : .white.opacity(0.9))
                if jeu.x.c.marmite { Label(T("ration.marmite"), systemImage: "flame.fill").foregroundStyle(Color(red: 1, green: 0.8, blue: 0.45)) }
                if perte > 0 { Label(T("ration.perte", perte), systemImage: "leaf.fill").foregroundStyle(Color(red: 1, green: 0.6, blue: 0.5)) }
            }
            .font(.system(size: 12, weight: .semibold)).lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.8)
        }
    }
}

/// un chiffre qui s'envole quand une réserve change (+3, −6)
struct Delta: Identifiable { let id = UUID(); let n: Int }
struct DeltaVolant: View {
    let n: Int
    @State private var parti = false
    var body: some View {
        Text(n > 0 ? "+\(n)" : "−\(-n)").font(.system(size: 16, weight: .heavy, design: .rounded))
            .foregroundStyle(n > 0 ? Color(red: 0.6, green: 0.95, blue: 0.55) : Color(red: 1, green: 0.55, blue: 0.45))
            .shadow(color: .black, radius: 2)
            .offset(y: parti ? 34 : 14).opacity(parti ? 0 : 1).scaleEffect(parti ? 0.9 : 1.2)
            .onAppear { withAnimation(.easeOut(duration: 1.3)) { parti = true } }
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}
