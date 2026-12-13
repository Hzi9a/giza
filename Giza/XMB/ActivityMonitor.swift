import SwiftUI
import UIKit

/// Reports every touch in the window without consuming it, so the screen saver
/// can tell whether the user is still there.
struct ActivityMonitor: UIViewRepresentable {
    let onActivity: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onActivity: onActivity)
    }

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        DispatchQueue.main.async {
            context.coordinator.attach(to: view.window)
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.attach(to: uiView.window)
    }

    final class Coordinator {
        private let onActivity: () -> Void
        private weak var window: UIWindow?
        private var observer: TouchObserver?

        init(onActivity: @escaping () -> Void) {
            self.onActivity = onActivity
        }

        func attach(to window: UIWindow?) {
            guard let window, self.window !== window else { return }
            self.window = window

            let observer = TouchObserver()
            observer.onTouch = { [weak self] in self?.onActivity() }
            observer.cancelsTouchesInView = false
            observer.delaysTouchesBegan = false
            observer.delaysTouchesEnded = false
            window.addGestureRecognizer(observer)
            self.observer = observer
        }
    }
}

final class TouchObserver: UIGestureRecognizer {
    var onTouch: (() -> Void)?

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        fire()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        fire()
    }

    private func fire() {
        onTouch?()
        state = .failed
    }
}
