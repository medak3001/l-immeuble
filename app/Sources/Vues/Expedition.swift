import SwiftUI
import MoteurImmeuble

/// L'expédition en ville, pas à pas (17/12) : à chaque pas on voit ce qu'on a trouvé et le risque du pas suivant.
/// « Pousser plus loin » peut tout faire perdre ; « Rentrer » met le sac à l'abri.
struct ExpeditionVue: View {
    @Environment(Jeu.self) private var jeu
    var nouveau = false                         // on vient de partir : il faut d'abord dégager le chemin
    let fin: () -> Void
    @State private var chemin = false
    @State private var aFouiller = false          // le butin du pas en cours est encore dans les caisses
    @State private var ouvertes: Set<Int> = []
    @State private var suspense = false
    @State private var secousse = 0.0
    @State private var retour: RetourExpedition?
    @State private var dernier = 0            // nombre de cartes déjà montrées (pour l'animation d'arrivée)
    @State private var zoom = false
    private var rapide: Bool { UserDefaults.standard.bool(forKey: "animationsRapides") || ProcessInfo.processInfo.arguments.contains("-nuitRapide") }

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.06, blue: 0.08).ignoresSafeArea()
            if let r = retour { RetourVue(r: r, fin: fin) }
            else if let e = jeu.x.expedition { enCours(e) }
            if chemin { GesteChemin { withAnimation { chemin = false }; Sons.shared.effet("sfx_pas_neige") }.transition(.opacity).zIndex(5) }
        }
        .onAppear {
            zoom = true
            let n = jeu.x.expedition?.pas ?? 0
            if nouveau && !Gestes.auto { dernier = max(0, n - 1); chemin = true; aFouiller = true }
            else { dernier = 0; withAnimation(.easeOut(duration: 0.5)) { dernier = n } }
        }
    }

    @ViewBuilder func enCours(_ e: Expedition) -> some View {
        let L = LIEUX[e.lieu], perdu = e.issue == .perdu
        let danger = jeu.dangerSuivant
        VStack(spacing: 12) {
            // le lieu, avec le voisin qui avance dedans
            Color.clear.frame(maxWidth: .infinity).frame(height: 300)
                .overlay {
                    Image("lieu_\(L.id)").resizable().scaledToFill()
                        .scaleEffect(zoom ? 1.0 + 0.05 * Double(e.pas) : 1.0, anchor: .center).animation(.easeInOut(duration: 1.2), value: e.pas)
                }
                .clipped()
                .overlay(Color.black.opacity(suspense ? 0.55 : perdu ? 0.5 : 0.1 * Double(e.pas - 1)).animation(.easeInOut(duration: 0.4), value: suspense))
                .overlay(perdu ? Color.red.opacity(0.18) : .clear)
                .overlay { if ["chantier", "parc"].contains(L.id) { Neige(intensite: 0.5, vent: 0.4).allowsHitTesting(false) } }
                .overlay(alignment: .bottomLeading) {
                    Image("v_\(e.qui)_\(perdu ? "triste" : suspense ? "froid" : "debout")").resizable().scaledToFit().frame(height: 170)
                        .offset(x: 14 + CGFloat(e.pas - 1) * 34).animation(.easeInOut(duration: 0.9), value: e.pas)
                        .shadow(color: .black.opacity(0.6), radius: 6, y: 3)
                }
                .overlay { if aFouiller && !perdu, let t = e.sac.last { Caisses(t: t, pas: e.pas, ouvertes: $ouvertes) { finFouille() } } }
                .overlay(alignment: .topTrailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(T("lieu.\(L.id)")).font(.custom("Cinzel-Bold", size: 20, relativeTo: .title3))
                        Text(T("exp.pas", e.pas, Expedition.pasMax)).font(.system(size: 13, weight: .semibold)).opacity(0.85)
                    }
                    .foregroundStyle(.white).padding(10).background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 10)).padding(8)
                }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .modifier(Tremblement(animatableData: secousse))

            // le sac : une carte par pas
            Text(perdu ? T("exp.perdu", T("gens.\(e.qui).nom")) : T("exp.sac")).font(.system(size: 14, weight: .semibold)).foregroundStyle(perdu ? Color(red: 1, green: 0.55, blue: 0.45) : .white.opacity(0.8))
                .multilineTextAlignment(.center)
            HStack(spacing: 6) {
                ForEach(0..<Expedition.pasMax, id: \.self) { k in
                    if k < e.sac.count {
                        CarteTrouvaille(t: e.sac[k], numero: k + 1)
                            .rotationEffect(.degrees(perdu ? Double(k * 9 - 18) : 0)).offset(y: perdu ? 60 : 0).opacity(perdu ? 0.15 : 1)
                            .scaleEffect(k < dernier ? 1 : 0.2).opacity(k < dernier ? 1 : 0)
                            .animation(.spring(response: 0.45, dampingFraction: 0.6), value: dernier)
                            .animation(.easeIn(duration: 0.7), value: perdu)
                    } else {
                        RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.18), style: StrokeStyle(lineWidth: 1, dash: [4, 4])).frame(height: 92)
                            .overlay(Text("?").font(.system(size: 20, weight: .bold)).foregroundStyle(.white.opacity(0.25)))
                    }
                }
            }
            if !perdu && !aFouiller { Text(resume(e)).font(.system(size: 16, weight: .bold)).foregroundStyle(Color(red: 1, green: 0.82, blue: 0.5)).accessibilityIdentifier("exp_total") }
            Spacer(minLength: 0)
            if aFouiller && !perdu {
                Label(T("exp.fouillez"), systemImage: "hand.tap.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white.opacity(0.9)).padding(.bottom, 20)
                    .accessibilityIdentifier("exp_fouillez")
            } else if perdu {
                BoutonPrincipal(titre: T("exp.rentrer.vide"), icone: "house.fill") { finir() }.accessibilityIdentifier("exp_rentrer")
            } else {
                if e.pas < Expedition.pasMax {
                    JaugeDanger(danger: danger, suspense: suspense)
                    HStack(spacing: 10) {
                        Button { pousser() } label: {
                            VStack(spacing: 2) {
                                Label(T("exp.pousser"), systemImage: "arrow.right.circle.fill").font(.system(size: 16, weight: .bold))
                                Text(T("exp.risque", Int((danger * 100).rounded()))).font(.system(size: 12, weight: .semibold)).opacity(0.9)
                            }
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.45, green: 0.14, blue: 0.1)))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 1, green: 0.5, blue: 0.35).opacity(0.8), lineWidth: 1.5))
                        }
                        .buttonStyle(.plain).foregroundStyle(.white).disabled(suspense).accessibilityIdentifier("exp_pousser")
                        Button { Sons.shared.tap(); finir() } label: {
                            VStack(spacing: 2) {
                                Label(T("exp.rentrer"), systemImage: "house.fill").font(.system(size: 16, weight: .bold))
                                Text(T("exp.rentrer.sous")).font(.system(size: 12, weight: .semibold)).opacity(0.9)
                            }
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background(RoundedRectangle(cornerRadius: 12).fill(LinearGradient(colors: [Color(red: 0.95, green: 0.6, blue: 0.25), Color(red: 0.78, green: 0.36, blue: 0.12)], startPoint: .top, endPoint: .bottom)))
                        }
                        .buttonStyle(.plain).foregroundStyle(.white).disabled(suspense).accessibilityIdentifier("exp_rentrer")
                    }
                } else {
                    Text(T("exp.fond")).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                    BoutonPrincipal(titre: T("exp.rentrer"), icone: "house.fill") { finir() }.accessibilityIdentifier("exp_rentrer")
                }
            }
        }
        .padding(16)
        .frame(maxWidth: 560, maxHeight: .infinity, alignment: .top)
    }

    func resume(_ e: Expedition) -> String {
        let v = e.sac.reduce(0) { $0 + $1.v }, b = e.sac.reduce(0) { $0 + $1.b }, p = e.sac.reduce(0) { $0 + $1.p }, t = e.sac.filter { $0.tresor != nil }.count
        var m: [String] = []
        if v > 0 { m.append("+\(v) \(T("res.vivres"))") }; if b > 0 { m.append("+\(b) \(T("res.bois"))") }; if p > 0 { m.append("+\(p) \(T("res.metal"))") }
        if t > 0 { m.append(T("exp.tresors", t)) }
        return m.isEmpty ? T("exp.rien") : m.joined(separator: " · ")
    }

    func pousser() {
        suspense = true
        Sons.shared.effet("sfx_danger", volume: 0.9); Sons.shared.effet("sfx_pas_neige", volume: 0.5)
        Task {
            try? await Task.sleep(for: .milliseconds(rapide ? 150 : 1500))
            let r = jeu.pousserPlusLoin()
            suspense = false
            switch r {
            case .perdu:
                Sons.shared.effet("sfx_perdu", volume: 1)
                if !UserDefaults.standard.bool(forKey: "vibrationsCoupees") { UINotificationFeedbackGenerator().notificationOccurred(.error) }
                withAnimation(.linear(duration: 0.5)) { secousse += 1 }
            case .trouve(let t):
                Sons.shared.effet("sfx_trouvaille", volume: 0.9)
                if !UserDefaults.standard.bool(forKey: "vibrationsCoupees") { UIImpactFeedbackGenerator(style: t.tresor != nil ? .heavy : .light).impactOccurred() }
                if Gestes.auto { withAnimation { dernier = jeu.x.expedition?.pas ?? dernier } }
                else { ouvertes = []; withAnimation { aFouiller = true } }       // le butin est là, encore faut-il ouvrir les caisses
                _ = t
            case nil: break
            }
        }
    }
    func finFouille() {
        let t = jeu.x.expedition?.sac.last
        Sons.shared.effet(t?.tresor != nil ? "sfx_tresor" : "sfx_bois_reserve", volume: 0.7)
        withAnimation { aFouiller = false; ouvertes = []; dernier = jeu.x.expedition?.pas ?? dernier }
    }
    func finir() { if let r = jeu.rentrerDeVille() { Sons.shared.effet("sfx_pas_neige"); withAnimation { retour = r } } else { fin() } }
}

