import SwiftUI
import MoteurImmeuble

/// la ville gelée : choisir qui sort, puis où (risques et stocks restants visibles)
struct VilleVue: View {
    @Environment(Jeu.self) private var jeu
    @Environment(\.dismiss) private var fermer
    @State private var qui: String?
    @State private var enExpedition = false
    @State private var vientDePartir = false
    // positions des 6 lieux sur le plan peint (epicerie, ecole, quincaillerie, pharmacie, chantier, parc)
    private let places: [CGPoint] = [CGPoint(x: 0.27, y: 0.24), CGPoint(x: 0.5, y: 0.86), CGPoint(x: 0.25, y: 0.5), CGPoint(x: 0.76, y: 0.52), CGPoint(x: 0.72, y: 0.2), CGPoint(x: 0.8, y: 0.68)]

    var body: some View {
        ZStack {
            Color(red: 0.08, green: 0.09, blue: 0.11).ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    Titre(t: T("ville.titre")); Spacer()
                    Button { fermer() } label: { Image(systemName: "xmark.circle.fill").font(.title2) }.foregroundStyle(.white.opacity(0.8)).frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("fermer_feuille")
                }
                if jeu.s.tempete { Text(T("ville.tempete")).foregroundStyle(.white) }
                else if jeu.s.sorti { Text(T("ville.deja")).foregroundStyle(.white) }
                else if qui == nil { choisirQui }
                else { plan }
            }
            .padding(16)
            // l'expédition elle-même prend tout l'écran de la feuille, jusqu'au retour
            if enExpedition { ExpeditionVue(nouveau: vientDePartir) { enExpedition = false; fermer() } }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(enExpedition)
        .onAppear { if jeu.x.expedition != nil { enExpedition = true } }
    }

    var choisirQui: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(T("ville.qui")).font(.system(size: 17, weight: .semibold))
            Text(T("ville.coute")).font(.system(size: 13)).opacity(0.75)
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                    ForEach(jeu.presents, id: \.id) { g in
                        let peut = g.coeur >= 2 || g.id == "sofia"
                        Button { qui = g.id } label: {
                            VStack(spacing: 3) {
                                Image("v_\(g.id)_debout").resizable().scaledToFit().frame(height: 86)
                                Text(T("gens.\(g.id).nom")).font(.system(size: 12, weight: .semibold))
                                Coeurs(n: g.coeur)
                                if ["sofia", "karim", "pablo"].contains(g.id) { Text(T("gens.\(g.id).don")).font(.system(size: 9)).opacity(0.7).multilineTextAlignment(.center).lineLimit(3) }
                            }
                            .padding(6).frame(maxWidth: .infinity, minHeight: 150)
                            .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.06)))
                        }
                        .buttonStyle(.plain).disabled(!peut).opacity(peut ? 1 : 0.35)
                        .accessibilityIdentifier("sortie_\(g.id)")
                    }
                }
            }
        }.foregroundStyle(.white)
    }

    var plan: some View {
        VStack(spacing: 8) {
            Text(T("ville.ou")).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
            GeometryReader { g in
                ZStack {
                    Image("ville_plan").resizable().frame(width: g.size.width, height: g.size.height).clipShape(RoundedRectangle(cornerRadius: 14))
                    ForEach(0..<6, id: \.self) { l in
                        let L = LIEUX[l], reste = jeu.s.visites[l]
                        Button {
                            guard let id = qui, jeu.partirEnVille(id, l) else { return }
                            Sons.shared.effet("sfx_pas_neige"); Sons.shared.effet("sfx_trouvaille", volume: 0.8, delai: 0.8); vientDePartir = true; withAnimation { enExpedition = true }
                        } label: {
                            VStack(spacing: 2) {
                                Text(T("lieu.\(L.id)")).font(.system(size: 14, weight: .bold))
                                Text(reste > 0 ? (L.visites > 50 ? "∞" : T("ville.visites", reste)) : T("ville.vide")).font(.system(size: 11))
                                Text(T("ville.danger\(L.risque < 0.12 ? 0 : L.risque < 0.3 ? 1 : 2)")).font(.system(size: 11))
                                Text(gains(L)).font(.system(size: 11, weight: .semibold))
                            }
                            .padding(8).frame(minWidth: 110, minHeight: 44)
                            .background(RoundedRectangle(cornerRadius: 10).fill(.black.opacity(0.72)))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(red: 1, green: 0.75, blue: 0.4).opacity(reste > 0 ? 0.8 : 0.2)))
                        }
                        .buttonStyle(.plain).foregroundStyle(.white).disabled(reste <= 0).opacity(reste > 0 ? 1 : 0.5)
                        .position(x: places[l].x * g.size.width, y: places[l].y * g.size.height)
                        .accessibilityIdentifier("lieu_\(l)")
                    }
                }
            }
            .aspectRatio(1088.0 / 1408.0, contentMode: .fit)
            Button(T("annuler")) { qui = nil }.foregroundStyle(.white.opacity(0.8)).frame(minHeight: 44)
        }
    }

    func gains(_ L: Lieu) -> String {
        var t: [String] = []
        if L.v.1 > 0 { t.append("\(T("res.vivres")) \(L.v.0)–\(L.v.1)") }
        if L.b.1 > 0 { t.append("\(T("res.bois")) \(L.b.0)–\(L.b.1)") }
        if L.p.1 > 0 { t.append("\(T("res.metal")) \(L.p.0)–\(L.p.1)") }
        return t.joined(separator: " · ")
    }

}

