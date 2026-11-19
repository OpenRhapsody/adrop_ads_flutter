import Foundation
import Flutter
import UIKit

extension UIApplication {
    /// Root view controller of the window that should present an ad or the consent form.
    ///
    /// Picks an app window scene, skipping scenes that are not app windows (CarPlay, external displays):
    /// an active one first, then any foreground one, then any app window scene. The native SDK presents in the scene
    /// of the view controller it receives, so picking an arbitrary `connectedScenes` element could show the ad elsewhere.
    /// A background scene is still handed over so the native SDK decides — it reports a full-screen ad it cannot show
    /// through `onAdFailedToShowFullScreen` instead of the call ending without a callback.
    ///
    /// Within the scene, the window hosting the Flutter view comes first. The key window can be an overlay, such as
    /// the window a full-screen ad is shown in, and a popup attaches to the window of the view controller it gets.
    ///
    /// Key windows are tracked per scene since iOS 15, so this cannot tell apart two app windows that are both
    /// active. `FlutterPluginRegistrar.viewController` would be the precise anchor once the plugin's minimum
    /// Flutter version provides it.
    var adropPresentingViewController: UIViewController? {
        let scenes = connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.session.role == .windowApplication }
        let foreground = scenes
            .filter { $0.activationState == .foregroundActive || $0.activationState == .foregroundInactive }
        guard let scene = foreground.first(where: { $0.activationState == .foregroundActive })
                ?? foreground.first
                ?? scenes.first else {
            return nil
        }
        let windows = scene.windows
        let window = windows.first(where: { $0.rootViewController is FlutterViewController })
            ?? windows.first(where: { $0.isKeyWindow })
            ?? windows.first
        return window?.rootViewController
    }
}
