import SwiftUI
import MoteurImmeuble

/// La nuit jouée (17/12) : l'horloge tourne, des incidents surgissent, il faut répondre avant la fin du sablier.
/// Ne pas répondre revient à « laisser ». À l'aube, le bilan.
struct NuitVue: View {
    @Environment(Jeu.self) private var jeu
    @State private var heure = 22.0                 // 22 h → 30 h (6 h du matin)
    @State private var courant: Incident?
    @State private var suite: (Incident, SuiteIncident, Bool)?    // (incident, effets, a agi)
    @State private var reste = 1.0                  // sablier 1 → 0
    @State private var choisi: Int?
    @State private var aube = false
    @State private var lance = false
    @State private var geste: Incident?
    @State private var gesteOk: Bool?
    private var args: [String] { ProcessInfo.processInfo.arguments }
    private var rapide: Bool { args.contains("-nuitRapide") || UserDefaults.standard.bool(forKey: "animationsRapides") }
    private var sansChrono: Bool { UserDefaults.standard.bool(forKey: "sansChrono") || args.contains("-sansChrono") }
    private let delai = 10.0

    var body: some View {
        ZStack {
            Color(red: 0.01, green: 0.03, blue: 0.08).opacity(courant != nil || suite != nil ? 0.78 : 0.45).ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: courant != nil)
            VStack(spacing: 14) {
                horloge
                Spacer(minLength: 0)
                if let i = courant { carte(i).transition(.scale(scale: 0.85).combined(with: .opacity)) }
                else if let s = suite { resultat(s).transition(.opacity) }
                else if !aube { Text(T("nuit.calme")).font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.7)).transition(.opacity) }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18).padding(.top, 70).padding(.bottom, 30)
            Color(red: 1, green: 0.9, blue: 0.75).opacity(aube ? 0.85 : 0).ignoresSafeArea().allowsHitTesting(false)
                .animation(.easeIn(duration: rapide ? 0.2 : 1.4), value: aube)
            if let gi = geste { GesteNuit(incident: gi, sansChrono: sansChrono) { ok in gesteOk = ok }.transition(.opacity).zIndex(5) }
            if aube { Text(T("nuit.aube")).font(.custom("Cinzel-Bold", size: 30, relativeTo: .largeTitle)).foregroundStyle(Color(red: 0.35, green: 0.2, blue: 0.1)).transition(.opacity) }
        }
        .task { guard !lance else { return }; lance = true; await derouler() }
        .onDisappear { Sons.shared.boucle("amb_horloge", volume: 0) }
    }

    var horloge: some View {
        let h = Int(heure) % 24, m = Int((heure - floor(heure)) * 60) / 5 * 5
        return HStack(spacing: 10) {
            Image(systemName: "moon.stars.fill").font(.system(size: 22)).foregroundStyle(Color(red: 0.85, green: 0.9, blue: 1))
            Text(String(format: "%02d:%02d", h, m)).font(.system(size: 34, weight: .heavy, design: .rounded)).monospacedDigit().foregroundStyle(.white)
                .contentTransition(.numericText()).accessibilityIdentifier("nuit_heure")
            Text(T("bilan.titre", jeu.s.jour)).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
        }
        .padding(.horizontal, 16).padding(.vertical, 8).background(.black.opacity(0.45), in: Capsule())
    }

    func carte(_ i: Incident) -> some View {
        let peut = peutAgir(jeu.s, i)
        return VStack(spacing: 12) {
            Image("nuit_\(i.type)").resizable().scaledToFill().frame(height: 170).frame(maxWidth: .infinity).clipped().clipShape(RoundedRectangle(cornerRadius: 12))
            Titre(t: T("inc.\(i.type).titre"))
            Text(texte(i)).font(.system(size: 15)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if !sansChrono {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.15))
                        Capsule().fill(reste > 0.35 ? Color(red: 1, green: 0.75, blue: 0.35) : Color(red: 1, green: 0.4, blue: 0.3)).frame(width: max(0, g.size.width * reste))
                    }
                }.frame(height: 6).accessibilityHidden(true)
            }
            ForEach(0..<2, id: \.self) { k in
                let ok = k == 1 || peut
                Button { repondre(i, k) } label: {
                    VStack(spacing: 3) {
                        Text(T("inc.\(i.type).\(k)")).font(.system(size: 16, weight: .bold))
                        Text(T("inc.\(i.type).\(k).effet")).font(.system(size: 13)).opacity(0.85)
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(RoundedRectangle(cornerRadius: 12).fill(k == 0 ? Color(red: 0.3, green: 0.19, blue: 0.1) : Color(red: 0.13, green: 0.16, blue: 0.22)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(red: 0.85, green: 0.65, blue: 0.4).opacity(k == 0 ? 0.8 : 0.35)))
                }
                .buttonStyle(.plain).disabled(!ok || choisi != nil).opacity(ok ? 1 : 0.4)
                .accessibilityIdentifier("incident_\(k)")
            }
        }
        .foregroundStyle(.white).padding(18)
        .frame(maxWidth: min(520, UIScreen.main.bounds.width - 36))
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(red: 0.07, green: 0.08, blue: 0.11).opacity(0.97))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(red: 0.6, green: 0.7, blue: 0.95).opacity(0.45), lineWidth: 1)))
        .shadow(color: .black.opacity(0.7), radius: 24)
    }

    func texte(_ i: Incident) -> String {
        if let q = i.qui { return T("inc.\(i.type).texte", T("gens.\(q).nom")) }
        if let p = i.piece { return T("inc.\(i.type).texte", T("piece.\(PIECES[p])")) }
        return T("inc.\(i.type).texte")
    }

    func resultat(_ s: (Incident, SuiteIncident, Bool)) -> some View {
        var l: [String] = []
        let r = s.1
        if r.b != 0 { l.append(T("eff.b", r.b)) }; if r.v != 0 { l.append(T("eff.v", r.v)) }; if r.p != 0 { l.append(T("eff.p", r.p)) }
        for (q, d) in r.coeurs.sorted(by: { $0.key < $1.key }) { l.append(T(d > 0 ? "inc.coeur.plus" : "inc.coeur.moins", T("gens.\(q).nom"))) }
        if let p = r.feuEteint { l.append(T("inc.feu.eteint", T("piece.\(PIECES[p])"))) }
        if let p = r.pieceAbimee { l.append(T("inc.piece.abimee", T("piece.\(PIECES[p])"))) }
        if r.actionPerdue { l.append(T("inc.action")) }
        if r.visiteurEntre { l.append(T("inc.visiteur.entre")) }
        return VStack(spacing: 8) {
            Text(T("inc.\(s.0.type).\(s.2 ? 0 : 1).suite")).font(.system(size: 17, weight: .semibold)).multilineTextAlignment(.center)
            Text(l.isEmpty ? T("eff.rien") : l.joined(separator: " · ")).font(.system(size: 15, weight: .bold)).foregroundStyle(Color(red: 1, green: 0.8, blue: 0.5)).multilineTextAlignment(.center)
        }
        .foregroundStyle(.white).padding(18).frame(maxWidth: 480)
        .background(RoundedRectangle(cornerRadius: 16).fill(.black.opacity(0.6)))
        .accessibilityIdentifier("incident_suite")
    }

    func repondre(_ i: Incident, _ k: Int) {
        guard choisi == nil, courant == i else { return }
        choisi = k
        Sons.shared.tap()
    }

    func pause(_ s: Double) async { try? await Task.sleep(for: .milliseconds(Int((rapide ? min(s, 0.15) : s) * 1000))) }

    /// le déroulé de la nuit
    func derouler() async {
        Sons.shared.boucle("amb_horloge", volume: 0.5)
        let liste = jeu.incidentsNuit
        let pasHeure = 8.0 / Double(liste.count + 1)
        for i in liste {
            await avancer(de: pasHeure)
            choisi = nil; reste = 1
            Sons.shared.effet(i.type == "vitre" ? "sfx_vitre" : i.type == "visiteur" ? "sfx_coups_portail" : i.type == "aurore" ? "sfx_etoile" : "sfx_incident", volume: 0.9)
            if !UserDefaults.standard.bool(forKey: "vibrationsCoupees") { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { courant = i }
            let debut = Date()
            while choisi == nil {
                try? await Task.sleep(for: .milliseconds(50))
                if !sansChrono { reste = max(0, 1 - Date().timeIntervalSince(debut) / delai); if reste <= 0 { choisi = 1 } }
                if args.contains("-nuitAuto") && Date().timeIntervalSince(debut) > 0.4 { choisi = 1 }
            }
            var k = choisi ?? 1
            // réparer se fait au doigt : si on n'y arrive pas à temps, c'est comme avoir laissé
            if k == 0 && peutAgir(jeu.s, i) && GesteNuit.types.contains(i.type) {
                gesteOk = nil
                withAnimation { geste = i }
                while gesteOk == nil { try? await Task.sleep(for: .milliseconds(60)) }
                withAnimation { geste = nil }
                if gesteOk == false { k = 1 }
            }
            let agi = k == 0 && peutAgir(jeu.s, i)
            let r = jeu.repondreIncident(i, k)
            if !r.coeurs.isEmpty || r.b != 0 { Sons.shared.effet(r.coeurs.values.contains { $0 > 0 } ? "sfx_coeur" : "sfx_bois_reserve", volume: 0.6) }
            withAnimation { courant = nil; suite = (i, r, agi) }
            await pause(2.4)
            withAnimation { suite = nil }
        }
        await avancer(de: 30 - heure)
        Sons.shared.effet("sfx_matin", volume: 0.5)
        withAnimation { aube = true }
        await pause(1.6)
        jeu.finirNuit()
    }
    /// l'horloge avance (un peu plus d'une seconde par tranche calme)
    func avancer(de h: Double) async {
        let n = rapide ? 2 : 14
        for _ in 0..<n { withAnimation(.linear(duration: 0.1)) { heure += h / Double(n) }; try? await Task.sleep(for: .milliseconds(rapide ? 30 : 110)) }
    }
}
