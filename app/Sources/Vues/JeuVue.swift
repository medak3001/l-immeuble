import SwiftUI
import MoteurImmeuble

/// l'écran de jeu : le but toujours visible en haut, l'immeuble au centre, le panneau d'action en bas
struct JeuVue: View {
    @Environment(Jeu.self) private var jeu
    var accueil: () -> Void
    @State private var selection: Int?
    @State private var feuille: Feuille?
    @State private var voisinChoisi: String?
    @State private var aConfirmer: Int?
    @State private var fiche: IdVoisin?
    @State private var gesteDemontage: Int?

    enum Feuille: String, Identifiable { case ville, atelier, reconforter, cuisine; var id: String { rawValue } }

    var moment: Moment {
        if jeu.s.tempete { return .tempete }
        return jeu.phase == .soir || jeu.phase == .bilan || jeu.phase == .nuit ? .soir : .jour
    }

    var body: some View {
        ZStack {
            Fond(moment: moment)
            VStack(spacing: 0) {
                BarreHaut(accueil: accueil)
                PuceDemande { fiche = IdVoisin(id: $0) }
                ScrollViewReader { lecteur in
                    ScrollView(.vertical, showsIndicators: false) {
                        ImmeubleVue(moment: moment, selection: selection,
                                    surbrillance: jeu.phase == .soir ? Set((0..<12).filter { jeu.s.habitable($0) }) : [],
                                    toucherPiece: toucherPiece, toucherVoisin: toucherVoisin, voisinChoisi: voisinChoisi)
                            .padding(.horizontal, 6)
                            .id("immeuble")
                        if jeu.phase == .soir { Temperatures().padding(.horizontal, 10) }
                        Color.clear.frame(height: 8)
                    }
                }
                Panneau(selection: $selection, feuille: $feuille, aConfirmer: $aConfirmer, voisinChoisi: $voisinChoisi, ouvrirFiche: { fiche = IdVoisin(id: $0) })
            }
            if let p = aConfirmer { ConfirmerDemontage(piece: p) { ok in aConfirmer = nil; if ok { withAnimation { gesteDemontage = p } } } }
            // le démontage se fait au doigt ; il n'est appliqué que si le geste est mené au bout
            if let p = gesteDemontage { GesteDemontage(piece: p) { ok in if ok { jeu.demonter(p) }; withAnimation { gesteDemontage = nil } }.transition(.opacity).zIndex(5) }
            Superpositions()
            if jeu.phase == .nuit { NuitVue().transition(.opacity) }
            if let c = jeu.cinematique { CinematiqueTempete(longue: c == .longue) { withAnimation(.easeInOut(duration: 0.6)) { jeu.cinematique = nil } }.transition(.opacity).zIndex(20) }
        }
        .animation(.easeInOut(duration: 0.4), value: jeu.x.demande)
        .sheet(item: $fiche) { FicheVoisin(id: $0.id) }
        .sheet(item: $feuille) { f in
            switch f {
            case .ville: VilleVue()
            case .atelier: AtelierVue()
            case .reconforter: ReconforterVue()
            case .cuisine: CuisineVue()
            }
        }
        .onChange(of: jeu.phase) { _, ph in
            if ph == .soir && jeu.s.a("lila") && jeu.s.jour % 3 == 0 { Sons.shared.violoncelle(jeu.s.jour) }
            if ph == .matin { Sons.shared.effet("sfx_matin", volume: 0.5) }
            Sons.shared.ambiance(vide: Double(jeu.s.demonte.reduce(0, +)) / 36, feux: jeu.s.feux.count, tempete: jeu.s.tempete, soir: jeu.phase == .soir || jeu.phase == .nuit) }
        .onAppear { if jeu.x.expedition != nil { feuille = .ville }; Sons.shared.ambiance(vide: Double(jeu.s.demonte.reduce(0, +)) / 36, feux: jeu.s.feux.count, tempete: jeu.s.tempete, soir: jeu.phase == .soir || jeu.phase == .nuit) }
    }

    private func toucherPiece(_ p: Int) {
        Sons.shared.tap()
        switch jeu.phase {
        case .journee: selection = selection == p ? nil : p
        case .soir:
            if let v = voisinChoisi {
                if !jeu.deplacer(v, p) { jeu.message = jeu.s.habitable(p) ? T("soir.plein") : T("piece.inhabitable") }
                voisinChoisi = nil
            } else { jeu.basculerFeu(p) }
        default: break
        }
    }
    private func toucherVoisin(_ id: String) {
        // le jour, toucher un voisin choisit sa pièce (sa fiche s'ouvre depuis le panneau)
        if jeu.phase == .journee { if let p = jeu.s.gens.first(where: { $0.id == id })?.piece { toucherPiece(p) }; return }
        guard jeu.phase == .soir else { return }
        // un voisin est déjà choisi et on touche quelqu'un d'autre : on l'installe dans la pièce de celui-ci
        if let v = voisinChoisi, v != id, let cible = jeu.s.gens.first(where: { $0.id == id })?.piece { toucherPiece(cible); return }
        voisinChoisi = voisinChoisi == id ? nil : id
    }
}

