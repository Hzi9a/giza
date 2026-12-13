import AVFoundation
import SwiftUI
import UIKit

/// Bare AVPlayerLayer, no system controls.
struct VideoLayer: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerView {
        let view = PlayerView()
        view.backgroundColor = .black
        view.player = player
        return view
    }

    func updateUIView(_ uiView: PlayerView, context: Context) {
        uiView.player = player
    }

    final class PlayerView: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }

        var player: AVPlayer? {
            get { (layer as? AVPlayerLayer)?.player }
            set {
                guard let layer = layer as? AVPlayerLayer else { return }
                layer.player = newValue
                layer.videoGravity = .resizeAspect
            }
        }
    }
}
