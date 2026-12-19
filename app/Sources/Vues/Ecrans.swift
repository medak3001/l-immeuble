import SwiftUI
import MoteurImmeuble

/// l'accueil : l'immeuble la nuit, fenêtres allumées selon la partie en cours (l'effet waouh est ici)
struct AccueilVue: View {
    var partie: Jeu?
    var continuer: () -> Void
    var nouvelHiver: (Mode, String?, String?) -> Void      // mode, atout, défi du jour (clé de date)
    @State private var reglages = false
    @State private var carnet = false
    @State private var defi = false
    @State private var choisirMode = false
    @State private var apparu = false

    var body: some View {
        ZStack {
            Color(red: 0.02, green: 0.06, blue: 0.1).ignoresSafeArea()
            Image("accueil_immeuble").resizable().scaledToFill().ignoresSafeArea()
                .scaleEffect(apparu ? 1.0 : 1.06).animation(.easeOut(duration: 6), value: apparu)
            Neige(intensite: 0.5, vent: 0.2).ignoresSafeArea().allowsHitTesting(false)
            LinearGradient(colors: [.black.opacity(0.55), .clear, .clear, .black.opacity(0.85)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 10) {
                Text(T("app.nom")).font(.custom("Cinzel-Bold", size: 44, relativeTo: .largeTitle)).foregroundStyle(Color(red: 1, green: 0.84, blue: 0.6))
                    .shadow(color: .orange.opacity(0.5), radius: 14)
                Text(T("accueil.accroche")).font(.system(size: 16, weight: .medium)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center)
                Spacer()
                VStack(spacing: 10) {
                    if let p = partie, !p.s.finie {
                        BoutonPrincipal(titre: "\(T("accueil.continuer")) · \(T("haut.jour", p.s.jour))", icone: "play.fill", action: continuer)
                            .accessibilityIdentifier("bouton_continuer")
                    }
                    BoutonAction(titre: T("accueil.nouveau"), icone: "snowflake", actif: true) { choisirMode = true }
                        .accessibilityIdentifier("bouton_nouveau")
                    BoutonAction(titre: T("accueil.defi"), icone: "calendar.badge.clock", actif: true) { defi = true }
                        .accessibilityIdentifier("bouton_defi")
                    HStack(spacing: 10) {
                        BoutonAction(titre: T("accueil.carnet"), icone: "book.closed.fill", actif: true) { carnet = true }
                            .accessibilityIdentifier("bouton_carnet")
                        BoutonAction(titre: T("accueil.reglages"), icone: "gearshape.fill", actif: true) { reglages = true }
                            .accessibilityIdentifier("bouton_reglages")
                    }
                }
                .frame(maxWidth: 420)
            }
            .padding(.horizontal, 24).padding(.top, 40).padding(.bottom, 30)
            if choisirMode { ChoixMode(choisir: { m, a in choisirMode = false; nouvelHiver(m, a, nil) }, annuler: { choisirMode = false }) }
            if defi { DefiDuJour(lancer: { defi = false; nouvelHiver(Boutique.shared.debloque || Jeu.testsDebloques ? .normal : .doux, nil, Carnet.cleDuJour()) }, annuler: { defi = false }) }
        }
        .sheet(isPresented: $reglages) { ReglagesVue() }
        .sheet(isPresented: $carnet) { CarnetVue() }
        .onAppear { apparu = true; Sons.shared.boucle("amb_vent", volume: 0.3) }
    }
}

struct ChoixMode: View {
    let choisir: (Mode, String?) -> Void
    let annuler: () -> Void
    @State private var atout: String?
    private let dispo = Carnet.charger().atouts
    private var premier: Bool { !UserDefaults.standard.bool(forKey: "unHiverJoue") }
    var body: some View {
        Carte(voile: 0.6) {
            Titre(t: T("mode.titre"))
            ForEach(Mode.allCases, id: \.self) { m in
                let ok = m == .doux || Boutique.shared.debloque || Jeu.testsDebloques
                Button { choisir(m, atout) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack { Text(T("mode.\(m.rawValue)")).font(.system(size: 17, weight: .bold)); if m == .doux && premier { Text(T("mode.conseille")).font(.system(size: 12, weight: .semibold)).foregroundStyle(.orange) }; Spacer(); if !ok { Image(systemName: "lock.fill") } }
                        Text(T("mode.\(m.rawValue).aide")).font(.system(size: 13)).opacity(0.8)
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.07)))
                }
                .buttonStyle(.plain).disabled(!ok).opacity(ok ? 1 : 0.5)
                .accessibilityIdentifier("mode_\(m.rawValue)")
            }
            if !dispo.isEmpty {
                Text(T("atout.titre")).font(.system(size: 13, weight: .semibold)).opacity(0.8)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(dispo, id: \.self) { a in
                            Button { atout = atout == a ? nil : a } label: {
                                Text(T("atout.\(a)")).font(.system(size: 13, weight: .semibold)).padding(.horizontal, 12).frame(minHeight: 38)
                                    .background(Capsule().fill(atout == a ? Color(red: 0.85, green: 0.5, blue: 0.2) : .white.opacity(0.08)))
                                    .overlay(Capsule().stroke(.white.opacity(0.3)))
                            }.buttonStyle(.plain).accessibilityIdentifier("atout_\(a)")
                        }
                    }
                }
            }
            Button(T("annuler"), action: annuler).frame(minHeight: 44).opacity(0.8)
        }
    }
}

