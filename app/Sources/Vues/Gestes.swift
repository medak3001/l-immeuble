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

/// une planche de bois dessinée (veines, nœuds), réutilisée partout
struct Planche: View {
    var sombre = false
    var body: some View {
        let a = sombre ? Color(red: 0.36, green: 0.23, blue: 0.13) : Color(red: 0.62, green: 0.42, blue: 0.24)
        let b = sombre ? Color(red: 0.27, green: 0.17, blue: 0.1) : Color(red: 0.5, green: 0.32, blue: 0.17)
        RoundedRectangle(cornerRadius: 3).fill(LinearGradient(colors: [a, b, a], startPoint: .top, endPoint: .bottom))
            .overlay(Canvas { ctx, s in
                for i in 0..<4 {
                    var p = Path(); let y = s.height * (0.2 + 0.2 * Double(i))
                    p.move(to: CGPoint(x: 0, y: y)); p.addCurve(to: CGPoint(x: s.width, y: y + 2), control1: CGPoint(x: s.width * 0.3, y: y - 3), control2: CGPoint(x: s.width * 0.7, y: y + 4))
                    ctx.stroke(p, with: .color(.black.opacity(0.18)), lineWidth: 1)
                }
            })
            .overlay(RoundedRectangle(cornerRadius: 3).stroke(.black.opacity(0.45), lineWidth: 1))
            .shadow(color: .black.opacity(0.5), radius: 2, y: 2)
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
                }
            }
        }
        .onAppear { if Gestes.auto { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { fin(true) } } }
    }

    func ote(_ k: Int, _ total: Int, son: String) {
        guard !parti.contains(k) else { return }
        withAnimation(.easeIn(duration: 0.45)) { _ = parti.insert(k) }
        fait += 1; Sons.shared.effet(son, volume: 0.8); Gestes.vibre(true)
        if fait >= total && !termine { termine = true; DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { fin(true) } }
    }

    /// étape 0, les meubles : un panneau tenu par des vis ; chaque vis se dévisse en trois coups
    func vis(_ s: CGSize, _ total: Int) -> some View {
        let pos: [CGPoint] = [CGPoint(x: 0.22, y: 0.3), CGPoint(x: 0.78, y: 0.3), CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.22, y: 0.72), CGPoint(x: 0.78, y: 0.72)]
        return ZStack {
            Planche().frame(width: s.width * 0.74, height: s.height * 0.62)
                .rotationEffect(.degrees(fait >= total ? 12 : 0)).offset(y: fait >= total ? s.height : 0).animation(.easeIn(duration: 0.5), value: fait >= total)
            ForEach(0..<total, id: \.self) { k in
                let t = tours[k] ?? 0
                Button {
                    guard t < 3 else { return }
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { tours[k] = t + 1 }
                    Sons.shared.effet("sfx_vis", volume: 0.7); Gestes.vibre()
                    if t + 1 >= 3 { ote(k, total, son: "sfx_bois_reserve") }
                } label: {
                    ZStack {
                        Circle().fill(RadialGradient(colors: [Color(white: 0.85), Color(white: 0.4)], center: .topLeading, startRadius: 1, endRadius: 22))
                        Rectangle().fill(.black.opacity(0.7)).frame(width: 22, height: 4)
                    }
                    .frame(width: 34, height: 34).rotationEffect(.degrees(Double(t) * 120)).scaleEffect(1 + 0.18 * Double(t))
                    .shadow(color: .black.opacity(0.6), radius: CGFloat(2 + t * 2), y: CGFloat(1 + t))
                    .frame(width: 56, height: 56).contentShape(Rectangle())
                }
                .buttonStyle(.plain).opacity(parti.contains(k) ? 0 : 1).offset(y: parti.contains(k) ? 60 : 0)
                .position(x: pos[k].x * s.width, y: pos[k].y * s.height)
                .accessibilityIdentifier("vis_\(k)")
            }
        }
    }

    /// étape 1, le parquet : chaque latte s'arrache en la tirant vers le haut
    func lattes(_ s: CGSize, _ total: Int) -> some View {
        let h = s.height * 0.115
        return ZStack {
            ForEach(0..<total, id: \.self) { k in
                let d = glisse[k] ?? .zero, p = parti.contains(k)
                Planche(sombre: k % 2 == 1).frame(width: s.width * 0.86, height: h)
                    .rotationEffect(.degrees(p ? Double(k % 2 == 0 ? -35 : 30) : Double(d.height) * -0.08), anchor: .leading)
                    .offset(x: p ? (k % 2 == 0 ? -60 : 60) : 0, y: p ? -s.height * 1.2 : min(0, d.height))
                    .opacity(p ? 0 : 1)
                    .position(x: s.width / 2, y: s.height * (0.2 + 0.125 * Double(k)))
                    .gesture(DragGesture(minimumDistance: 4).onChanged { v in if !p { glisse[k] = v.translation } }
                        .onEnded { v in
                            if v.translation.height < -45 { ote(k, total, son: "sfx_latte") } else { withAnimation(.spring()) { glisse[k] = .zero } }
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
                VStack(spacing: 3) { ForEach(0..<7, id: \.self) { _ in Planche(sombre: true) } }
                    .padding(6).background(Color(red: 0.2, green: 0.13, blue: 0.08))
                    .frame(width: s.width * 0.3, height: s.height * 0.7)
                    .rotation3DEffect(.degrees(Double(max(0, d.width * sens)) * 0.35 * Double(-sens)), axis: (x: 0, y: 1, z: 0), anchor: k == 0 ? .leading : .trailing)
                    .offset(x: p ? sens * s.width : max(0, d.width * sens) * sens * 0.6, y: p ? s.height * 0.5 : 0)
                    .rotationEffect(.degrees(p ? Double(sens) * 40 : 0)).opacity(p ? 0 : 1)
                    .position(x: s.width * (k == 0 ? 0.3 : 0.7), y: s.height * 0.5)
                    .gesture(DragGesture(minimumDistance: 4).onChanged { v in if !p { glisse[k] = v.translation } }
                        .onEnded { v in
                            if v.translation.width * sens > 70 { ote(k, 2, son: "sfx_demonte_volets") } else { withAnimation(.spring()) { glisse[k] = .zero } }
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
    private let duree = 16.0
    static let types = ["vitre", "toit", "poele"]

    var total: Int { incident.type == "vitre" ? 6 : incident.type == "toit" ? 12 : 3 }
    var body: some View {
        CadreGeste(titre: T("geste.\(incident.type).titre"), aide: T("geste.\(incident.type).aide"), fait: fait, total: total, reste: sansChrono ? nil : reste) {
            GeometryReader { g in
                ZStack {
                    Image("nuit_\(incident.type)").resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                    switch incident.type {
                    case "vitre": vitre(g.size)
                    case "toit": toit(g.size)
                    default: poele(g.size)
                    }
                }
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
    func avance(_ son: String, fort: Bool = false) {
        fait += 1; Sons.shared.effet(son, volume: 0.8); Gestes.vibre(fort)
        if fait >= total { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { termine(true) } }
    }

    /// trois planches à glisser sur le carreau, puis un clou par planche (deux coups de marteau)
    func vitre(_ s: CGSize) -> some View {
        ZStack {
            ForEach(0..<3, id: \.self) { k in
                let pose = poses.contains(k), d = glisse[k] ?? .zero
                let cible = CGPoint(x: s.width * 0.5, y: s.height * (0.3 + 0.14 * Double(k)))
                let depart = CGPoint(x: s.width * (0.3 + 0.2 * Double(k)), y: s.height * 0.88)
                Planche().frame(width: s.width * 0.6, height: s.height * 0.11)
                    .rotationEffect(.degrees(pose ? Double(k - 1) * 4 : Double(k - 1) * 14))
                    .scaleEffect(pose ? 1 : 0.55)
                    .position(pose ? cible : CGPoint(x: depart.x + d.width, y: depart.y + d.height))
                    .gesture(DragGesture(minimumDistance: 2).onChanged { v in if !pose { glisse[k] = v.translation } }
                        .onEnded { v in
                            if !pose && depart.y + v.translation.height < s.height * 0.62 { withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { _ = poses.insert(k) }; avance("sfx_bois_reserve") }
                            else { withAnimation(.spring()) { glisse[k] = .zero } }
                        })
                    .accessibilityIdentifier("planche_\(k)")
                if pose {
                    let c = coups[k] ?? 0
                    Button {
                        guard c < 2 else { return }
                        withAnimation(.spring(response: 0.15, dampingFraction: 0.5)) { coups[k] = c + 1 }
                        if c + 1 >= 2 { avance("sfx_clou", fort: true) } else { Sons.shared.effet("sfx_clou", volume: 0.6); Gestes.vibre() }
                    } label: {
                        Circle().fill(RadialGradient(colors: [Color(white: 0.9), Color(white: 0.35)], center: .topLeading, startRadius: 1, endRadius: 14))
                            .frame(width: 22 - CGFloat(c) * 5, height: 22 - CGFloat(c) * 5)
                            .shadow(color: .black.opacity(0.7), radius: CGFloat(4 - c * 2), y: CGFloat(3 - c))
                            .frame(width: 60, height: 50).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).position(x: cible.x + CGFloat(k - 1) * s.width * 0.16, y: cible.y)
                    .accessibilityIdentifier("clou_\(k)")
                }
            }
        }
    }

    /// douze paquets de neige à pousser hors du toit en passant le doigt dessus
    func toit(_ s: CGSize) -> some View {
        ZStack {
            ForEach(0..<12, id: \.self) { k in
                let p = poses.contains(k)
                let c = CGPoint(x: s.width * (0.2 + 0.2 * Double(k % 4) + (k / 4 == 1 ? 0.05 : 0)), y: s.height * (0.26 + 0.17 * Double(k / 4)))
                Image("res_neige").resizable().scaledToFit().frame(width: s.width * 0.3)
                    .offset(y: p ? s.height : 0).opacity(p ? 0 : 0.96)
                    .position(c)
            }
            Color.clear.contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                    for k in 0..<12 where !poses.contains(k) {
                        let c = CGPoint(x: s.width * (0.2 + 0.2 * Double(k % 4) + (k / 4 == 1 ? 0.05 : 0)), y: s.height * (0.26 + 0.17 * Double(k / 4)))
                        if abs(v.location.x - c.x) < s.width * 0.1 && abs(v.location.y - c.y) < s.height * 0.09 {
                            withAnimation(.easeIn(duration: 0.5)) { _ = poses.insert(k) }; avance("sfx_pelle")
                        }
                    }
                })
                .accessibilityIdentifier("toit_neige")
        }
    }

    /// trois bûches à glisser dans la porte du poêle
    func poele(_ s: CGSize) -> some View {
        let porte = CGPoint(x: s.width * 0.55, y: s.height * 0.6)
        return ZStack {
            Circle().fill(RadialGradient(colors: [Color(red: 1, green: 0.6, blue: 0.2).opacity(0.25 + 0.2 * Double(fait)), .clear], center: .center, startRadius: 2, endRadius: s.width * (0.15 + 0.08 * Double(fait))))
                .frame(width: s.width * 0.9, height: s.width * 0.9).position(porte).blendMode(.screen).allowsHitTesting(false)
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
                            if abs(x - porte.x) < s.width * 0.22 && abs(y - porte.y) < s.height * 0.2 { withAnimation(.easeIn(duration: 0.3)) { _ = poses.insert(k) }; avance("sfx_allumette", fort: true) }
                            else { withAnimation(.spring()) { glisse[k] = .zero } }
                        })
                    .accessibilityIdentifier("buche_\(k)")
            }
        }
    }
}
