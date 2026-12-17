import SwiftUI
import MoteurImmeuble

/// Les gestes (17/12, demande de Mohamed) : on ne se contente plus d'appuyer sur un bouton, on fait le travail au doigt.
/// Démonter : dévisser les meubles, arracher les lattes du parquet, décrocher les volets.
/// La nuit : clouer des planches sur la vitre, déblayer le toit, recharger le poêle.
enum Gestes {
    /// tests automatiques et réglage d'accessibilité : le geste se fait tout seul
    static var auto: Bool { ProcessInfo.processInfo.arguments.contains("-gesteAuto") || UserDefaults.standard.bool(forKey: "gestesAuto") }
    static func vibre(_ fort: Bool = false) { if !UserDefaults.standard.bool(forKey: "vibrationsCoupees") { UIImpactFeedbackGenerator(style: fort ? .heavy : .light).impactOccurred() } }
}

/// le cadre commun : titre, consigne, avancement, sablier éventuel, bouton pour renoncer
struct CadreGeste<Contenu: View>: View {
    let titre: String, aide: String
    let fait: Int, total: Int
    var reste: Double? = nil                // sablier 1 → 0 (nuit), nil le jour
    var annuler: (() -> Void)? = nil
    @ViewBuilder var contenu: Contenu
    var body: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(titre).font(.custom("Cinzel-Bold", size: 21, relativeTo: .title3)).foregroundStyle(Color(red: 1, green: 0.82, blue: 0.55)).accessibilityIdentifier("geste")
                        Text(aide).font(.system(size: 14)).foregroundStyle(.white.opacity(0.9)).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Text("\(fait)/\(total)").font(.system(size: 20, weight: .heavy, design: .rounded)).monospacedDigit().foregroundStyle(.white).accessibilityIdentifier("geste_avance")
                }
                if let r = reste {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white.opacity(0.15))
                            Capsule().fill(r > 0.35 ? Color(red: 1, green: 0.75, blue: 0.35) : Color(red: 1, green: 0.4, blue: 0.3)).frame(width: max(0, g.size.width * r))
                        }
                    }.frame(height: 6)
                }
                contenu
                    .frame(maxWidth: 560).aspectRatio(1.25, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(red: 0.85, green: 0.62, blue: 0.38).opacity(0.5)))
                Spacer(minLength: 0)
                if let a = annuler { Button(T("annuler"), action: a).foregroundStyle(.white.opacity(0.8)).frame(minHeight: 44).accessibilityIdentifier("geste_annuler") }
            }
            .padding(16)
        }
    }
}

// MARK: - Matière : éclats, poussière, outils qui frappent
/// une gerbe de particules partie d'un point (éclats de bois, neige, glace, étincelles, poussière)
struct Rafale: Identifiable {
    enum Genre { case bois, neige, glace, feu, poussiere }
    let id = UUID(); let point: CGPoint; let genre: Genre; let debut = Date()
}
struct Eclats: View {
    let rafales: [Rafale]
    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, _ in
                for (n, r) in rafales.enumerated() {
                    let e = tl.date.timeIntervalSince(r.debut); guard e < 1.1 else { continue }
                    let nb = r.genre == .poussiere ? 10 : 18
                    for i in 0..<nb {
                        let a = Double(i) * 2.399 + Double(n), h1 = abs(sin(Double(i) * 12.9898 + Double(n) * 3.1)), h2 = abs(sin(Double(i) * 78.233 + Double(n)))
                        let v = (r.genre == .neige || r.genre == .poussiere ? 60.0 : 150.0) * (0.4 + h1)
                        let g: Double = r.genre == .feu ? -160 : r.genre == .poussiere ? -30 : 520
                        let x = r.point.x + cos(a) * v * e, y = r.point.y + sin(a) * v * e * 0.8 - (r.genre == .feu ? 0 : 60 * e) + 0.5 * g * e * e
                        let al = max(0, 1 - e / 1.05)
                        switch r.genre {
                        case .bois:
                            var p = Path(CGRect(x: -6 - 5 * h2, y: -1.5, width: 12 + 10 * h2, height: 3))
                            p = p.applying(CGAffineTransform(rotationAngle: a + e * 9 * (h1 - 0.5)).concatenating(CGAffineTransform(translationX: x, y: y)))
                            ctx.fill(p, with: .color(Color(red: 0.62 - 0.2 * h1, green: 0.4 - 0.12 * h1, blue: 0.2).opacity(al)))
                        case .glace:
                            var p = Path(); p.move(to: CGPoint(x: 0, y: -5 - 4 * h2)); p.addLine(to: CGPoint(x: 4, y: 3)); p.addLine(to: CGPoint(x: -4, y: 3)); p.closeSubpath()
                            p = p.applying(CGAffineTransform(rotationAngle: a + e * 6).concatenating(CGAffineTransform(translationX: x, y: y)))
                            ctx.fill(p, with: .color(Color(red: 0.75, green: 0.9, blue: 1).opacity(al)))
                        case .neige:
                            let d = 5 + 9 * h2
                            ctx.fill(Path(ellipseIn: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d)), with: .color(.white.opacity(al * 0.9)))
                        case .feu:
                            let d = 2 + 3 * h2
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(Color(red: 1, green: 0.6 + 0.3 * h1, blue: 0.2).opacity(al)))
                        case .poussiere:
                            let d = 8 + 14 * h2 * (0.5 + e)
                            ctx.fill(Path(ellipseIn: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d)), with: .color(Color(white: 0.85).opacity(al * 0.35)))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}