/// le défi du jour : le même hiver pour tout le monde aujourd'hui (même tirage), à battre
struct DefiDuJour: View {
    let lancer: () -> Void
    let annuler: () -> Void
    var body: some View {
        let c = Carnet.charger(), cle = Carnet.cleDuJour()
        Carte(voile: 0.6) {
            Image(systemName: "calendar.badge.clock").font(.system(size: 30)).foregroundStyle(Color(red: 1, green: 0.7, blue: 0.35))
            Titre(t: T("defi.titre"))
            Text(T("defi.texte")).font(.system(size: 15)).multilineTextAlignment(.center)
            if let s = c.defis[cle] { Label(T("defi.score", s), systemImage: "trophy.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(Color(red: 1, green: 0.82, blue: 0.5)) }
            if c.serie > 0 { Label(T("defi.serie", c.serie), systemImage: "flame.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(.orange) }
            BoutonPrincipal(titre: T(c.defis[cle] == nil ? "defi.go" : "defi.encore"), icone: "snowflake", action: lancer).accessibilityIdentifier("defi_go")
            Button(T("annuler"), action: annuler).frame(minHeight: 44).opacity(0.8)
        }
    }
}

/// la fin : titre, texte, qui est resté, l'immeuble au jour 1 et au jour 30 (image à partager créée sur l'appareil)
struct FinVue: View {
    @Environment(Jeu.self) private var jeu
    @State private var partage: UIImage?
    var body: some View {
        let f = jeu.s.fin
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 14) {
                    Image("fin_\(f.rawValue)").resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14)).frame(maxHeight: 240)
                    Titre(t: T("fin.\(f.rawValue).titre"))
                    Text(T("fin.\(f.rawValue).texte")).font(.system(size: 16)).multilineTextAlignment(.center)
                    if let g = jeu.gains { ScoreFin(g: g) }
                    Text(T("fin.restes")).font(.system(size: 15, weight: .semibold)).opacity(0.8)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(jeu.s.gens, id: \.id) { g in
                            VStack(spacing: 2) {
                                Image("v_\(g.id)_\(g.parti == 0 ? "content" : "valise")").resizable().scaledToFit().frame(height: 64).opacity(g.parti == 0 ? 1 : 0.35)
                                Text(T("gens.\(g.id).nom")).font(.system(size: 10, weight: .semibold))
                            }
                        }
                    }
                    if let img = partage {
                        ShareLink(item: Image(uiImage: img), preview: SharePreview(T("fin.\(f.rawValue).titre"), image: Image(uiImage: img))) {
                            Label(T("fin.partager"), systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 46)
                                .background(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.5)))
                        }
                    }
                    BoutonPrincipal(titre: T("fin.rejouer"), icone: "snowflake") { Jeu.effacer(); NotificationCenter.default.post(name: .retourAccueil, object: nil) }
                        .accessibilityIdentifier("bouton_rejouer")
                }
                .foregroundStyle(.white).padding(22).frame(maxWidth: 560)
            }
        }
        .task { if jeu.gains == nil { jeu.inscrireAuCarnet(); if jeu.gains == nil { jeu.gains = GainsCarnet(score: score(jeu.s, jeu.x), etoiles: etoiles(jeu.s), flocons: 0, record: false, finNouvelle: false, atouts: []) } }; if partage == nil { partage = ImagePartage.creer(jeu: jeu) } }
    }
}

