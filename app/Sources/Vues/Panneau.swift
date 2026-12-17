import SwiftUI
import MoteurImmeuble

/// panneau d'action en bas de l'écran : il ne cache jamais l'immeuble (l'immeuble défile au-dessus)
struct Panneau: View {
    @Environment(Jeu.self) private var jeu
    @Binding var selection: Int?
    @Binding var feuille: JeuVue.Feuille?
    @Binding var aConfirmer: Int?
    @Binding var voisinChoisi: String?
    var ouvrirFiche: (String) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 10) {
            switch jeu.phase {
            case .journee: journee
            case .soir: soir
            default: EmptyView()
            }
            if let m = jeu.message {
                Text(m).font(.system(size: 14, weight: .medium)).foregroundStyle(.white).multilineTextAlignment(.center)
                    .transition(.opacity)
                    .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { withAnimation { jeu.message = nil } } }
            }
        }
        .padding(.horizontal, 12).padding(.top, 12).padding(.bottom, 10)
        .frame(maxWidth: .infinity)
        .background(Bois().ignoresSafeArea(edges: .bottom))
    }

    @ViewBuilder var journee: some View {
        HStack {
            Text(T("phase.journee")).font(.custom("Cinzel-Bold", size: 17, relativeTo: .headline))
            Spacer()
            Points(n: jeu.s.act)
        }.foregroundStyle(.white)
        if let p = selection {
            let etat = jeu.s.demonte[p]
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(T("piece.\(PIECES[p])")).font(.system(size: 16, weight: .bold))
                    Text(etat < 3 ? T("demonter.etape\(etat)") : T("demonter.vide")).font(.system(size: 13)).opacity(0.85)
                }.foregroundStyle(.white)
                // ceux qui vivent là : toucher un portrait ouvre sa fiche (talent, ami, brouille, demande)
                ForEach(jeu.occupants(p), id: \.id) { g in
                    Button { Sons.shared.tap(); ouvrirFiche(g.id) } label: {
                        Image("v_\(g.id)_debout").resizable().scaledToFit().frame(height: 44).padding(.horizontal, 3)
                            .background(RoundedRectangle(cornerRadius: 8).fill(.white.opacity(0.1)))
                            .overlay(alignment: .topTrailing) { Image(systemName: "info.circle.fill").font(.system(size: 11)).foregroundStyle(Color(red: 1, green: 0.8, blue: 0.45)).offset(x: 3, y: -3) }
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("fiche_\(g.id)").accessibilityLabel(T("gens.\(g.id).nom"))
                }
                Spacer()
                BoutonAction(titre: T("act.demonter"), icone: "hammer.fill", actif: etat < 3 && jeu.s.act > 0) { aConfirmer = p }
                    .accessibilityIdentifier("bouton_demonter")
                Button { selection = nil } label: { Image(systemName: "xmark.circle.fill").font(.title2).foregroundStyle(.white.opacity(0.7)).frame(width: 44, height: 44) }
                    .accessibilityIdentifier("bouton_deselection").accessibilityLabel(T("annuler"))
            }
        } else {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                BoutonAction(titre: T("act.demonter"), icone: "hammer.fill", actif: jeu.s.act > 0, aide: true) { jeu.message = T("aide.demonter") }
                    .accessibilityIdentifier("action_demonter")
                if jeu.ouvert("sortir") {
                    BoutonAction(titre: T("act.sortir"), icone: "figure.walk", actif: jeu.s.act > 0 && !jeu.s.sorti && !jeu.s.tempete) { feuille = .ville }
                        .accessibilityIdentifier("action_sortir")
                }
                if jeu.ouvert("fabriquer") {
                    BoutonAction(titre: T("act.fabriquer"), icone: "wrench.and.screwdriver.fill", actif: jeu.s.act > 0) { feuille = .atelier }
                        .accessibilityIdentifier("action_fabriquer")
                }
                if jeu.ouvert("cuisiner") {
                    BoutonAction(titre: T("act.cuisiner"), icone: "fork.knife", actif: jeu.s.act > 0 || min(jeu.x.c.frais, jeu.s.vivres) > 0) { feuille = .cuisine }
                        .accessibilityIdentifier("action_cuisiner")
                }
                if jeu.ouvert("reconforter") {
                    BoutonAction(titre: T("act.reconforter"), icone: "heart.fill", actif: jeu.s.act > 0) { feuille = .reconforter }
                        .accessibilityIdentifier("action_reconforter")
                }
            }
        }
        BoutonPrincipal(titre: T("act.soir"), icone: "sunset.fill") { selection = nil; jeu.passerAuSoir() }
            .accessibilityIdentifier("bouton_soir")
    }

    @ViewBuilder var soir: some View {
        if let v = voisinChoisi {
            HStack(spacing: 10) {
                Text(T("gens.\(v).nom")).font(.system(size: 15, weight: .bold))
                if let a = ami(v), jeu.s.a(a) { Label(T("gens.\(a).nom"), systemImage: "heart.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(red: 0.55, green: 0.9, blue: 0.5)) }
                if let b = brouille(v), jeu.s.a(b) { Label(T("gens.\(b).nom"), systemImage: "bolt.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color(red: 1, green: 0.55, blue: 0.45)) }
            }.foregroundStyle(.white).accessibilityIdentifier("voisin_choisi")
            Text(T("soir.deplacer")).font(.system(size: 12)).foregroundStyle(.white.opacity(0.8))
        } else {
            Text(T("soir.aide")).font(.system(size: 13)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center)
        }
        RationVue()
        HStack(spacing: 8) {
            if !jeu.feuxHier.isEmpty {
                BoutonAction(titre: T("soir.memes"), icone: "arrow.uturn.backward", actif: true) { jeu.memesPoeles() }
                    .accessibilityIdentifier("bouton_memes")
            }
            BoutonPrincipal(titre: T("act.nuit"), icone: "moon.stars.fill") { voisinChoisi = nil; jeu.laisserTomberLaNuit() }
                .accessibilityIdentifier("bouton_nuit")
        }
    }
}

/// les actions restantes, en points (et en texte pour VoiceOver)
struct Points: View {
    let n: Int
    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(i < n ? Color(red: 1, green: 0.75, blue: 0.35) : .white.opacity(0.2)).frame(width: 12, height: 12)
                    .overlay(Circle().stroke(.white.opacity(0.4), lineWidth: 1))
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(T("actions.reste", n))
    }
}

struct BoutonAction: View {
    let titre: String, icone: String
    var actif = true
    var aide = false
    let action: () -> Void
    var body: some View {
        Button { Sons.shared.tap(); action() } label: {
            Label(titre, systemImage: icone).font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.25, green: 0.17, blue: 0.11).opacity(0.92)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.85, green: 0.65, blue: 0.4).opacity(0.6), lineWidth: 1))
        }
        .buttonStyle(.plain).foregroundStyle(.white)
        .disabled(!actif).opacity(actif ? 1 : 0.45)
    }
}