/// un coup d'outil (marteau, tournevis) à un endroit : l'outil arrive, frappe ou tourne, repart
struct Frappe: Identifiable { let id = UUID(); let point: CGPoint; let outil: String; let debut = Date() }
struct Frappes: View {
    let frappes: [Frappe]
    let largeur: CGFloat
    var body: some View {
        TimelineView(.animation) { tl in
            ZStack {
                ForEach(frappes.suffix(4)) { f in
                    let e = tl.date.timeIntervalSince(f.debut)
                    if e < 0.45 {
                        let u = min(1, e / 0.12)                       // descente du coup
                        if f.outil == "res_marteau" {
                            Image(f.outil).resizable().scaledToFit().frame(width: largeur * 0.3)
                                .rotationEffect(.degrees(-55 + 55 * u - (e > 0.12 ? 18 * min(1, (e - 0.12) / 0.2) : 0)), anchor: .bottomLeading)
                                .position(x: f.point.x - largeur * 0.13, y: f.point.y + largeur * 0.13)
                                .opacity(e > 0.3 ? 1 - (e - 0.3) / 0.15 : 1)
                        } else {
                            Image(f.outil).resizable().scaledToFit().frame(height: largeur * 0.34)
                                .rotationEffect(.degrees(sin(e * 22) * 14))
                                .position(x: f.point.x, y: f.point.y - largeur * 0.17)
                                .opacity(e > 0.3 ? 1 - (e - 0.3) / 0.15 : 1)
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// une planche peinte, étirée à la taille voulue
struct Planche: View {
    var sombre = false
    var body: some View { Image("res_planche").resizable().brightness(sombre ? -0.12 : 0).shadow(color: .black.opacity(0.55), radius: 3, y: 3) }
}
/// tête de vis ou de clou peinte
struct Tete: View {
    var fente = false
    var body: some View {
        Image("res_clou").resizable().scaledToFit()
            .overlay { if fente { Capsule().fill(.black.opacity(0.75)).frame(height: 4).padding(.horizontal, 5) } }
            .shadow(color: .black.opacity(0.6), radius: 2, y: 1)
    }
}

// MARK: - Démontage (le jour)
/// le démontage au doigt, différent à chaque étape de la pièce ; `fin(true)` quand tout est arraché
struct GesteDemontage: View {
    @Environment(Jeu.self) private var jeu
    let piece: Int
    let fin: (Bool) -> Void
    @State private var fait = 0
    @State private var parti: Set<Int> = []
    @State private var tours: [Int: Int] = [:]
    @State private var glisse: [Int: CGSize] = [:]
    @State private var termine = false
    @State private var rafales: [Rafale] = []
    @State private var frappes: [Frappe] = []
    @State private var levier: CGPoint?
    @State private var secousse = 0.0
    var body: some View {
        let etape = min(jeu.s.demonte[piece], 2)
        let total = [5, 6, 2][etape]
        CadreGeste(titre: T("geste.dem\(etape).titre"), aide: T("geste.dem\(etape).aide"), fait: fait, total: total, annuler: termine ? nil : { fin(false) }) {
            GeometryReader { g in
                ZStack {
                    Image("p_\(PIECES[piece])_\(etape)_j").resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                        .overlay(Color.black.opacity(0.25))
                    switch etape {
                    case 0: vis(g.size, total)
                    case 1: lattes(g.size, total)
                    default: volets(g.size)
                    }
                    if let l = levier { Image("res_piedbiche").resizable().scaledToFit().frame(width: g.size.width * 0.3).position(x: l.x + g.size.width * 0.1, y: l.y + g.size.width * 0.06).allowsHitTesting(false) }
                    Eclats(rafales: rafales)
                    Frappes(frappes: frappes, largeur: g.size.width)
                }
                .coordinateSpace(name: "geste")
                .modifier(Tremblement(animatableData: secousse))
            }
        }
        .onAppear { if Gestes.auto { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { fin(true) } } }
    }

    func ote(_ k: Int, _ total: Int, son: String, ici: CGPoint) {
        guard !parti.contains(k) else { return }
        withAnimation(.easeIn(duration: 0.5)) { _ = parti.insert(k) }
        fait += 1; Sons.shared.effet(son, volume: 0.8); Gestes.vibre(true)
        rafales.append(Rafale(point: ici, genre: .bois)); rafales.append(Rafale(point: ici, genre: .poussiere))
        withAnimation(.linear(duration: 0.25)) { secousse += 0.5 }
        if fait >= total && !termine { termine = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) { fin(true) } }
    }

    /// étape 0, les meubles : un panneau de planches tenu par des vis ; chaque vis se dévisse en trois tours de tournevis
    func vis(_ s: CGSize, _ total: Int) -> some View {
        let pos: [CGPoint] = [CGPoint(x: 0.22, y: 0.3), CGPoint(x: 0.78, y: 0.3), CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.22, y: 0.72), CGPoint(x: 0.78, y: 0.72)]
        let tombe = fait >= total
        return ZStack {
            VStack(spacing: 2) { ForEach(0..<4, id: \.self) { i in Planche(sombre: i % 2 == 1) } }
                .frame(width: s.width * 0.74, height: s.height * 0.62)
                .rotationEffect(.degrees(tombe ? 14 : 0), anchor: .bottomLeading).offset(y: tombe ? s.height : 0).animation(.easeIn(duration: 0.6), value: tombe)
            ForEach(0..<total, id: \.self) { k in
                let t = tours[k] ?? 0, c = CGPoint(x: pos[k].x * s.width, y: pos[k].y * s.height)
                Button {
                    guard t < 3 else { return }
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { tours[k] = t + 1 }
                    frappes.append(Frappe(point: c, outil: "res_tournevis"))
                    Sons.shared.effet("sfx_vis", volume: 0.7); Gestes.vibre()
                    if t + 1 >= 3 { ote(k, total, son: "sfx_bois_reserve", ici: c) }
                } label: {
                    Tete(fente: true).frame(width: 34, height: 34).rotationEffect(.degrees(Double(t) * 120)).scaleEffect(1 + 0.2 * Double(t))
                        .shadow(color: .black.opacity(0.6), radius: CGFloat(2 + t * 2), y: CGFloat(1 + t))
                        .frame(width: 58, height: 58).contentShape(Rectangle())
                }
                .buttonStyle(.plain).opacity(parti.contains(k) ? 0 : 1).offset(y: parti.contains(k) ? 80 : 0)
                .position(c)
                .accessibilityIdentifier("vis_\(k)")
            }
        }
    }

    /// étape 1, le parquet : chaque latte s'arrache au pied-de-biche en la tirant vers le haut
    func lattes(_ s: CGSize, _ total: Int) -> some View {
        let h = s.height * 0.115
        return ZStack {
            ForEach(0..<total, id: \.self) { k in
                let d = glisse[k] ?? .zero, p = parti.contains(k)
                let c = CGPoint(x: s.width / 2, y: s.height * (0.2 + 0.125 * Double(k)))
                Planche(sombre: k % 2 == 1).frame(width: s.width * 0.86, height: h)
                    .rotationEffect(.degrees(p ? Double(k % 2 == 0 ? -50 : 42) : Double(min(0, d.height)) * 0.1), anchor: .trailing)
                    .offset(x: p ? (k % 2 == 0 ? -80 : 80) : 0, y: p ? -s.height * 1.2 : min(0, d.height) * 0.6)
                    .opacity(p ? 0 : 1)
                    .position(c)
                    .gesture(DragGesture(minimumDistance: 4, coordinateSpace: .named("geste")).onChanged { v in if !p { glisse[k] = v.translation; levier = CGPoint(x: s.width * 0.12, y: c.y + min(0, v.translation.height) * 0.6) } }
                        .onEnded { v in
                            levier = nil
                            if v.translation.height < -45 { ote(k, total, son: "sfx_latte", ici: CGPoint(x: s.width * 0.2, y: c.y)) } else { withAnimation(.spring()) { glisse[k] = .zero } }
                        })
                    .accessibilityIdentifier("latte_\(k)")
            }
        }
    }

    /// étape 2, les volets : on les décroche en les tirant vers l'extérieur
    func volets(_ s: CGSize) -> some View {
        ZStack {
            ForEach(0..<2, id: \.self) { k in
                let d = glisse[k] ?? .zero, p = parti.contains(k), sens: CGFloat = k == 0 ? -1 : 1
                let c = CGPoint(x: s.width * (k == 0 ? 0.3 : 0.7), y: s.height * 0.5)
                Image("res_volet").resizable().frame(width: s.width * 0.3, height: s.height * 0.72).shadow(color: .black.opacity(0.6), radius: 5, y: 4)
                    .rotation3DEffect(.degrees(Double(max(0, d.width * sens)) * 0.4 * Double(-sens)), axis: (x: 0, y: 1, z: 0), anchor: k == 0 ? .leading : .trailing)
                    .offset(x: p ? sens * s.width * 0.5 : max(0, d.width * sens) * sens * 0.5, y: p ? s.height : 0)
                    .rotationEffect(.degrees(p ? Double(sens) * 55 : Double(max(0, d.width * sens)) * 0.05 * Double(sens))).opacity(p ? 0 : 1)
                    .position(c)
                    .gesture(DragGesture(minimumDistance: 4).onChanged { v in if !p { glisse[k] = v.translation } }
                        .onEnded { v in
                            if v.translation.width * sens > 70 { ote(k, 2, son: "sfx_demonte_volets", ici: c) } else { withAnimation(.spring()) { glisse[k] = .zero } }
                        })
                    .accessibilityIdentifier("volet_\(k)")
            }
        }
    }
}

// MARK: - Réparations de nuit
/// la réparation d'un incident (vitre, toit, poêle) : réussie à temps → l'incident est réglé ; sinon c'est comme « laisser »
struct GesteNuit: View {
    let incident: Incident
    let sansChrono: Bool
    let fin: (Bool) -> Void
    @State private var fait = 0
    @State private var reste = 1.0
    @State private var poses: Set<Int> = []           // planches posées / bûches rentrées / paquets de neige partis
    @State private var coups: [Int: Int] = [:]
    @State private var glisse: [Int: CGSize] = [:]
    @State private var fini = false
    @State private var rafales: [Rafale] = []
    @State private var frappes: [Frappe] = []
    @State private var secousse = 0.0
    private let duree = 16.0
    static let types = ["vitre", "toit", "poele"]

    var total: Int { incident.type == "vitre" ? 6 : incident.type == "toit" ? 12 : 3 }
    var body: some View {
        CadreGeste(titre: T("geste.\(incident.type).titre"), aide: T("geste.\(incident.type).aide"), fait: fait, total: total, reste: sansChrono ? nil : reste) {
            GeometryReader { g in
                ZStack {
                    Image("nuit_\(incident.type)").resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                    if incident.type != "poele" { Neige(intensite: 0.7, vent: 0.8).opacity(incident.type == "vitre" ? max(0.1, 1 - Double(poses.count) * 0.3) : 1).allowsHitTesting(false) }
                    switch incident.type {
                    case "vitre": vitre(g.size)
                    case "toit": toit(g.size)
                    default: poele(g.size)
                    }
                    Eclats(rafales: rafales)
                    Frappes(frappes: frappes, largeur: g.size.width)
                }
                .modifier(Tremblement(animatableData: secousse))
            }
        }
        .task {
            if Gestes.auto { try? await Task.sleep(for: .milliseconds(300)); termine(true); return }
            let debut = Date()
            while !fini {
                try? await Task.sleep(for: .milliseconds(50))
                if !sansChrono { reste = max(0, 1 - Date().timeIntervalSince(debut) / duree); if reste <= 0 { termine(false) } }
            }
        }
    }
    func termine(_ ok: Bool) { guard !fini else { return }; fini = true; fin(ok) }
    func avance(_ son: String, fort: Bool = false, ici: CGPoint, _ genre: Rafale.Genre) {
        fait += 1; Sons.shared.effet(son, volume: 0.8); Gestes.vibre(fort)
        rafales.append(Rafale(point: ici, genre: genre))
        if fort { withAnimation(.linear(duration: 0.2)) { secousse += 0.4 } }
        if fait >= total { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { termine(true) } }
    }

    /// trois planches à glisser sur le carreau, puis un clou par planche (deux coups de marteau)
    func vitre(_ s: CGSize) -> some View {
        ZStack {
            ForEach(0..<3, id: \.self) { k in
                let pose = poses.contains(k), d = glisse[k] ?? .zero
                let cible = CGPoint(x: s.width * 0.5, y: s.height * (0.3 + 0.14 * Double(k)))
                let depart = CGPoint(x: s.width * (0.3 + 0.2 * Double(k)), y: s.height * 0.88)
                Planche().frame(width: s.width * 0.62, height: s.height * 0.12)
                    .rotationEffect(.degrees(pose ? Double(k - 1) * 4 : Double(k - 1) * 14))
                    .scaleEffect(pose ? 1 : 0.55)
                    .position(pose ? cible : CGPoint(x: depart.x + d.width, y: depart.y + d.height))
                    .gesture(DragGesture(minimumDistance: 2).onChanged { v in if !pose { glisse[k] = v.translation } }
                        .onEnded { v in
                            if !pose && depart.y + v.translation.height < s.height * 0.62 { withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { _ = poses.insert(k) }; avance("sfx_bois_reserve", ici: cible, .poussiere) }
                            else { withAnimation(.spring()) { glisse[k] = .zero } }
                        })
                    .accessibilityIdentifier("planche_\(k)")
                if pose {
                    let c = coups[k] ?? 0, ici = CGPoint(x: cible.x + CGFloat(k - 1) * s.width * 0.16, y: cible.y)
                    Button {
                        guard c < 2 else { return }
                        withAnimation(.spring(response: 0.15, dampingFraction: 0.5)) { coups[k] = c + 1 }
                        frappes.append(Frappe(point: ici, outil: "res_marteau"))
                        if c + 1 >= 2 { avance("sfx_clou", fort: true, ici: ici, .bois) } else { Sons.shared.effet("sfx_clou", volume: 0.6); Gestes.vibre(); withAnimation(.linear(duration: 0.2)) { secousse += 0.3 } }
                    } label: {
                        Tete().frame(width: 24 - CGFloat(c) * 5, height: 24 - CGFloat(c) * 5)
                            .frame(width: 60, height: 50).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).position(ici)
                    .accessibilityIdentifier("clou_\(k)")
                }
            }
        }
    }

    /// douze paquets de neige à pousser hors du toit en passant le doigt dessus
    func toit(_ s: CGSize) -> some View {
        func centre(_ k: Int) -> CGPoint { CGPoint(x: s.width * (0.2 + 0.2 * Double(k % 4) + (k / 4 == 1 ? 0.05 : 0)), y: s.height * (0.26 + 0.17 * Double(k / 4))) }
        return ZStack {
            ForEach(0..<12, id: \.self) { k in
                let p = poses.contains(k)
                Image("res_neige").resizable().scaledToFit().frame(width: s.width * 0.3)
                    .offset(x: p ? CGFloat(k % 2 == 0 ? -30 : 30) : 0, y: p ? s.height : 0).rotationEffect(.degrees(p ? Double(k % 2 == 0 ? -25 : 25) : 0)).opacity(p ? 0 : 0.96)
                    .position(centre(k))
            }
            Color.clear.contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                    for k in 0..<12 where !poses.contains(k) {
                        let c = centre(k)
                        if abs(v.location.x - c.x) < s.width * 0.1 && abs(v.location.y - c.y) < s.height * 0.09 {
                            withAnimation(.easeIn(duration: 0.55)) { _ = poses.insert(k) }; avance("sfx_pelle", ici: c, .neige)
                        }
                    }
                })
                .accessibilityIdentifier("toit_neige")
        }
    }

    /// trois bûches à glisser dans la porte du poêle : le feu reprend à chaque bûche
    func poele(_ s: CGSize) -> some View {
        let porte = CGPoint(x: s.width * 0.55, y: s.height * 0.6)
        return ZStack {
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate, vac = 0.85 + 0.1 * sin(t * 7.3) + 0.05 * sin(t * 13.1)
                Circle().fill(RadialGradient(colors: [Color(red: 1, green: 0.6, blue: 0.2).opacity((0.2 + 0.22 * Double(fait)) * vac), .clear], center: .center, startRadius: 2, endRadius: s.width * (0.15 + 0.1 * Double(fait))))
                    .frame(width: s.width * 1.1, height: s.width * 1.1).position(porte).blendMode(.screen)
            }.allowsHitTesting(false)
            Color.clear.frame(width: 50, height: 50).accessibilityElement().accessibilityIdentifier("porte_poele").position(porte).allowsHitTesting(false)
            ForEach(0..<3, id: \.self) { k in
                let dedans = poses.contains(k), d = glisse[k] ?? .zero
                let depart = CGPoint(x: s.width * (0.15 + 0.22 * Double(k)), y: s.height * (k == 1 ? 0.9 : 0.86))
                Image("res_buche").resizable().scaledToFit().frame(width: s.width * 0.2).contentShape(Rectangle()).rotationEffect(.degrees(Double(k * 14 - 12)))
                    .scaleEffect(dedans ? 0.3 : 1).opacity(dedans ? 0 : 1)
                    .position(dedans ? porte : CGPoint(x: depart.x + d.width, y: depart.y + d.height))
                    .shadow(color: .black.opacity(0.6), radius: 3, y: 3)
                    .gesture(DragGesture(minimumDistance: 2).onChanged { v in if !dedans { glisse[k] = v.translation } }
                        .onEnded { v in
                            let x = depart.x + v.translation.width, y = depart.y + v.translation.height
                            if abs(x - porte.x) < s.width * 0.22 && abs(y - porte.y) < s.height * 0.2 { withAnimation(.easeIn(duration: 0.3)) { _ = poses.insert(k) }; avance("sfx_allumette", fort: true, ici: porte, .feu) }
                            else { withAnimation(.spring()) { glisse[k] = .zero } }
                        })
                    .accessibilityIdentifier("buche_\(k)")
            }
        }
    }
}

// MARK: - Le chemin de la ville : trois sortes d'obstacles, selon le lieu et le jour
struct GesteChemin: View {
    @Environment(Jeu.self) private var jeu
    let fin: () -> Void
    @State private var fait = 0
    @State private var partis: Set<Int> = []
    @State private var glisse: [Int: CGSize] = [:]
    @State private var coups: [Int: Int] = [:]
    @State private var rafales: [Rafale] = []
    @State private var frappes: [Frappe] = []
    @State private var secousse = 0.0
    /// 0 : rue encombrée (branches, congères) · 1 : grille prise dans la glace · 2 : barricade de caisses
    var variante: Int {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-chemin"), i + 1 < a.count, let v = Int(a[i + 1]) { return v }
        return ((jeu.x.expedition?.lieu ?? 0) + jeu.s.jour) % 3
    }
    // obstacles : (genre, x, y) ; genres : branche (tirer), neige (balayer), glace (3 coups), caisse (tirer)
    var obstacles: [(String, Double, Double)] {
        switch variante {
        case 1: return [("glace", 0.5, 0.5), ("glace", 0.26, 0.42), ("glace", 0.74, 0.44), ("neige", 0.3, 0.84), ("neige", 0.7, 0.84)]
        case 2: return [("caisse", 0.36, 0.62), ("caisse", 0.62, 0.64), ("caisse", 0.5, 0.42), ("branche", 0.5, 0.8), ("neige", 0.2, 0.86), ("neige", 0.82, 0.86)]
        default: return [("branche", 0.4, 0.5), ("branche", 0.62, 0.7), ("neige", 0.24, 0.8), ("neige", 0.52, 0.86), ("neige", 0.78, 0.8), ("neige", 0.5, 0.64)]
        }
    }
    var body: some View {
        let obs = obstacles
        CadreGeste(titre: T("geste.chemin\(variante).titre"), aide: T("geste.chemin\(variante).aide"), fait: fait, total: obs.count) {
            GeometryReader { g in
                let s = g.size
                ZStack {
                    Image(variante == 1 ? "lieu_grille" : "lieu_chemin").resizable().scaledToFill().frame(width: s.width, height: s.height).clipped()
                    Neige(intensite: 0.5, vent: 0.4).allowsHitTesting(false)
                    // la neige d'abord (dessous), balayée au doigt
                    ForEach(Array(obs.enumerated()), id: \.offset) { k, o in
                        if o.0 == "neige" {
                            let p = partis.contains(k)
                            Image("res_neige").resizable().scaledToFit().frame(width: s.width * 0.36)
                                .offset(x: p ? (k % 2 == 0 ? -s.width : s.width) * 0.5 : 0).opacity(p ? 0 : 1).position(x: o.1 * s.width, y: o.2 * s.height)
                        }
                    }
                    Color.clear.contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                            for (k, o) in obs.enumerated() where o.0 == "neige" && !partis.contains(k) {
                                let c = CGPoint(x: o.1 * s.width, y: o.2 * s.height)
                                if abs(v.location.x - c.x) < s.width * 0.13 && abs(v.location.y - c.y) < s.height * 0.1 { ote(k, obs.count, "sfx_pelle", c, .neige) }
                            }
                        })
                        .accessibilityIdentifier("chemin_neige")
                    ForEach(Array(obs.enumerated()), id: \.offset) { k, o in
                        let c = CGPoint(x: o.1 * s.width, y: o.2 * s.height), p = partis.contains(k), d = glisse[k] ?? .zero
                        if o.0 == "branche" || o.0 == "caisse" {
                            let sens: CGFloat = o.1 < 0.5 ? -1 : 1
                            Image(o.0 == "branche" ? "res_branche" : "res_caisse").resizable().scaledToFit().frame(width: s.width * (o.0 == "branche" ? 0.62 : 0.3))
                                .rotationEffect(.degrees(o.0 == "branche" ? (k % 2 == 0 ? -12 : 16) : Double(k * 5 - 5) + (p ? Double(sens) * 60 : 0))).scaleEffect(x: o.0 == "branche" && k % 2 == 1 ? -1 : 1, y: 1)
                                .offset(x: p ? (d.width < 0 ? -1 : 1) * s.width : d.width, y: p ? s.height * 0.3 : d.height * 0.3).opacity(p ? 0 : 1)
                                .shadow(color: .black.opacity(0.5), radius: 4, y: 4)
                                .position(c)
                                .gesture(DragGesture(minimumDistance: 4).onChanged { v in if !p { glisse[k] = v.translation } }
                                    .onEnded { v in if abs(v.translation.width) > 70 { ote(k, obs.count, o.0 == "branche" ? "sfx_latte" : "sfx_bois_reserve", c, .bois) } else { withAnimation(.spring()) { glisse[k] = .zero } } })
                                .accessibilityIdentifier("\(o.0)_\(k)")
                        } else if o.0 == "glace" {
                            let n = coups[k] ?? 0
                            Button {
                                guard n < 3 else { return }
                                withAnimation(.spring(response: 0.15, dampingFraction: 0.4)) { coups[k] = n + 1 }
                                frappes.append(Frappe(point: c, outil: "res_marteau"))
                                withAnimation(.linear(duration: 0.2)) { secousse += 0.3 }
                                if n + 1 >= 3 { ote(k, obs.count, "sfx_vitre", c, .glace) } else { rafales.append(Rafale(point: c, genre: .glace)); Sons.shared.effet("sfx_clou", volume: 0.7); Gestes.vibre() }
                            } label: {
                                Image("res_glace").resizable().scaledToFit().frame(width: s.width * 0.26)
                                    .overlay { if n > 0 { FissuresGlace(n: n).stroke(.white.opacity(0.9), lineWidth: 1.5).padding(8) } }
                                    .scaleEffect(1 - 0.06 * Double(n)).shadow(color: .black.opacity(0.5), radius: 4, y: 3)
                            }
                            .buttonStyle(.plain).scaleEffect(p ? 0.2 : 1).opacity(p ? 0 : 1).position(c)
                            .accessibilityIdentifier("glace_\(k)")
                        }
                    }
                    Eclats(rafales: rafales)
                    Frappes(frappes: frappes, largeur: s.width)
                }
                .modifier(Tremblement(animatableData: secousse))
            }
        }
    }
    func ote(_ k: Int, _ total: Int, _ son: String, _ c: CGPoint, _ g: Rafale.Genre) {
        guard !partis.contains(k) else { return }
        withAnimation(.easeIn(duration: 0.45)) { _ = partis.insert(k) }
        fait += 1; Sons.shared.effet(son, volume: 0.8); Gestes.vibre(true)
        rafales.append(Rafale(point: c, genre: g))
        if fait >= total { DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { fin() } }
    }
}
/// fissures qui s'étendent dans un bloc de glace à chaque coup
struct FissuresGlace: Shape {
    let n: Int
    func path(in r: CGRect) -> Path {
        var p = Path(); let c = CGPoint(x: r.midX, y: r.midY)
        for i in 0..<(n * 4) {
            let a = Double(i) * 1.7 + 0.4, l = r.width * (0.25 + 0.2 * abs(sin(Double(i) * 3.3)))
            p.move(to: c); let m = CGPoint(x: c.x + cos(a) * l * 0.5, y: c.y + sin(a) * l * 0.5)
            p.addLine(to: m); p.addLine(to: CGPoint(x: m.x + cos(a + 0.6) * l * 0.5, y: m.y + sin(a + 0.6) * l * 0.5))
        }
        return p
    }
}