extension Notification.Name { static let retourAccueil = Notification.Name("retourAccueil") }

/// l'image à partager : l'immeuble au jour 30 avec le titre de la fin, générée sur l'appareil
@MainActor enum ImagePartage {
    /// dessinée à la main (UIKit) une seule fois : pas de vue animée dans un ImageRenderer (blocage constaté le 16/12)
    static func creer(jeu: Jeu) -> UIImage? {
        guard let coque = UIImage(named: "coque_soir") else { return nil }
        let W: CGFloat = 1080, imH = W * coque.size.height / coque.size.width, H = imH + 260
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: W, height: H), format: fmt).image { ctx in
            UIColor(red: 0.03, green: 0.08, blue: 0.12, alpha: 1).setFill(); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
            coque.draw(in: CGRect(x: 0, y: 150, width: W, height: imH))
            let par = NSMutableParagraphStyle(); par.alignment = .center
            let titre = T("fin.\(jeu.s.fin.rawValue).titre")
            (titre as NSString).draw(in: CGRect(x: 40, y: 50, width: W - 80, height: 90), withAttributes: [
                .font: UIFont(name: "Cinzel-Bold", size: 56) ?? UIFont.boldSystemFont(ofSize: 52),
                .foregroundColor: UIColor(red: 1, green: 0.84, blue: 0.6, alpha: 1), .paragraphStyle: par])
            let bas = T("app.nom") + " · " + T("haut.voisins", jeu.s.presents.count)
            (bas as NSString).draw(in: CGRect(x: 40, y: H - 90, width: W - 80, height: 60), withAttributes: [
                .font: UIFont.systemFont(ofSize: 36, weight: .semibold), .foregroundColor: UIColor.white, .paragraphStyle: par])
        }
    }
}

/// l'écran d'achat : après le bilan de la nuit 10, partie conservée, sans compte à rebours ; prix lu dans StoreKit
struct AchatVue: View {
    var depuisJeu = false
    @Environment(Jeu.self) private var jeu
    @State private var boutique = Boutique.shared
    var body: some View {
        Carte(voile: 0.7) {
            Image("achat_immeuble").resizable().scaledToFit().frame(maxHeight: 200).clipShape(RoundedRectangle(cornerRadius: 12))
            Titre(t: T("achat.titre"))
            Text(T("achat.texte")).font(.system(size: 15)).multilineTextAlignment(.center)
            BoutonPrincipal(titre: T("achat.bouton") + (boutique.prix.map { " · \($0)" } ?? ""), icone: "lock.open.fill") {
                Task { await boutique.acheter(); if boutique.debloque { jeu.apresAchat() } }
            }.disabled(boutique.enCours).accessibilityIdentifier("bouton_acheter")
            Button(T("achat.restaurer")) { Task { await boutique.restaurer(); if boutique.debloque { jeu.apresAchat() } } }
                .frame(minHeight: 44).accessibilityIdentifier("bouton_restaurer")
            Button(T("achat.plustard")) { NotificationCenter.default.post(name: .retourAccueil, object: nil) }
                .frame(minHeight: 44).opacity(0.75)
        }
    }
}

