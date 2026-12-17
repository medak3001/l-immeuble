import SwiftUI
import MoteurImmeuble

/// les moments racontés par-dessus l'immeuble : ouverture, matin, pillards, événement, bilan de nuit, achat, fin
struct Superpositions: View {
    @Environment(Jeu.self) private var jeu
    var body: some View {
        Group {
            switch jeu.phase {
            case .ouverture: Ouverture()
            case .matin: Matin()
            case .pillards: Pillards()
            case .evenement: EvenementVue()
            case .bilan: BilanVue()
            case .achat: AchatVue(depuisJeu: true)
            case .fin: FinVue()
            case .journee: GuideVue(cle: "journee")
            case .soir: GuideVue(cle: "soir")
            default: EmptyView()
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.97)))
        .animation(.easeInOut(duration: 0.35), value: jeu.phase)
    }
}

/// carte sur fond voilé, au style du jeu
struct Carte<Contenu: View>: View {
    var voile = 0.55
    @ViewBuilder var contenu: Contenu
    var body: some View {
        ZStack {
            Color.black.opacity(voile).ignoresSafeArea()
            VStack(spacing: 14) { contenu }
                .foregroundStyle(.white)
                .padding(22)
                .frame(maxWidth: min(520, UIScreen.main.bounds.width - 40))
                .background(RoundedRectangle(cornerRadius: 20).fill(Color(red: 0.09, green: 0.08, blue: 0.08).opacity(0.96))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(red: 0.85, green: 0.62, blue: 0.38).opacity(0.45), lineWidth: 1)))
                .shadow(color: .black.opacity(0.6), radius: 24)
                .padding(20)
        }
    }
}

struct Titre: View {
    let t: String
    var body: some View { Text(t).font(.custom("Cinzel-Bold", size: 22, relativeTo: .title2)).multilineTextAlignment(.center).foregroundStyle(Color(red: 1, green: 0.82, blue: 0.55)) }
}

/// la phrase d'ouverture : le but en une phrase (partie 2)
struct Ouverture: View {
    @Environment(Jeu.self) private var jeu
    @State private var vu = false
    var body: some View {
        Carte(voile: 0.35) {
            Image("ouverture_voisins").resizable().scaledToFit().frame(maxHeight: 180).clipShape(RoundedRectangle(cornerRadius: 12))
            Titre(t: T("ouverture"))
            Text(T("ouverture.sous")).font(.system(size: 15)).multilineTextAlignment(.center).opacity(0.85)
            BoutonPrincipal(titre: T("ouverture.go"), icone: "flame.fill") { jeu.commencerJour() }.accessibilityIdentifier("bouton_commencer")
        }
    }
}

