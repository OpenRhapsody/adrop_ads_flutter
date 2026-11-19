import Flutter
import UIKit
import AdropAds

class FlutterAdropConsentManager {

    func requestConsentInfoUpdate(result: @escaping FlutterResult) {
        guard let consentManager = Adrop.consentManager else {
            result(FlutterError(
                code: "ERROR_CODE_INTERNAL",
                message: "ConsentManager is not available",
                details: "AdropAdsBackfill module is not installed"
            ))
            return
        }

        // Without an app window the view controller is nil; UMP then presents from the topmost screen of the main
        // window, so the consent update still runs instead of failing.
        let viewController = UIApplication.shared.adropPresentingViewController
        consentManager.requestConsentInfoUpdate(from: viewController) { consentResult in
            result(consentResult.toMap())
        }
    }

    func showPrivacyOptionsForm(result: @escaping FlutterResult) {
        guard let consentManager = Adrop.consentManager else {
            result(FlutterError(
                code: "ERROR_CODE_INTERNAL",
                message: "ConsentManager is not available",
                details: "AdropAdsBackfill module is not installed"
            ))
            return
        }

        // Pass nil instead of picking a presenting screen — UMP presents from the topmost screen of the main window.
        // This form is opened from a settings screen, which is often modal, so presenting from
        // rootViewController is rejected by UIKit.
        consentManager.showPrivacyOptionsForm(from: nil) { consentResult in
            result(consentResult.toMap())
        }
    }

    func getPrivacyOptionsRequirementStatus(result: @escaping FlutterResult) {
        guard let consentManager = Adrop.consentManager else {
            result(0) // UNKNOWN
            return
        }
        result(consentManager.getPrivacyOptionsRequirementStatus().rawValue)
    }

    func getConsentStatus(result: @escaping FlutterResult) {
        guard let consentManager = Adrop.consentManager else {
            result(0) // UNKNOWN
            return
        }
        let status = consentManager.getConsentStatus()
        result(status.rawValue)
    }

    func canRequestAds(result: @escaping FlutterResult) {
        guard let consentManager = Adrop.consentManager else {
            result(false)
            return
        }
        let canRequest = consentManager.canRequestAds()
        result(canRequest)
    }

    func reset(result: @escaping FlutterResult) {
        guard let consentManager = Adrop.consentManager else {
            result(nil)
            return
        }
        consentManager.reset()
        result(nil)
    }

    func setDebugSettings(geographyValue: Int, result: @escaping FlutterResult) {
        guard let consentManager = Adrop.consentManager else {
            result(nil)
            return
        }

        let geography: AdropConsentDebugGeography
        switch geographyValue {
        case 0:
            geography = .disabled
        case 1:
            geography = .EEA
        case 3:
            geography = .regulatedUSState
        case 4:
            geography = .other
        default:
            geography = .disabled
        }

        let deviceIdentifier = UIDevice.current.identifierForVendor?.uuidString ?? ""
        consentManager.setDebugSettings(testDeviceIdentifiers: [deviceIdentifier], geography: geography)
        result(nil)
    }
}