/// réglages : langue, sons, difficulté, vitesse des animations, achat, restaurer
struct ReglagesVue: View {
    @Environment(\.dismiss) private var fermer
    @AppStorage("langueJeu") private var langue = Langue.courante.rawValue
    @AppStorage("sonsCoupes") private var sonsCoupes = false
    @AppStorage("animationsRapides") private var rapides = false
    @AppStorage("sansChrono") private var sansChrono = false
    @AppStorage("gestesAuto") private var gestesAuto = false
    @State private var boutique = Boutique.shared
    var body: some View {
        NavigationStack {
            Form {
                Picker(T("reglages.langue"), selection: $langue) { ForEach(Langue.allCases) { Text($0.nom).tag($0.rawValue) } }
                    .accessibilityIdentifier("reglage_langue")
                Toggle(T("reglages.sons"), isOn: Binding(get: { !sonsCoupes }, set: { sonsCoupes = !$0; if sonsCoupes { Sons.shared.toutCouper() } }))
                Toggle(T("reglages.vitesse"), isOn: $rapides)
                Toggle(T("reglages.chrono"), isOn: $sansChrono)
                Toggle(T("reglages.gestes"), isOn: $gestesAuto)
                if !Boutique.gratuit { Section {
                    if boutique.debloque { Label(T("achat.fait"), systemImage: "checkmark.seal.fill") }
                    else { Button(T("achat.bouton") + (boutique.prix.map { " · \($0)" } ?? "")) { Task { await boutique.acheter() } } }
                    Button(T("achat.restaurer")) { Task { await boutique.restaurer() } }
                } }
            }
            .navigationTitle(T("reglages.titre"))
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("OK") { fermer() } } }
        }
    }
}


/// le score de l'hiver : étoiles qui tombent une à une, flocons gagnés, ce qui vient de se débloquer
struct ScoreFin: View {
    let g: GainsCarnet
    @State private var vu = 0
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < g.etoiles ? "star.fill" : "star").font(.system(size: 34))
                        .foregroundStyle(i < g.etoiles ? Color(red: 1, green: 0.82, blue: 0.3) : .white.opacity(0.25))
                        .scaleEffect(vu > i ? 1 : 0.1).opacity(vu > i ? 1 : 0).shadow(color: i < g.etoiles ? .orange : .clear, radius: 8)
                }
            }
            Text(T("fin.score", g.score)).font(.system(size: 26, weight: .heavy, design: .rounded)).monospacedDigit().accessibilityIdentifier("fin_score")
            if g.record { Label(T("fin.record"), systemImage: "trophy.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(Color(red: 1, green: 0.82, blue: 0.5)) }
            if g.flocons > 0 { Label(T("fin.flocons", g.flocons), systemImage: "snowflake").font(.system(size: 15, weight: .semibold)).foregroundStyle(Color(red: 0.7, green: 0.85, blue: 1)) }
            if g.finNouvelle { Label(T("fin.nouvelle"), systemImage: "sparkles").font(.system(size: 13, weight: .semibold)) }
            ForEach(g.atouts, id: \.self) { a in
                Label(T("fin.atout", T("atout.\(a)")), systemImage: "lock.open.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(.green)
            }
        }
        .padding(12).frame(maxWidth: .infinity).background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.07)))
        .task {
            for i in 1...3 {
                try? await Task.sleep(for: .milliseconds(450))
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { vu = i }
                if i <= g.etoiles { Sons.shared.effet("sfx_etoile", volume: 0.7) }
            }
        }
    }
}

