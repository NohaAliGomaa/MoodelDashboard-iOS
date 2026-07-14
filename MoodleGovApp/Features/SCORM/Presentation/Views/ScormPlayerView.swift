import UIKit
import WebKit
import SwiftUI

struct ScormPlayerView: UIViewControllerRepresentable {
    let session: ScormNativeSession
    let onSave: (_ scoid: Int, _ attempt: Int, _ tracks: [String: String]) async -> Void
    let onDismiss: () -> Void

    func makeUIViewController(context: Context) -> ScormPlayerViewController {
        let viewController = ScormPlayerViewController(
            session: session,
            onSave: onSave
        )
        viewController.onWillDismiss = onDismiss
        return viewController
    }

    func updateUIViewController(
        _ uiViewController: ScormPlayerViewController,
        context: Context
    ) {}

    static func dismantleUIViewController(
        _ uiViewController: ScormPlayerViewController,
        coordinator: ()
    ) {
        uiViewController.forceCloseFromSwiftUI()
    }
}
