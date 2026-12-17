import SwiftUI
import MoteurImmeuble

/// l'accueil : l'immeuble la nuit, fenêtres allumées selon la partie en cours (l'effet waouh est ici)
struct AccueilVue: View {
    var partie: Jeu?
    var continuer: () -> Void
    var nouvelHiver: (Mode) -> Void
    @State private var reglages = false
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
                    BoutonAction(titre: T("accueil.reglages"), icone: "gearshape.fill", actif: true) { reglages = true }
                        .accessibilityIdentifier("bouton_reglages")
                }
                .frame(maxWidth: 420)
            }
            .padding(.horizontal, 24).padding(.top, 40).padding(.bottom, 30)
            if choisirMode { ChoixMode(choisir: { m in choisirMode = false; nouvelHiver(m) }, annuler: { choisirMode = false }) }
        }
        .sheet(isPresented: $reglages) { ReglagesVue() }
        .onAppear { apparu = true; Sons.shared.boucle("amb_vent", volume: 0.3) }
    }
}

struct ChoixMode: View {
    let choisir: (Mode) -> Void
    let annuler: () -> Void
    private var premier: Bool { !UserDefaults.standard.bool(forKey: "unHiverJoue") }
    var body: some View {
        Carte(voile: 0.6) {
            Titre(t: T("mode.titre"))
            ForEach(Mode.allCases, id: \.self) { m in
                let ok = m == .doux || Boutique.shared.debloque || Jeu.testsDebloques
                Button { choisir(m) } label: {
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
        .task { if partage == nil { partage = ImagePartage.creer(jeu: jeu) } }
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
    @State private var boutique = Boutique.shared
    var body: some View {
        NavigationStack {
            Form {
                Picker(T("reglages.langue"), selection: $langue) { ForEach(Langue.allCases) { Text($0.nom).tag($0.rawValue) } }
                    .accessibilityIdentifier("reglage_langue")
                Toggle(T("reglages.sons"), isOn: Binding(get: { !sonsCoupes }, set: { sonsCoupes = !$0; if sonsCoupes { Sons.shared.toutCouper() } }))
                Toggle(T("reglages.vitesse"), isOn: $rapides)
                Section {
                    if boutique.debloque { Label(T("achat.fait"), systemImage: "checkmark.seal.fill") }
                    else { Button(T("achat.bouton") + (boutique.prix.map { " · \($0)" } ?? "")) { Task { await boutique.acheter() } } }
                    Button(T("achat.restaurer")) { Task { await boutique.restaurer() } }
                }
            }
            .navigationTitle(T("reglages.titre"))
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("OK") { fermer() } } }
        }
    }
}