/// secousse horizontale (sac perdu)
struct Tremblement: GeometryEffect {
    var animatableData: Double
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: 10 * sin(animatableData * .pi * 6), y: 0)) }
}

/// ce qu'un pas a donné
struct CarteTrouvaille: View {
    let t: Trouvaille, numero: Int
    var body: some View {
        let or = t.tresor != nil
        VStack(spacing: 3) {
            if let z = t.tresor {
                Image(systemName: Tresor.icone(z)).font(.system(size: 18, weight: .bold)).foregroundStyle(Color(red: 1, green: 0.85, blue: 0.4))
                Text(Tresor.nom(z)).font(.system(size: 9, weight: .bold)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
            }
            if t.v > 0 { ligne("res_vivres", t.v) }
            if t.b > 0 { ligne("res_bois", t.b) }
            if t.p > 0 { ligne("res_metal", t.p) }
            if t.v + t.b + t.p == 0 && t.tresor == nil { Text("—").opacity(0.5) }
        }
        .foregroundStyle(.white).padding(4).frame(maxWidth: .infinity).frame(height: 92)
        .background(RoundedRectangle(cornerRadius: 10).fill(or ? Color(red: 0.32, green: 0.24, blue: 0.08) : Color.white.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(or ? Color(red: 1, green: 0.82, blue: 0.4) : .white.opacity(0.25), lineWidth: or ? 1.5 : 1))
        .shadow(color: or ? .orange.opacity(0.5) : .clear, radius: 8)
        .accessibilityElement(children: .combine)
    }
    func ligne(_ i: String, _ n: Int) -> some View {
        HStack(spacing: 2) { Image(i).resizable().scaledToFit().frame(width: 18, height: 18); Text("+\(n)").font(.system(size: 13, weight: .bold)).monospacedDigit() }
    }
}

enum Tresor {
    static func icone(_ z: String) -> String {
        switch z {
        case "conserves": return "shippingbox.fill"
        case "outils": return "wrench.adjustable.fill"
        case "buches": return "flame.fill"
        case "couvertures": return "bed.double.fill"
        case "remede": return "pills.fill"
        default: return "sparkles"
        }
    }
    static func nom(_ z: String) -> String { T("tresor.\(z)") }
    static func effet(_ z: String) -> String { z.hasPrefix("curio_") ? T("tresor.curio.effet") : T("tresor.\(z).effet") }
}

/// le risque du pas suivant : une jauge avec le chiffre (jamais la couleur seule)
struct JaugeDanger: View {
    let danger: Double, suspense: Bool
    @State private var bat = false
    var body: some View {
        let c: Color = danger < 0.25 ? Color(red: 0.5, green: 0.8, blue: 0.45) : danger < 0.45 ? Color(red: 1, green: 0.75, blue: 0.3) : Color(red: 1, green: 0.4, blue: 0.3)
        VStack(spacing: 4) {
            HStack {
                Label(T("exp.danger"), systemImage: "exclamationmark.triangle.fill").font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("\(Int((danger * 100).rounded())) %").font(.system(size: 16, weight: .heavy, design: .rounded)).monospacedDigit()
            }.foregroundStyle(c)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.12))
                    Capsule().fill(c).frame(width: max(6, g.size.width * danger)).animation(.spring(response: 0.6, dampingFraction: 0.7), value: danger)
                }
            }.frame(height: 10)
        }
        .scaleEffect(suspense && bat ? 1.03 : 1)
        .onChange(of: suspense) { _, s in if s { withAnimation(.easeInOut(duration: 0.35).repeatForever(autoreverses: true)) { bat = true } } else { bat = false } }
    }
}

