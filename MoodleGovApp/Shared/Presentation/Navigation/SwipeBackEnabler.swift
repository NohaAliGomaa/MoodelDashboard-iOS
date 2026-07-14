import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Keep iOS interactive swipe-back enabled with custom headers
struct SwipeBackEnabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIViewController { Controller() }
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            enableSwipeBack(from: self)
        }

        private func enableSwipeBack(from viewController: UIViewController?) {
            guard let navigationController = viewController?.navigationController else { return }
            navigationController.interactivePopGestureRecognizer?.isEnabled = true
            navigationController.interactivePopGestureRecognizer?.delegate = self

            // Default iOS interactive pop covers the left edge. Add a matching
            // right-edge gesture so Arabic/RTL screens can also go back naturally.
            let alreadyAdded = navigationController.view.gestureRecognizers?.contains { gesture in
                (gesture as? UIScreenEdgePanGestureRecognizer)?.edges == .right &&
                String(describing: type(of: gesture)).contains("UIScreenEdgePanGestureRecognizer")
            } ?? false
            if !alreadyAdded {
                let rightEdge = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(popFromRightEdge(_:)))
                rightEdge.edges = .right
                rightEdge.delegate = self
                navigationController.view.addGestureRecognizer(rightEdge)
            }
        }

        @objc private func popFromRightEdge(_ gesture: UIScreenEdgePanGestureRecognizer) {
            guard gesture.state == .recognized || gesture.state == .ended else { return }
            guard let navigationController, navigationController.viewControllers.count > 1 else { return }
            navigationController.popViewController(animated: true)
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            navigationController?.viewControllers.count ?? 0 > 1
        }
    }
}

extension View {
    func enableSwipeBack() -> some View {
        background(SwipeBackEnabler().frame(width: 0, height: 0))
    }
}
