import SwiftUI
import MoteurImmeuble

struct IdVoisin: Identifiable { let id: String }

/// la fiche d'un voisin : son talent, son ami, sa brouille, sa demande (17/12)
struct FicheVoisin: View {
    @Environment(Jeu.self) private var jeu
    @Environment(\.dismiss) private var fermer
    let id: String
    var body: some View {
        let g = jeu.s.gens.first { $0.id == id }
        ZStack {
            Color(red: 0.09, green: 0.08, blue: 0.08).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 12) {
                    HStack { Spacer(); Button { fermer() } label: { Image(systemName: "xmark.circle.fill").font(.title2) }.frame(minWidth: 44, minHeight: 44).accessibilityIdentifier("fermer_feuille") }
                    Image("v_\(id)_\((g?.coeur ?? 3) >= 4 ? "content" : (g?.coeur ?? 3) <= 1 ? "triste" : "debout")").resizable().scaledToFit().frame(height: 190)
                    Titre(t: T("gens.\(id).nom"))
                    Text(T("gens.\(id).role")).font(.system(size: 14)).opacity(0.75)
                    if let g { Coeurs(n: g.coeur).scaleEffect(1.8).padding(.vertical, 4) }
                    ligne("star.fill", T("fiche.talent"), T("gens.\(id).don"), Color(red: 1, green: 0.8, blue: 0.4))
                    if let a = ami(id) { lien("heart.fill", T("fiche.ami"), a, T("fiche.ami.effet"), Color(red: 0.55, green: 0.85, blue: 0.5)) }
                    if let b = brouille(id) { lien("bolt.fill", T("fiche.brouille"), b, T("fiche.brouille.effet"), Color(red: 1, green: 0.5, blue: 0.4)) }
                    if let d = jeu.x.demande, d.qui == id { ligne("envelope.fill", T("fiche.demande"), Demandes.texte(d, jour: jeu.s.jour), Color(red: 0.6, green: 0.75, blue: 1)) }
                    if jeu.x.souvenirs.contains(id) { Label(T("fiche.souvenir"), systemImage: "checkmark.seal.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(.green) }
                }
                .foregroundStyle(.white).padding(18)
            }
        }
        .presentationDetents([.large])
    }
    func ligne(_ icone: String, _ titre: String, _ texte: String, _ c: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icone).foregroundStyle(c).frame(width: 24)
            VStack(alignment: .leading, spacing: 2) { Text(titre).font(.system(size: 12, weight: .bold)).opacity(0.7); Text(texte).font(.system(size: 15)).fixedSize(horizontal: false, vertical: true) }
            Spacer()
        }
        .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.06)))
    }
    func lien(_ icone: String, _ titre: String, _ autre: String, _ effet: String, _ c: Color) -> some View {
        let la = jeu.s.a(autre)
        return HStack(spacing: 10) {
            Image(systemName: icone).foregroundStyle(c).frame(width: 24)
            Image("v_\(autre)_debout").resizable().scaledToFit().frame(height: 54).opacity(la ? 1 : 0.3)
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(.system(size: 12, weight: .bold)).opacity(0.7)
                Text(T("gens.\(autre).nom") + (la ? "" : " · " + T("fiche.parti"))).font(.system(size: 15, weight: .semibold))
                Text(effet).font(.system(size: 12)).opacity(0.8).fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(10).background(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.06)))
    }
}

enum Demandes {
    static func texte(_ d: Demande, jour: Int) -> String {
        let nom = T("gens.\(d.qui).nom")
        let quoi: String
        switch d.type {
        case .ami: quoi = T("dem.ami", nom, T("gens.\(ami(d.qui) ?? "").nom"))
        case .piece: quoi = T("dem.piece", nom, T("piece.\(PIECES[GENS.first { $0.id == d.qui }?.piece ?? 0])"))
        default: quoi = T("dem.\(d.type.rawValue)", nom)
        }
        return quoi + " " + T(d.limite <= jour ? "dem.limite0" : "dem.limite1")
    }
    static func cadeau(_ c: Cadeau) -> String {
        var t: [String] = []
        if c.b > 0 { t.append(T("eff.b", c.b)) }; if c.v > 0 { t.append(T("eff.v", c.v)) }; if c.p > 0 { t.append(T("eff.p", c.p)) }; if c.c > 0 { t.append(T("eff.c", c.c)) }
        return t.joined(separator: " · ")
    }
}

/// la demande en cours, toujours visible sous la barre du haut ; le soir, on voit si elle est en bonne voie
struct PuceDemande: View {
    @Environment(Jeu.self) private var jeu
    var ouvrir: (String) -> Void
    var body: some View {
        if let d = jeu.x.demande {
            let voie = jeu.phase == .soir ? demandeEnBonneVoie(jeu.s, jeu.x) : nil
            Button { ouvrir(d.qui) } label: {
                HStack(spacing: 8) {
                    Image("v_\(d.qui)_debout").resizable().scaledToFit().frame(height: 34)
                    Text(Demandes.texte(d, jour: jeu.s.jour)).font(.system(size: 12, weight: .semibold)).multilineTextAlignment(.leading).lineLimit(2).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    if let v = voie { Image(systemName: v ? "checkmark.circle.fill" : "exclamationmark.circle.fill").foregroundStyle(v ? .green : Color(red: 1, green: 0.6, blue: 0.35)) }
                    else { Image(systemName: "envelope.fill").foregroundStyle(Color(red: 0.6, green: 0.75, blue: 1)) }
                }
                .foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(red: 0.1, green: 0.14, blue: 0.24).opacity(0.92)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.6, green: 0.75, blue: 1).opacity(0.5)))
            }
            .buttonStyle(.plain).padding(.horizontal, 10).padding(.top, 4)
            .accessibilityIdentifier("puce_demande")
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}

/// dans une pièce, le soir : amis réunis (cœur) ou brouillés ensemble (éclair)
struct LiensPiece: View {
    @Environment(Jeu.self) private var jeu
    let piece: Int, taille: CGSize
    var choisi: String?
    var body: some View {
        let ids = Set(jeu.occupants(piece).map(\.id))
        let duo = AMIS.contains { ids.contains($0.0) && ids.contains($0.1) }
        let fache = BROUILLES.contains { ids.contains($0.0) && ids.contains($0.1) }
        // quand un voisin est choisi : où sont son ami et sa brouille
        let amiIci = choisi.flatMap { ami($0) }.map { ids.contains($0) } ?? false
        let brouilleIci = choisi.flatMap { brouille($0) }.map { ids.contains($0) } ?? false
        let d = max(18, taille.width * 0.17)
        HStack(spacing: 3) {
            if duo || amiIci { pastille("heart.fill", Color(red: 0.3, green: 0.7, blue: 0.35), d, plein: duo) }
            if fache || brouilleIci { pastille("bolt.fill", Color(red: 0.85, green: 0.3, blue: 0.2), d, plein: fache) }
        }
        .position(x: taille.width * 0.5, y: taille.height * 0.14)
        .allowsHitTesting(false)
    }
    func pastille(_ i: String, _ c: Color, _ d: CGFloat, plein: Bool) -> some View {
        Image(systemName: i).font(.system(size: d * 0.5, weight: .bold)).foregroundStyle(.white)
            .frame(width: d, height: d).background(Circle().fill(plein ? c : c.opacity(0.35))).overlay(Circle().stroke(.white.opacity(plein ? 0.9 : 0.6), style: StrokeStyle(lineWidth: 1.2, dash: plein ? [] : [3, 2])))
    }
}