/// le retour à l'immeuble : le butin compté un par un, ou les mains vides
struct RetourVue: View {
    let r: RetourExpedition
    let fin: () -> Void
    @State private var vu = 0
    var body: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .bottom) {
                Image("ville_plan").resizable().scaledToFill().frame(height: 240).clipped()
                    .overlay(LinearGradient(colors: [.black.opacity(0.2), .black.opacity(0.85)], startPoint: .top, endPoint: .bottom))
                Neige(intensite: 0.4, vent: 0.3).frame(height: 240).allowsHitTesting(false)
                Image("v_\(r.qui)_\(r.perdu ? "triste" : "content")").resizable().scaledToFit().frame(height: 200)
                    .offset(x: vu > 0 ? 0 : -180).opacity(vu > 0 ? 1 : 0)
            }.clipShape(RoundedRectangle(cornerRadius: 16))
            Titre(t: r.perdu ? T("exp.retour.vide", T("gens.\(r.qui).nom")) : T("exp.retour", T("gens.\(r.qui).nom")))
            if r.perdu {
                Text(T("exp.retour.blesse")).font(.system(size: 15)).multilineTextAlignment(.center).opacity(0.9)
            } else {
                HStack(spacing: 18) { butin("res_vivres", r.total.v, 1); butin("res_bois", r.total.b, 2); butin("res_metal", r.total.p, 3) }
                ForEach(Array(r.tresors.enumerated()), id: \.offset) { k, z in
                    HStack(spacing: 8) {
                        Image(systemName: Tresor.icone(z)).foregroundStyle(Color(red: 1, green: 0.85, blue: 0.4))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(Tresor.nom(z)).font(.system(size: 15, weight: .bold))
                            Text(Tresor.effet(z)).font(.system(size: 12)).opacity(0.8)
                        }
                        Spacer()
                    }
                    .padding(8).background(RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.32, green: 0.24, blue: 0.08).opacity(0.8)))
                    .opacity(vu >= 4 ? 1 : 0).offset(y: vu >= 4 ? 0 : 12)
                }
                if let s = r.soigne { Text(T("exp.soin", T("gens.\(s).nom"))).font(.system(size: 14)).opacity(0.85) }
            }
            Spacer(minLength: 0)
            BoutonPrincipal(titre: T("suite"), icone: "house.fill") { fin() }.accessibilityIdentifier("bouton_retour_ville")
        }
        .foregroundStyle(.white).padding(16).frame(maxWidth: 560, maxHeight: .infinity, alignment: .top)
        .task {
            let lent = !UserDefaults.standard.bool(forKey: "animationsRapides")
            for k in 1...4 {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { vu = k }
                if k > 1 && !r.perdu { Sons.shared.effet(k == 4 && !r.tresors.isEmpty ? "sfx_tresor" : "sfx_bois_reserve", volume: 0.5) }
                try? await Task.sleep(for: .milliseconds(lent ? 420 : 100))
            }
        }
    }
    func butin(_ i: String, _ n: Int, _ k: Int) -> some View {
        VStack(spacing: 4) {
            Image(i).resizable().scaledToFit().frame(width: 44, height: 44)
            Text("+\(n)").font(.system(size: 20, weight: .bold)).foregroundStyle(n > 0 ? Color(red: 1, green: 0.8, blue: 0.45) : .white.opacity(0.4))
        }
        .scaleEffect(vu >= k + 1 ? 1 : 0.3).opacity(vu >= k + 1 ? 1 : 0)
    }
}