struct BoutonPrincipal: View {
    let titre: String, icone: String
    let action: () -> Void
    var body: some View {
        Button { Sons.shared.tap(); action() } label: {
            Label(titre, systemImage: icone).font(.system(size: 16, weight: .bold))
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 12).fill(LinearGradient(colors: [Color(red: 0.95, green: 0.6, blue: 0.25), Color(red: 0.78, green: 0.36, blue: 0.12)], startPoint: .top, endPoint: .bottom)))
                .shadow(color: .orange.opacity(0.35), radius: 8, y: 2)
        }
        .buttonStyle(.plain).foregroundStyle(.white)
    }
}

/// bandeau de bois sombre, ciré
struct Bois: View {
    var body: some View {
        LinearGradient(colors: [Color(red: 0.2, green: 0.13, blue: 0.09), Color(red: 0.12, green: 0.08, blue: 0.06)], startPoint: .top, endPoint: .bottom)
            .overlay(Rectangle().fill(Color(red: 0.85, green: 0.6, blue: 0.35).opacity(0.5)).frame(height: 1), alignment: .top)
    }
}

/// toute action irréversible affiche son coût AVANT d'être confirmée (partie 3)
struct ConfirmerDemontage: View {
    @Environment(Jeu.self) private var jeu
    let piece: Int
    let fin: (Bool) -> Void
    var body: some View {
        let etat = jeu.s.demonte[piece]
        let gain = (etat < 3 ? REG.gain[etat] : 0) + (jeu.s.a("marius") ? 2 : 0)
        let occupant = GENS.first { $0.piece == piece }.map { T("gens.\($0.id).nom") } ?? ""
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea().onTapGesture { fin(false) }
            VStack(spacing: 14) {
                Text(T("demonter.titre", T("piece.\(PIECES[piece])"))).font(.custom("Cinzel-Bold", size: 20, relativeTo: .title3)).multilineTextAlignment(.center)
                Text(T("demonter.etape\(min(etat, 2))")).font(.system(size: 15, weight: .semibold))
                Text(T("demonter.cout", gain, etat > 0 ? T("demonter.metal") : "", occupant)).font(.system(size: 15)).multilineTextAlignment(.center).opacity(0.9)
                HStack(spacing: 10) {
                    BoutonAction(titre: T("annuler"), icone: "xmark", actif: true) { fin(false) }
                    BoutonPrincipal(titre: T("demonter.confirmer"), icone: "hammer.fill") { fin(true) }.accessibilityIdentifier("confirmer_demonter")
                }
            }
            .foregroundStyle(.white).padding(22)
            .background(RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.1, green: 0.08, blue: 0.07)).shadow(radius: 20))
            .padding(24)
        }
        .transition(.opacity)
    }
}