/// le matin : la météo, la menace annoncée, puis on enchaîne
struct Matin: View {
    @Environment(Jeu.self) private var jeu
    var body: some View {
        Carte(voile: 0.25) {
            Text(T("phase.matin")).font(.system(size: 14, weight: .semibold)).opacity(0.7)
            Titre(t: T("haut.jour", jeu.s.jour))
            HStack(spacing: 8) {
                Image(systemName: jeu.s.tempete ? "wind.snow" : "snowflake").font(.title2)
                Text(jeu.s.tempete ? T("tempete.encours") : T("meteo.titre", jeu.s.froid)).font(.system(size: 15, weight: .medium))
            }
            ForEach(Array(jeu.s.annonce.enumerated()), id: \.offset) { _, m in
                let d = m.j - jeu.s.jour
                Label(d == 1 ? T("menace.\(m.t).demain") : T("menace.\(m.t).dans", d), systemImage: m.t == "tempete" ? "cloud.snow.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(Color(red: 1, green: 0.7, blue: 0.45))
            }
            if let d = jeu.demandeDuMatin {
                HStack(spacing: 10) {
                    Image("v_\(d.qui)_debout").resizable().scaledToFit().frame(height: 80)
                    VStack(alignment: .leading, spacing: 3) {
                        Label(T("dem.nouvelle"), systemImage: "envelope.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(Color(red: 0.6, green: 0.75, blue: 1))
                        Text(Demandes.texte(d, jour: jeu.s.jour)).font(.system(size: 15, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
                        Text(T("dem.recompense", Demandes.cadeau(CADEAUX[d.qui] ?? Cadeau()))).font(.system(size: 12)).opacity(0.8).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.1, green: 0.14, blue: 0.24)))
                .accessibilityIdentifier("demande_matin")
            }
            if jeu.s.aObjet("pieges") { Label(T("matin.pieges"), systemImage: "bird.fill").font(.system(size: 14)).opacity(0.85) }
            BoutonPrincipal(titre: T("matin.go"), icone: "sun.horizon.fill") { jeu.apresMatin() }.accessibilityIdentifier("bouton_matin")
        }
    }
}

/// des silhouettes au portail : aucun combat, aucune arme (partie 5)
struct Pillards: View {
    @Environment(Jeu.self) private var jeu
    @State private var resultat: String?
    var body: some View {
        Carte {
            Image("pillards_portail").resizable().scaledToFit().frame(maxHeight: 190).clipShape(RoundedRectangle(cornerRadius: 12))
            Titre(t: T("pillards.titre"))
            if let r = resultat {
                Text(r).font(.system(size: 15)).multilineTextAlignment(.center)
                BoutonPrincipal(titre: T("suite"), icone: "chevron.right") { resultat = nil; jeu.phase = jeu.s.evenement != nil ? .evenement : .journee; jeu.enregistrer() }.accessibilityIdentifier("bouton_suite")
            } else if jeu.s.aObjet("barricade") {
                Text(T("pillards.barricade")).font(.system(size: 15)).multilineTextAlignment(.center)
                BoutonPrincipal(titre: T("suite"), icone: "chevron.right") { _ = jeu.repondrePillards(.refuser) }.accessibilityIdentifier("bouton_suite")
            } else {
                Text(T("pillards.texte", jeu.s.mode.don)).font(.system(size: 15)).multilineTextAlignment(.center)
                BoutonAction(titre: T("pillards.donner", jeu.s.mode.don), icone: "shippingbox.fill", actif: true) {
                    let r = jeu.repondrePillards(.donner); Sons.shared.effet("sfx_portail")
                    jeu.message = T("pillards.donne", r.v, r.b)
                }.accessibilityIdentifier("pillards_donner")
                BoutonAction(titre: T("pillards.refuser"), icone: "hand.raised.fill", actif: true) {
                    let r = jeu.repondrePillards(.refuser); Sons.shared.effet("sfx_coups_portail")
                    jeu.message = T("pillards.refuse", r.touches.map { T("gens.\($0).nom") }.joined(separator: ", "))
                }.accessibilityIdentifier("pillards_refuser")
            }
        }
    }
}

/// un événement, deux choix : l'effet est écrit sur chaque bouton (partie 4)
struct EvenementVue: View {
    @Environment(Jeu.self) private var jeu
    var body: some View {
        if let e = jeu.s.evenement {
            Carte {
                Image("evt_\(e.id)").resizable().scaledToFill().frame(height: 170).frame(maxWidth: .infinity).clipped().clipShape(RoundedRectangle(cornerRadius: 12))
                Text(T("evenement.titre")).font(.system(size: 13, weight: .semibold)).opacity(0.7)
                Titre(t: T("evt.\(e.id).titre"))
                Text(T("evt.\(e.id).texte")).font(.system(size: 15)).multilineTextAlignment(.center)
                ForEach(0..<2, id: \.self) { k in
                    let ok = jeu.s.possible(k)
                    Button { Sons.shared.tap(); jeu.choisir(k) } label: {
                        VStack(spacing: 3) {
                            Text(T("evt.\(e.id).\(k)")).font(.system(size: 16, weight: .bold))
                            Text(Effets.texte(e.choix[k])).font(.system(size: 13)).opacity(0.85)
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.25, green: 0.17, blue: 0.11)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.85, green: 0.65, blue: 0.4).opacity(0.6)))
                    }
                    .buttonStyle(.plain).disabled(!ok).opacity(ok ? 1 : 0.4)
                    .accessibilityIdentifier("choix_\(k)")
                }
                if !jeu.s.possible(0) && !jeu.s.possible(1) {
                    Text(T("evt.rien.aide")).font(.system(size: 13)).opacity(0.75).multilineTextAlignment(.center)
                    Button { Sons.shared.tap(); jeu.laisserPasser() } label: {
                        Text(T("evt.rien")).font(.system(size: 16, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 50)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.5)))
                    }
                    .buttonStyle(.plain).accessibilityIdentifier("choix_rien")
                }
            }
        }
    }
}

