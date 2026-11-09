import Foundation
import Flutter
import AdropAds


class FlutterAdropNativeAd: NSObject, AdropAd, AdropNativeAdDelegate {

    private let messenger:FlutterBinaryMessenger
    private let adropEventListenerChannel: FlutterMethodChannel?
    private let requestId: String
    /// Invoked on `onAdReceived` for backfill ads to re-bind the PlatformView's
    /// AdropNativeAdView to the new AdMob GADNativeAd. Direct ads do not need this —
    /// they reuse the same WebView host. See `AdropNativeAdViewFactory.rebind`.
    private let nativeRebindCallback: ((String) -> Void)?
    let nativeAd: AdropNativeAd

    init(
        unitId: String,
        requestId: String,
        contextId: String,
        useCustomClick: Bool,
        preferredAdChoicesPosition: Int,
        messenger: FlutterBinaryMessenger,
        nativeRebindCallback: ((String) -> Void)? = nil) {
            self.messenger = messenger
            self.requestId = requestId
            self.nativeRebindCallback = nativeRebindCallback
            let methodChannelName = AdropChannel.adropEventListenerChannel(adType: .native, id: requestId)
            self.adropEventListenerChannel = methodChannelName != nil ? FlutterMethodChannel(name: methodChannelName!, binaryMessenger: messenger) : nil
            self.nativeAd = AdropNativeAd(unitId: unitId, contextId: contextId)
            self.nativeAd.useCustomClick = useCustomClick
            self.nativeAd.preferredAdChoicesPosition = AdropAdChoicesPosition(rawValue: preferredAdChoicesPosition) ?? .topRight
        }

    /// Adopts an already-loaded core ad delivered by `AdropNativeAd.loads`.
    /// Unlike the singular path (delegate attached lazily in `load()`), the
    /// delegate is attached immediately — this is the batch contract's
    /// per-instance listener handover. Never call
    /// `load()` on an adopted instance: it would issue a second network
    /// request and enter the backfill path.
    init(
        adopting nativeAd: AdropNativeAd,
        requestId: String,
        useCustomClick: Bool,
        messenger: FlutterBinaryMessenger,
        nativeRebindCallback: ((String) -> Void)? = nil) {
            self.messenger = messenger
            self.requestId = requestId
            self.nativeRebindCallback = nativeRebindCallback
            let methodChannelName = AdropChannel.adropEventListenerChannel(adType: .native, id: requestId)
            self.adropEventListenerChannel = methodChannelName != nil ? FlutterMethodChannel(name: methodChannelName!, binaryMessenger: messenger) : nil
            self.nativeAd = nativeAd
            super.init()
            self.nativeAd.useCustomClick = useCustomClick
            self.nativeAd.delegate = self
        }

    func load() {
        self.nativeAd.delegate = self
        self.nativeAd.onPaidEvent = { [weak self] ad, value in
            self?.onNativePaidEvent(ad, value)
        }
        nativeAd.load()
    }

    func show() {

    }

    func onAdClicked(_ ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_CLICK_AD, arguments: metadataOf(ad))
    }

    func onAdReceived(_ ad: AdropNativeAd) {
        // Backfill: re-bind PlatformView's AdropNativeAdView so AdMob GADNativeAdView
        // gets its nativeAd rebound. Direct ads skip — the reused WebView host updates
        // its creative HTML internally.
        if ad.isBackfilled {
            nativeRebindCallback?(requestId)
        }
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_RECEIVE_AD, arguments: metadataOf(ad))
    }

    func onAdFailedToReceive(_ ad: AdropNativeAd, _ errorCode: AdropErrorCode) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_FAILED_TO_RECEIVE, arguments: ["errorCode":AdropErrorCodeToString(code: errorCode)])
    }

    func onAdImpression(_ ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_IMPRESSION, arguments: metadataOf(ad))
    }

    func onAdVideoStart(_ ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_VIDEO_START, arguments: metadataOf(ad))
    }

    func onAdVideoEnd(_ ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_VIDEO_END, arguments: metadataOf(ad))
    }

    /// Snapshot of the wrapped ad's metadata for the batch loads() response —
    /// same shape as event payloads (single builder, `metadataOf`).
    func batchMetadata() -> [String: Any] {
        return metadataOf(nativeAd)
    }

    func dictionaryToJSONString(_ dictionary: [String: Any]) -> String? {
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: dictionary, options: .prettyPrinted)
            let jsonString = String(data: jsonData, encoding: .utf8)
            return jsonString
        } catch {
            return "{}"
        }
    }

    /// Passes a JSON string shaped like `extra`: `{ "<id>": { id, asset, creative, cover?, type?, isVideo } }`.
    private func extraAssetsDictionary(_ assets: [String: AdropNativeAsset]) -> [String: Any] {
        var result: [String: Any] = [:]
        for (id, asset) in assets {
            var item: [String: Any] = [
                "id": asset.id,
                "asset": asset.asset,
                "creative": asset.creative,
                "isVideo": asset.isVideo
            ]
            if let cover = asset.cover {
                item["cover"] = cover
            }
            if let type = asset.type {
                item["type"] = type
            }
            result[id] = item
        }
        return result
    }

    private func metadataOf(_ ad: AdropNativeAd) -> [String: Any] {
        var creative = ad.creative
        let adPlayerCallback = "window.adPlayerVisibilityCallback"
        if creative.contains(adPlayerCallback) {
            creative = creative.replacingOccurrences(of: adPlayerCallback, with: "callback(true);\(adPlayerCallback)")
        }

        return [
            "creativeId": ad.creativeId,
            "headline": ad.headline,
            "body": ad.body,
            "displayLogo": ad.profile.displayLogo,
            "displayName": ad.profile.displayName,
            "extra": dictionaryToJSONString(ad.extra) ?? "",
            "extraAssets": dictionaryToJSONString(extraAssetsDictionary(ad.extraAssets)) ?? "",
            "asset": ad.asset,
            "destinationURL": ad.destinationURL ?? "",
            "creative": creative,
            "creativeSizeWidth": ad.creativeSize.width,
            "creativeSizeHeight": ad.creativeSize.height,
            "txId": ad.txId,
            "campaignId": ad.campaignId,
            "isBackfilled": ad.isBackfilled,
            "callToAction": ad.callToAction,
            "browserTarget": ad.browserTargetValue.rawValue,
            "creativeType": ad.creativeType
        ]
    }
    private func onNativePaidEvent(_ ad: AdropNativeAd, _ value: AdropAdValue) {
        var arguments = metadataOf(ad)
        arguments["value"] = value.toMap()
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_PAID_EVENT, arguments: arguments)
    }
}