// MARK: - Fabrication : assembler l'objet sur l'établi
/// quatre morceaux à remettre à leur place sur l'établi, puis trois rivets à frapper
struct GesteFabrication: View {
    let objet: String
    let fin: (Bool) -> Void
    @State private var places: Set<Int> = []
    @State private var glisse: [Int: CGSize] = [:]
    @State private var coups: [Int: Int] = [:]
    @State private var fait = 0
    @State private var termine = false
    @State private var rafales: [Rafale] = []
    @State private var frappes: [Frappe] = []
    @State private var secousse = 0.0
    var body: some View {
        CadreGeste(titre: T("geste.fab.titre", T("obj.\(objet)")), aide: T(places.count < 4 ? "geste.fab.aide1" : "geste.fab.aide2"), fait: fait, total: 7, annuler: termine ? nil : { fin(false) }) {
            GeometryReader { g in
                let s = g.size, S = min(s.width, s.height) * 0.6, o = CGPoint(x: s.width / 2, y: s.height * 0.47)
                let departs: [CGPoint] = [CGPoint(x: 0.14, y: 0.8), CGPoint(x: 0.86, y: 0.2), CGPoint(x: 0.86, y: 0.82), CGPoint(x: 0.14, y: 0.22)]
                ZStack {
                    Image("lieu_etabli").resizable().scaledToFill().frame(width: s.width, height: s.height).clipped().overlay(Color.black.opacity(0.2))
                    // le gabarit : où va l'objet
                    RoundedRectangle(cornerRadius: 8).stroke(.white.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])).frame(width: S, height: S).position(o)
                    Image("obj_\(objet)").resizable().scaledToFill().frame(width: S, height: S).clipped().opacity(0.13).position(o)
                    ForEach(0..<4, id: \.self) { k in
                        let col = CGFloat(k % 2), lig = CGFloat(k / 2), pose = places.contains(k), d = glisse[k] ?? .zero
                        let cible = CGPoint(x: o.x + (col - 0.5) * S / 2, y: o.y + (lig - 0.5) * S / 2)
                        let dep = CGPoint(x: departs[k].x * s.width, y: departs[k].y * s.height)
                        Color.clear.frame(width: 30, height: 30).accessibilityElement().accessibilityIdentifier("fente_\(k)").position(cible).allowsHitTesting(false)
                        Image("obj_\(objet)").resizable().scaledToFill().frame(width: S, height: S)
                            .offset(x: (0.5 - col) * S / 2, y: (0.5 - lig) * S / 2).frame(width: S / 2, height: S / 2).clipped()
                            .overlay(Rectangle().stroke(.black.opacity(pose ? 0.25 : 0.6), lineWidth: 1))
                            .rotationEffect(.degrees(pose ? 0 : Double(k * 17 - 20))).scaleEffect(pose ? 1 : 0.62)
                            .shadow(color: .black.opacity(pose ? 0.2 : 0.7), radius: pose ? 1 : 6, y: pose ? 0 : 5)
                            .position(pose ? cible : CGPoint(x: dep.x + d.width, y: dep.y + d.height))
                            .zIndex(pose ? 0 : 2)
                            .gesture(DragGesture(minimumDistance: 2).onChanged { v in if !pose { glisse[k] = v.translation } }
                                .onEnded { v in
                                    let x = dep.x + v.translation.width, y = dep.y + v.translation.height
                                    if !pose && abs(x - cible.x) < S * 0.22 && abs(y - cible.y) < S * 0.22 {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { _ = places.insert(k) }
                                        fait += 1; Sons.shared.effet("sfx_bois_reserve", volume: 0.7); Gestes.vibre(); rafales.append(Rafale(point: cible, genre: .poussiere))
                                    } else { withAnimation(.spring()) { glisse[k] = .zero } }
                                })
                            .accessibilityIdentifier("morceau_\(k)")
                    }
                    if places.count == 4 {
                        ForEach(0..<3, id: \.self) { k in
                            let c = coups[k] ?? 0, ici = CGPoint(x: o.x + CGFloat(k - 1) * S * 0.3, y: o.y + (k == 1 ? -S * 0.25 : S * 0.25))
                            Button {
                                guard c < 2 else { return }
                                withAnimation(.spring(response: 0.15, dampingFraction: 0.5)) { coups[k] = c + 1 }
                                frappes.append(Frappe(point: ici, outil: "res_marteau")); withAnimation(.linear(duration: 0.2)) { secousse += 0.3 }
                                rafales.append(Rafale(point: ici, genre: .feu)); Sons.shared.effet("sfx_clou", volume: 0.8); Gestes.vibre(c == 1)
                                if c + 1 >= 2 {
                                    fait += 1
                                    if fait >= 7 && !termine { termine = true; Sons.shared.effet("sfx_atelier", volume: 0.8, delai: 0.2); DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { fin(true) } }
                                }
                            } label: { Tete().frame(width: 26 - CGFloat(c) * 5, height: 26 - CGFloat(c) * 5).frame(width: 60, height: 56).contentShape(Rectangle()) }
                            .buttonStyle(.plain).position(ici).transition(.scale).zIndex(3)
                            .accessibilityIdentifier("rivet_\(k)")
                        }
                    }
                    if termine { RoundedRectangle(cornerRadius: 8).stroke(Color(red: 1, green: 0.82, blue: 0.4), lineWidth: 3).frame(width: S, height: S).position(o).shadow(color: .orange, radius: 12).transition(.opacity) }
                    Eclats(rafales: rafales).zIndex(4)
                    Frappes(frappes: frappes, largeur: s.width).zIndex(5)
                }
                .modifier(Tremblement(animatableData: secousse))
            }
        }
        .onAppear { if Gestes.auto { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { fin(true) } } }
    }
}