/// le carnet : ce qui reste d'un hiver à l'autre
struct CarnetVue: View {
    @Environment(\.dismiss) private var fermer
    private let c = Carnet.charger()
    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.09).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack { Titre(t: T("carnet.titre")); Spacer(); Button { fermer() } label: { Image(systemName: "xmark.circle.fill").font(.title2) }.frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("fermer_feuille") }
                    // flocons et prochain atout
                    VStack(alignment: .leading, spacing: 6) {
                        Label(T("carnet.flocons", c.flocons), systemImage: "snowflake").font(.system(size: 18, weight: .bold)).foregroundStyle(Color(red: 0.7, green: 0.85, blue: 1))
                        Text(T("carnet.flocons.aide")).font(.system(size: 12)).opacity(0.7)
                        if let p = c.prochain {
                            ProgressView(value: Double(c.flocons), total: Double(p.1)).tint(Color(red: 0.7, green: 0.85, blue: 1))
                            Text(T("carnet.prochain", T("atout.\(p.0)"), p.1 - c.flocons)).font(.system(size: 13, weight: .semibold))
                        }
                        ForEach(Carnet.seuils, id: \.0) { a in
                            let ok = c.flocons >= a.1
                            Label("\(T("atout.\(a.0)")) · \(a.1)", systemImage: ok ? "lock.open.fill" : "lock.fill").font(.system(size: 13)).foregroundStyle(ok ? .green : .white.opacity(0.45))
                        }
                    }.bloc()
                    // records
                    VStack(alignment: .leading, spacing: 6) {
                        Text(T("carnet.records", c.hivers)).font(.system(size: 15, weight: .bold))
                        ForEach(Mode.allCases, id: \.self) { m in
                            HStack {
                                Text(T("mode.\(m.rawValue)")).font(.system(size: 14, weight: .semibold)).frame(width: 110, alignment: .leading)
                                ForEach(0..<3, id: \.self) { i in Image(systemName: i < (c.etoiles[m.rawValue] ?? 0) ? "star.fill" : "star").font(.system(size: 13)).foregroundStyle(Color(red: 1, green: 0.82, blue: 0.3)) }
                                Spacer()
                                Text(c.meilleur[m.rawValue].map { "\($0)" } ?? "—").font(.system(size: 15, weight: .bold, design: .rounded)).monospacedDigit()
                            }
                        }
                        if c.serie > 0 { Label(T("defi.serie", c.serie), systemImage: "flame.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(.orange) }
                    }.bloc()
                    // fins
                    VStack(alignment: .leading, spacing: 6) {
                        Text(T("carnet.fins", c.fins.count, 5)).font(.system(size: 15, weight: .bold))
                        ForEach(["printemps", "carcasse", "fidele", "murs", "vide"], id: \.self) { f in
                            let vu = c.fins.contains(f)
                            Label(vu ? T("fin.\(f).titre") : "? ? ?", systemImage: vu ? "checkmark.seal.fill" : "questionmark.circle").font(.system(size: 14)).foregroundStyle(vu ? .white : .white.opacity(0.4))
                        }
                    }.bloc()
                    // souvenirs des voisins
                    VStack(alignment: .leading, spacing: 6) {
                        Text(T("carnet.souvenirs", c.souvenirs.count, 12)).font(.system(size: 15, weight: .bold))
                        Text(T("carnet.souvenirs.aide")).font(.system(size: 12)).opacity(0.7)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 6) {
                            ForEach(GENS.map(\.id), id: \.self) { id in
                                let ok = c.souvenirs.contains(id)
                                Image("v_\(id)_content").resizable().scaledToFit().frame(height: 56).saturation(ok ? 1 : 0).opacity(ok ? 1 : 0.25)
                                    .accessibilityLabel(T("gens.\(id).nom"))
                            }
                        }
                    }.bloc()
                    // objets trouvés en ville
                    VStack(alignment: .leading, spacing: 6) {
                        Text(T("carnet.curios", c.curios.count, 12)).font(.system(size: 15, weight: .bold))
                        ForEach(LIEUX, id: \.id) { L in
                            HStack {
                                Text(T("lieu.\(L.id)")).font(.system(size: 13, weight: .semibold)).frame(width: 110, alignment: .leading)
                                ForEach(0..<2, id: \.self) { k in
                                    let z = "curio_\(L.id)_\(k)", ok = c.curios.contains(z)
                                    Text(ok ? T("tresor.\(z)") : "?").font(.system(size: 12)).padding(.horizontal, 8).padding(.vertical, 4)
                                        .background(Capsule().fill(ok ? Color(red: 0.32, green: 0.24, blue: 0.08) : .white.opacity(0.06))).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    }.bloc()
                }
                .foregroundStyle(.white).padding(18)
            }
        }
    }
}
private extension View {
    func bloc() -> some View { self.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.06))) }
}