/// fond derrière l'immeuble, selon le moment
struct Fond: View {
    var moment: Moment
    var body: some View {
        LinearGradient(colors: moment == .jour ? [Color(red: 0.62, green: 0.68, blue: 0.74), Color(red: 0.84, green: 0.86, blue: 0.88)]
                               : moment == .soir ? [Color(red: 0.03, green: 0.1, blue: 0.16), Color(red: 0.06, green: 0.16, blue: 0.22)]
                               : [Color(red: 0.36, green: 0.4, blue: 0.45), Color(red: 0.58, green: 0.62, blue: 0.66)],
                       startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            .animation(.easeInOut(duration: 1.5), value: moment == .jour)
    }
}

/// en haut, en permanence : le jour, les voisins, les réserves (partie 2 : le but est visible tout le temps)
struct BarreHaut: View {
    @Environment(Jeu.self) private var jeu
    var accueil: () -> Void
    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Button(action: accueil) {
                    Label(T("bouton.accueil"), systemImage: "house.fill").font(.system(size: 14, weight: .semibold)).labelStyle(.titleAndIcon)
                        .padding(.horizontal, 10).frame(minHeight: 44)
                }.buttonStyle(.plain).foregroundStyle(.white).accessibilityIdentifier("bouton_accueil")
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(T("haut.jour", min(jeu.s.jour, 30))).font(.custom("Cinzel-Bold", size: 18, relativeTo: .headline)).accessibilityIdentifier("jour")
                    Text(T("haut.voisins", jeu.s.presents.count)).font(.system(size: 14, weight: .semibold)).accessibilityIdentifier("voisins")
                }.foregroundStyle(.white)
            }
            HStack(spacing: 8) {
                Reserve(icone: "res_bois", nom: T("res.bois"), valeur: jeu.s.bois)
                Reserve(icone: "res_vivres", nom: T("res.vivres"), valeur: jeu.s.vivres, frais: min(jeu.x.c.frais, jeu.s.vivres))
                Reserve(icone: "res_metal", nom: T("res.metal"), valeur: jeu.s.pieces)
                Spacer(minLength: 4)
                Meteo()
            }
        }
        .padding(.horizontal, 12).padding(.top, 4).padding(.bottom, 8)
        .background(LinearGradient(colors: [.black.opacity(0.65), .black.opacity(0.25)], startPoint: .top, endPoint: .bottom).ignoresSafeArea(edges: .top))
    }
}

struct Reserve: View {
    let icone: String, nom: String, valeur: Int
    var frais: Int? = nil
    @State private var pulse = false
    @State private var deltas: [Delta] = []
    var body: some View {
        HStack(spacing: 4) {
            Image(icone).resizable().scaledToFit().frame(width: 24, height: 24)
            Text("\(valeur)").font(.system(size: 17, weight: .bold, design: .rounded)).monospacedDigit().contentTransition(.numericText())
            // la part de frais dans les vivres : elle se perd si on ne la mange pas ou si on ne la met pas en bocaux
            if let f = frais, f > 0 {
                HStack(spacing: 1) { Image(systemName: "leaf.fill").font(.system(size: 9)); Text("\(f)").font(.system(size: 12, weight: .bold, design: .rounded)).monospacedDigit().contentTransition(.numericText()) }
                    .foregroundStyle(Color(red: 0.6, green: 0.95, blue: 0.55)).transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(.ultraThinMaterial, in: Capsule())
        .scaleEffect(pulse ? 1.15 : 1)
        .foregroundStyle(.white)
        .overlay { ZStack { ForEach(deltas) { DeltaVolant(n: $0.n) } } }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: frais)
        .accessibilityElement(children: .ignore).accessibilityLabel("\(nom) \(valeur)")
        .onChange(of: valeur) { o, n in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) { pulse = true }; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { withAnimation { pulse = false } }
            let d = Delta(n: n - o); deltas.append(d); DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { deltas.removeAll { $0.id == d.id } }
        }
    }
}

struct Meteo: View {
    @Environment(Jeu.self) private var jeu
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: jeu.s.tempete ? "wind.snow" : "snowflake")
            Text("−\(jeu.s.froid * 2)°").monospacedDigit()
        }
        .font(.system(size: 14, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
        .accessibilityLabel(T("meteo.titre", jeu.s.froid))
    }
}

/// le soir : la température de chaque pièce, en direct, avec le chiffre ET une couleur (jamais la couleur seule)
struct Temperatures: View {
    @Environment(Jeu.self) private var jeu
    var body: some View {
        let braises = braisesCeSoir(jeu.s, jeu.x)
        HStack(spacing: 10) {
            Label(T("soir.cout", jeu.s.coutFeu), systemImage: "flame.fill")
            if braises > 0 { Label(T("soir.braises", braises), systemImage: "sparkles").foregroundStyle(Color(red: 1, green: 0.7, blue: 0.4)).accessibilityIdentifier("soir_braises") }
            Label(T("soir.soupe", coutRation(jeu.s, rationServie(jeu.s, jeu.x))), systemImage: "fork.knife")
        }
        .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
        .padding(.vertical, 6)
    }
}