struct Coeurs: View {
    let n: Int
    var body: some View {
        HStack(spacing: 1) {
            ForEach(0..<5, id: \.self) { i in Image(systemName: i < n ? "heart.fill" : "heart").font(.system(size: 9)).foregroundStyle(i < n ? Color(red: 1, green: 0.45, blue: 0.4) : .white.opacity(0.3)) }
        }.accessibilityLabel(T("coeurs", n))
    }
}

/// l'atelier : 6 objets, leur coût en métal et leur effet
struct AtelierVue: View {
    @Environment(Jeu.self) private var jeu
    @Environment(\.dismiss) private var fermer
    @State private var calfeutrer = false
    @State private var aFabriquer: IdFabrication?
    var body: some View {
        ZStack {
            Color(red: 0.1, green: 0.08, blue: 0.07).ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    Titre(t: T("atelier.titre")); Spacer()
                    Label(T("atelier.metal", jeu.s.pieces), systemImage: "gearshape.fill").font(.system(size: 15, weight: .bold))
                    Button { fermer() } label: { Image(systemName: "xmark.circle.fill").font(.title2) }.frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("fermer_feuille")
                }.foregroundStyle(.white)
                if calfeutrer {
                    Text(T("atelier.choisirpiece")).foregroundStyle(.white)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                        ForEach(0..<12, id: \.self) { p in
                            let ok = jeu.s.habitable(p) && !jeu.s.calfeutre.contains(p)
                            Button { lancer("calfeutrage", p) } label: {
                                Text(T("piece.\(PIECES[p])")).font(.system(size: 12, weight: .semibold)).multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity, minHeight: 50).background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.08)))
                            }.buttonStyle(.plain).foregroundStyle(.white).disabled(!ok).opacity(ok ? 1 : 0.35)
                        }
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(OBJETS, id: \.id) { o in
                                let fait = !o.multiple && jeu.s.aObjet(o.id)
                                let ok = !fait && jeu.s.pieces >= o.p && jeu.s.act > 0
                                Button {
                                    if o.multiple { calfeutrer = true } else { lancer(o.id, nil) }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image("obj_\(o.id)").resizable().scaledToFit().frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 10))
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(T("obj.\(o.id)")).font(.system(size: 16, weight: .bold))
                                            Text(T("obj.\(o.id).effet")).font(.system(size: 13)).opacity(0.85).multilineTextAlignment(.leading)
                                        }
                                        Spacer()
                                        if fait { Label(T("atelier.fait"), systemImage: "checkmark.seal.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(.green) }
                                        else { Label("\(o.p)", systemImage: "gearshape.fill").font(.system(size: 15, weight: .bold)) }
                                    }
                                    .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.06)))
                                }
                                .buttonStyle(.plain).foregroundStyle(.white).disabled(!ok && !(o.multiple && jeu.s.pieces >= o.p && jeu.s.act > 0)).opacity(ok || fait ? 1 : 0.5)
                                .accessibilityIdentifier("objet_\(o.id)")
                            }
                        }
                    }
                }
            }.padding(16)
            // l'objet s'assemble à la main sur l'établi ; rien n'est dépensé si on renonce
            if let f = aFabriquer {
                GesteFabrication(objet: f.objet) { ok in
                    if ok, jeu.fabriquer(f.objet, f.piece) { aFabriquer = nil; fermer() } else { withAnimation { aFabriquer = nil } }
                }.transition(.opacity).zIndex(5)
            }
        }
    }
    func lancer(_ id: String, _ piece: Int?) {
        guard let o = OBJETS.first(where: { $0.id == id }), jeu.s.act > 0, jeu.s.pieces >= o.p else { return }
        withAnimation { aFabriquer = IdFabrication(objet: id, piece: piece) }
    }
}
struct IdFabrication { let objet: String; let piece: Int? }

/// réconforter un voisin : une fois par jour et par voisin
struct ReconforterVue: View {
    @Environment(Jeu.self) private var jeu
    @Environment(\.dismiss) private var fermer
    var body: some View {
        ZStack {
            Color(red: 0.1, green: 0.08, blue: 0.08).ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    Titre(t: T("reconforter.titre")); Spacer()
                    Button { fermer() } label: { Image(systemName: "xmark.circle.fill").font(.title2) }.frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("fermer_feuille")
                }.foregroundStyle(.white)
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 10) {
                        ForEach(jeu.presents.sorted { $0.coeur < $1.coeur }, id: \.id) { g in
                            let deja = jeu.s.vus.contains(g.id)
                            Button { if jeu.reconforter(g.id) { Sons.shared.effet("sfx_coeur"); fermer() } } label: {
                                VStack(spacing: 3) {
                                    Image("v_\(g.id)_\(g.coeur <= 2 ? "triste" : "debout")").resizable().scaledToFit().frame(height: 90)
                                    Text(T("gens.\(g.id).nom")).font(.system(size: 12, weight: .semibold))
                                    Coeurs(n: g.coeur)
                                    if deja { Text(T("reconforter.deja")).font(.system(size: 9)).opacity(0.7) }
                                }
                                .padding(6).frame(maxWidth: .infinity, minHeight: 140)
                                .background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.06)))
                            }
                            .buttonStyle(.plain).foregroundStyle(.white).disabled(deja || jeu.s.act == 0).opacity(deja ? 0.4 : 1)
                            .accessibilityIdentifier("reconforter_\(g.id)")
                        }
                    }
                }
            }.padding(16)
        }
    }
}