enum Effets {
    static func texte(_ e: Effet) -> String {
        var t: [String] = []
        if e.b != 0 { t.append(T("eff.b", e.b)) }
        if e.v != 0 { t.append(T("eff.v", e.v)) }
        if e.c != 0 { t.append(T("eff.c", e.c)) }
        if e.u != 0 { t.append(T("eff.u", e.u)) }
        if e.a != 0 { t.append(T("eff.a", e.a)) }
        if e.f != 0 { t.append(T("eff.f", e.f)) }
        if e.d != 0 { t.append(T("eff.d")) }
        return t.isEmpty ? T("eff.rien") : t.joined(separator: " · ")
    }
}

/// le bilan de nuit : une phrase, les cœurs gagnés et perdus, lisible en moins de 5 secondes
struct BilanVue: View {
    @Environment(Jeu.self) private var jeu
    var body: some View {
        if let b = jeu.bilan {
            Carte(voile: 0.6) {
                Titre(t: T("bilan.titre", b.nuit)).onAppear { if !b.partis.isEmpty { Sons.shared.effet("sfx_valise") } }
                Text(phrase(b)).font(.system(size: 16, weight: .medium)).multilineTextAlignment(.center)
                if let n = b.note { Text(T("note.\(n)")).font(.system(size: 14)).foregroundStyle(Color(red: 1, green: 0.8, blue: 0.5)) }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 8) {
                    ForEach(GENS.map(\.id), id: \.self) { id in
                        if let d = b.variations[id] {
                            VoisinBadge(id: id, variation: d, coeur: jeu.s.gens.first { $0.id == id }?.coeur ?? 0)
                        } else if b.partis.contains(id) {
                            VoisinBadge(id: id, variation: -9, coeur: 0)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(Array((b.duos ?? []).enumerated()), id: \.offset) { _, d in
                        Label(T("bilan.duo", T("gens.\(d[0]).nom"), T("gens.\(d[1]).nom")), systemImage: "heart.fill").foregroundStyle(Color(red: 0.6, green: 0.9, blue: 0.55))
                    }
                    ForEach(Array((b.brouilles ?? []).enumerated()), id: \.offset) { _, d in
                        Label(T("bilan.brouille", T("gens.\(d[0]).nom"), T("gens.\(d[1]).nom")), systemImage: "bolt.fill").foregroundStyle(Color(red: 1, green: 0.6, blue: 0.5))
                    }
                    ForEach(Array((b.demandes ?? []).enumerated()), id: \.offset) { _, d in
                        if d.tenue { Label(T("bilan.demande.tenue", T("gens.\(d.qui).nom"), Demandes.cadeau(d.cadeau ?? Cadeau())), systemImage: "gift.fill").foregroundStyle(Color(red: 1, green: 0.82, blue: 0.5)) }
                        else { Label(T("bilan.demande.ratee", T("gens.\(d.qui).nom")), systemImage: "envelope.badge.fill").foregroundStyle(Color(red: 1, green: 0.6, blue: 0.5)) }
                    }
                    if let r = b.repas {
                        if r.creux { Label(T("bilan.repas.creux"), systemImage: "fork.knife").foregroundStyle(Color(red: 1, green: 0.6, blue: 0.5)) }
                        else if r.servi && r.niveau == 0 { Label(T("bilan.repas.maigre"), systemImage: "fork.knife").foregroundStyle(.white.opacity(0.85)) }
                        else if r.niveau >= 2 { Label(T("bilan.repas.bon", r.nourris.count), systemImage: "fork.knife").foregroundStyle(Color(red: 0.6, green: 0.9, blue: 0.55)) }
                        if r.perdus > 0 { Label(T("bilan.repas.perdus", r.perdus), systemImage: "leaf.fill").foregroundStyle(Color(red: 1, green: 0.6, blue: 0.5)).accessibilityIdentifier("bilan_perdus") }
                        if r.braises > 0 { Label(T("bilan.repas.braises", r.braises), systemImage: "sparkles").foregroundStyle(Color(red: 1, green: 0.8, blue: 0.5)).accessibilityIdentifier("bilan_braises") }
                    }
                    if let c = b.cadeau { Label(T("bilan.visiteur", Demandes.cadeau(Cadeau(b: c.b, v: c.v, p: c.p))), systemImage: "figure.walk.departure").foregroundStyle(Color(red: 1, green: 0.82, blue: 0.5)) }
                }
                .font(.system(size: 13, weight: .semibold)).frame(maxWidth: .infinity, alignment: .leading)
                BoutonPrincipal(titre: jeu.s.finie ? T("fin.voir") : T("bilan.suivant"), icone: "sunrise.fill") { jeu.apresBilan() }
                    .accessibilityIdentifier("bouton_bilan")
            }
        }
    }
    func phrase(_ b: BilanCodable) -> String {
        if let p = b.partis.first { return T("bilan.parti", T("gens.\(p).nom")) }
        if b.faim { return T("bilan.faim") }
        let somme = b.variations.values.reduce(0, +)
        return somme > 0 ? T("bilan.mieux") : somme < 0 ? T("bilan.pire") : T("bilan.calme")
    }
}

/// portrait d'un voisin avec ses cœurs et la variation de la nuit
struct VoisinBadge: View {
    let id: String, variation: Int, coeur: Int
    var body: some View {
        VStack(spacing: 2) {
            Image(variation == -9 ? "v_\(id)_valise" : variation < 0 ? "v_\(id)_froid" : variation > 0 ? "v_\(id)_content" : "v_\(id)_debout")
                .resizable().scaledToFit().frame(height: 62)
            Text(T("gens.\(id).nom")).font(.system(size: 10, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
            if variation == -9 {
                Image(systemName: "suitcase.fill").font(.system(size: 11)).foregroundStyle(.gray)
            } else {
                HStack(spacing: 1) {
                    ForEach(0..<5, id: \.self) { i in Image(systemName: i < coeur ? "heart.fill" : "heart").font(.system(size: 8)).foregroundStyle(i < coeur ? Color(red: 1, green: 0.45, blue: 0.4) : .white.opacity(0.3)) }
                }
                if variation != 0 { Text(variation > 0 ? "+\(variation)" : "\(variation)").font(.system(size: 11, weight: .bold)).foregroundStyle(variation > 0 ? .green : Color(red: 1, green: 0.5, blue: 0.4)) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(T("gens.\(id).nom")), \(variation == -9 ? T("bilan.parti", "") : T("coeurs", coeur))")
    }
}

/// la première fois qu'on arrive à la journée puis au soir : une carte qui explique le principe (retour de Mohamed, 17/12)
struct GuideVue: View {
    let cle: String
    @State private var vu = false
    private var dejaVu: Bool { UserDefaults.standard.bool(forKey: "guide_\(cle)") || ProcessInfo.processInfo.arguments.contains("-sansGuide") }
    var body: some View {
        if !vu && !dejaVu {
            Carte(voile: 0.5) {
                Image(systemName: cle == "soir" ? "flame.fill" : "sun.max.fill").font(.system(size: 30)).foregroundStyle(Color(red: 1, green: 0.65, blue: 0.3))
                Titre(t: T("guide.\(cle).titre"))
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(1...4, id: \.self) { i in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(i)").font(.system(size: 13, weight: .bold)).frame(width: 22, height: 22)
                                .background(Circle().fill(Color(red: 0.85, green: 0.55, blue: 0.25)))
                            Text(T("guide.\(cle).\(i)")).font(.system(size: 15)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                BoutonPrincipal(titre: T("guide.compris"), icone: "checkmark") {
                    UserDefaults.standard.set(true, forKey: "guide_\(cle)"); withAnimation { vu = true }
                }
                .accessibilityIdentifier("guide_compris")
            }
            .transition(.opacity)
        }
    }
}
