import SwiftUI
import AVFoundation

/// La cinématique de la tempête (17/12) : un film plein écran quand la tempête arrive, qu'on peut passer.
/// Première tempête de l'hiver : le film entier (toits, rue, fenêtre). Les suivantes : la version courte.
struct CinematiqueTempete: View {
    let longue: Bool
    let fin: () -> Void
    @State private var lecteur: AVPlayer?
    @State private var titre = false
    @State private var fini = false
    @State private var dehors = true
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let l = lecteur { CoucheVideo(lecteur: l).ignoresSafeArea() }
            // la neige en rafales par-dessus les plans d'extérieur (elle s'arrête quand on passe à l'intérieur)
            Neige(intensite: 1, vent: 1).ignoresSafeArea().opacity(dehors ? 1 : 0).animation(.easeInOut(duration: 0.8), value: dehors).allowsHitTesting(false)
            LinearGradient(colors: [.black.opacity(0.55), .clear, .clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom).ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing: 6) {
                Spacer()
                Text(T("cine.tempete.titre")).font(.custom("Cinzel-Bold", size: 34, relativeTo: .largeTitle)).foregroundStyle(.white)
                    .shadow(color: .black, radius: 10)
                Text(T("cine.tempete.sous")).font(.system(size: 16, weight: .medium)).foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center).shadow(color: .black, radius: 6)
                Color.clear.frame(height: 70)
            }
            .padding(.horizontal, 24).opacity(titre ? 1 : 0).animation(.easeIn(duration: 1.2), value: titre)
            VStack {
                HStack {
                    Spacer()
                    Button { termine() } label: {
                        Label(T("cine.passer"), systemImage: "forward.fill").font(.system(size: 14, weight: .semibold)).padding(.horizontal, 14).frame(minHeight: 44)
                            .background(.black.opacity(0.5), in: Capsule()).overlay(Capsule().stroke(.white.opacity(0.4)))
                    }.buttonStyle(.plain).foregroundStyle(.white).accessibilityIdentifier("cine_passer")
                }
                Spacer()
            }.padding(16)
        }
        .onAppear {
            guard let u = Bundle.main.url(forResource: longue ? "tempete_long" : "tempete_court", withExtension: "mp4") else { termine(); return }
            let p = AVPlayer(url: u); p.isMuted = true; lecteur = p; p.play()
            Sons.shared.boucle("amb_tempete", volume: 0.8)
            NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: p.currentItem, queue: .main) { _ in Task { @MainActor in termine() } }
            DispatchQueue.main.asyncAfter(deadline: .now() + (longue ? 6 : 1.5)) { titre = true }
            if longue { DispatchQueue.main.asyncAfter(deadline: .now() + 8.9) { dehors = false } }
        }
    }
    func termine() { guard !fini else { return }; fini = true; lecteur?.pause(); fin() }
}

/// la vidéo, sans commandes, qui remplit l'écran
struct CoucheVideo: UIViewRepresentable {
    let lecteur: AVPlayer
    final class Vue: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var couche: AVPlayerLayer { layer as! AVPlayerLayer }
    }
    func makeUIView(context: Context) -> Vue { let v = Vue(); v.couche.player = lecteur; v.couche.videoGravity = .resizeAspectFill; v.backgroundColor = .black; return v }
    func updateUIView(_ v: Vue, context: Context) {}
}