/// le butin d'un pas est réparti dans trois caisses à ouvrir du doigt (une peut être vide)
struct Caisses: View {
    let t: Trouvaille, pas: Int
    @Binding var ouvertes: Set<Int>
    let fin: () -> Void
    /// ce que contient la caisse k : l'ordre tourne à chaque pas
    func contenu(_ k: Int) -> [(String, String)] {
        var lots: [[(String, String)]] = [[], [], []]
        if t.v > 0 { lots[0].append(("res_vivres", "+\(t.v)")) }
        if t.b > 0 { lots[1].append(("res_bois", "+\(t.b)")) }
        if t.p > 0 { lots[2].append(("res_metal", "+\(t.p)")) }
        if let z = t.tresor { lots[lots.firstIndex { $0.isEmpty } ?? 2].append(("", Tresor.nom(z))) }
        return lots[(k + pas) % 3]
    }
    var body: some View {
        GeometryReader { g in
            let places: [CGPoint] = [[CGPoint(x: 0.3, y: 0.78), CGPoint(x: 0.58, y: 0.62), CGPoint(x: 0.84, y: 0.8)],
                                     [CGPoint(x: 0.42, y: 0.8), CGPoint(x: 0.66, y: 0.58), CGPoint(x: 0.86, y: 0.76)]][pas % 2]
            ZStack {
                ForEach(0..<3, id: \.self) { k in
                    let o = ouvertes.contains(k), c = contenu(k)
                    Button {
                        guard !o else { return }
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { _ = ouvertes.insert(k) }
                        Sons.shared.effet(c.isEmpty ? "sfx_tap" : "sfx_trouvaille", volume: 0.8); Gestes.vibre(!c.isEmpty)
                        if ouvertes.count >= 3 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { fin() } }
                    } label: {
                        Image(o ? "res_caisseouverte" : "res_caisse").resizable().scaledToFit().frame(width: g.size.width * 0.24)
                            .shadow(color: .black.opacity(0.7), radius: 5, y: 4)
                            .overlay(alignment: .top) {
                                if o {
                                    VStack(spacing: 1) {
                                        if c.isEmpty { Text(T("exp.vide")).font(.system(size: 12, weight: .bold)).foregroundStyle(.white.opacity(0.75)) }
                                        ForEach(Array(c.enumerated()), id: \.offset) { _, x in
                                            HStack(spacing: 2) {
                                                if x.0.isEmpty { Image(systemName: "sparkles").foregroundStyle(Color(red: 1, green: 0.85, blue: 0.4)) } else { Image(x.0).resizable().scaledToFit().frame(width: 24, height: 24) }
                                                Text(x.1).font(.system(size: x.0.isEmpty ? 11 : 17, weight: .heavy)).foregroundStyle(Color(red: 1, green: 0.88, blue: 0.55)).lineLimit(2).multilineTextAlignment(.center)
                                            }
                                        }
                                    }
                                    .padding(4).background(.black.opacity(0.65), in: RoundedRectangle(cornerRadius: 8))
                                    .offset(y: -34).transition(.scale(scale: 0.3).combined(with: .opacity).combined(with: .offset(y: 30)))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .position(x: places[k].x * g.size.width, y: places[k].y * g.size.height)
                    .accessibilityIdentifier("caisse_\(k)")
                }
            }
        }
    }
}

/// le chemin vers la ville est encombré : deux branches à tirer sur le côté, quatre congères à balayer
struct GesteChemin: View {
    let fin: () -> Void
    @State private var fait = 0
    @State private var partis: Set<Int> = []
    @State private var glisse: [Int: CGSize] = [:]
    var body: some View {
        CadreGeste(titre: T("geste.chemin.titre"), aide: T("geste.chemin.aide"), fait: fait, total: 6) {
            GeometryReader { g in
                let s = g.size
                ZStack {
                    Image("lieu_chemin").resizable().scaledToFill().frame(width: s.width, height: s.height).clipped()
                    // congères (indices 2…5) : on passe le doigt dessus
                    ForEach(2..<6, id: \.self) { k in
                        let p = partis.contains(k)
                        Image("res_neige").resizable().scaledToFit().frame(width: s.width * 0.34)
                            .offset(x: p ? (k % 2 == 0 ? -s.width : s.width) * 0.6 : 0).opacity(p ? 0 : 1)
                            .position(x: s.width * [0.24, 0.52, 0.78, 0.5][k - 2], y: s.height * [0.8, 0.86, 0.8, 0.64][k - 2])
                    }
                    Color.clear.contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                            for k in 2..<6 where !partis.contains(k) {
                                let c = CGPoint(x: s.width * [0.24, 0.52, 0.78, 0.5][k - 2], y: s.height * [0.8, 0.86, 0.8, 0.64][k - 2])
                                if abs(v.location.x - c.x) < s.width * 0.13 && abs(v.location.y - c.y) < s.height * 0.1 { ote(k, "sfx_pelle") }
                            }
                        })
                        .accessibilityIdentifier("chemin_neige")
                    // branches (indices 0 et 1) : on les tire hors du passage
                    ForEach(0..<2, id: \.self) { k in
                        let d = glisse[k] ?? .zero, p = partis.contains(k), sens: CGFloat = k == 0 ? -1 : 1
                        Image("res_branche").resizable().scaledToFit().frame(width: s.width * 0.62)
                            .rotationEffect(.degrees(k == 0 ? -12 : 16)).scaleEffect(x: k == 0 ? 1 : -1, y: 1)
                            .offset(x: p ? sens * s.width : d.width, y: p ? 0 : d.height * 0.3).opacity(p ? 0 : 1)
                            .shadow(color: .black.opacity(0.5), radius: 4, y: 4)
                            .position(x: s.width * (k == 0 ? 0.4 : 0.62), y: s.height * (k == 0 ? 0.5 : 0.7))
                            .gesture(DragGesture(minimumDistance: 4).onChanged { v in if !p { glisse[k] = v.translation } }
                                .onEnded { v in if abs(v.translation.width) > 70 { ote(k, "sfx_latte") } else { withAnimation(.spring()) { glisse[k] = .zero } } })
                            .accessibilityIdentifier("branche_\(k)")
                    }
                }
            }
        }
    }
    func ote(_ k: Int, _ son: String) {
        guard !partis.contains(k) else { return }
        withAnimation(.easeIn(duration: 0.45)) { _ = partis.insert(k) }
        fait += 1; Sons.shared.effet(son, volume: 0.8); Gestes.vibre(true)
        if fait >= 6 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { fin() } }
    }
}
