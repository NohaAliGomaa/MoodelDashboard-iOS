import UIKit

enum AppOrientationLock {
    static var mask: UIInterfaceOrientationMask = .portrait

    static func lockPortrait() {
        mask = .portrait
        requestRotation(.portrait)
    }

    static func lockLandscape() {
        mask = .landscape
        requestRotation(.landscapeRight)
    }

    private static func requestRotation(_ orientation: UIInterfaceOrientation) {
        if #available(iOS 16.0, *) {
            guard let windowScene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive })
                ?? UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
            else {
                UIViewController.attemptRotationToDeviceOrientation()
                return
            }

            let geometry: UIWindowScene.GeometryPreferences.iOS
            switch orientation {
            case .portrait, .portraitUpsideDown:
                geometry = .iOS(interfaceOrientations: .portrait)
            case .landscapeLeft:
                geometry = .iOS(interfaceOrientations: .landscapeLeft)
            case .landscapeRight:
                geometry = .iOS(interfaceOrientations: .landscapeRight)
            default:
                geometry = .iOS(interfaceOrientations: .portrait)
            }

            windowScene.requestGeometryUpdate(geometry) { _ in
                UIViewController.attemptRotationToDeviceOrientation()
            }
        } else {
            UIDevice.current.setValue(orientation.rawValue, forKey: "orientation")
            UIViewController.attemptRotationToDeviceOrientation()
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        AppOrientationLock.mask
    }
}
