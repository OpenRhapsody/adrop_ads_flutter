package io.adrop.adrop_ads.native

import android.content.Context
import io.adrop.adrop_ads.AdType
import io.adrop.adrop_ads.AdropAd
import io.adrop.adrop_ads.bridge.AdropChannel
import io.adrop.adrop_ads.bridge.AdropMethod
import io.adrop.ads.model.AdropErrorCode
import io.adrop.ads.nativeAd.AdropAdChoicesPosition
import io.adrop.adrop_ads.bridge.toMap
import io.adrop.ads.model.AdropAdValue
import io.adrop.ads.model.AdropPaidEventListener
import io.adrop.ads.nativeAd.AdropNativeAd
import io.adrop.ads.nativeAd.AdropNativeAdListener
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class FlutterAdropNativeAd(
    context: Context,
    unitId: String,
    requestId: String,
    contextId: String,
    useCustomClick: Boolean,
    preferredAdChoicesPosition: Int,
    messenger: BinaryMessenger,
    /**
     * Invoked on [onAdReceived] for backfill ads to re-bind the PlatformView's
     * AdropNativeAdView to the new AdMob NativeAd. Direct ads do not need this —
     * they reuse the same WebView host. See [AdropNativeAdViewFactory.rebind].
     */
    private val nativeRebindCallback: ((String) -> Unit)? = null,
    /**
     * Core ad to wrap. Defaults to a fresh instance (singular `load()` path);
     * the batch `loads()` path passes an already-loaded instance to adopt —
     * the init block below then swaps its listener to this wrapper, which is
     * the batch contract's per-instance listener handover. Never call [load] on an adopted
     * instance — it would issue a second network request.
     */
    val nativeAd: AdropNativeAd = AdropNativeAd(context, unitId, contextId)
): AdropAd(), AdropNativeAdListener {

    private val requestId: String = requestId
    private var adropEventListenerChannel: MethodChannel?

    init {
        nativeAd.listener = this
        nativeAd.paidEventListener = AdropPaidEventListener(::onNativePaidEvent)
        nativeAd.useCustomClick = useCustomClick
        nativeAd.preferredAdChoicesPosition = adChoicesPositionOf(preferredAdChoicesPosition)
        val channelName = AdropChannel.adropEventListenerChannelOf(AdType.Native, requestId)
        adropEventListenerChannel = if (channelName != null) {
            MethodChannel(messenger, channelName)
        } else {
            null
        }
    }



    override fun load() {
        nativeAd.load()
    }

    override fun destroy() {
        nativeAd.destroy()
    }

    override fun onAdClicked(ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_CLICK_AD, metadataOf(ad))
    }

    override fun onAdFailedToReceive(ad: AdropNativeAd, errorCode: AdropErrorCode) {
        adropEventListenerChannel?.invokeMethod(
            AdropMethod.DID_FAIL_TO_RECEIVE_AD,
            mapOf("errorCode" to errorCode.name)
        )
    }

    override fun onAdReceived(ad: AdropNativeAd) {
        // Backfill: re-bind PlatformView's AdropNativeAdView so AdMob NativeAdView
        // gets setNativeAd called with the new AdMob NativeAd. Direct ads skip — the
        // reused WebView host updates its creative HTML internally.
        if (ad.isBackfilled) {
            nativeRebindCallback?.invoke(requestId)
        }
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_RECEIVE_AD, metadataOf(ad))
    }

    override fun onAdImpression(ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_IMPRESSION, metadataOf(ad))
    }

    override fun onAdVideoStart(ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_VIDEO_START, metadataOf(ad))
    }

    override fun onAdVideoEnd(ad: AdropNativeAd) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_VIDEO_END, metadataOf(ad))
    }

    /**
     * Snapshot of the wrapped ad's metadata for the batch loads() response —
     * same shape as event payloads (single builder, [metadataOf]).
     */
    fun batchMetadata(): Map<String, Any> = metadataOf(nativeAd)

    private fun metadataOf(ad: AdropNativeAd): Map<String, Any> {
        var creative = ad.creative
        val adPlayerCallback = "window.adPlayerVisibilityCallback"

        if (creative?.contains(adPlayerCallback) == true) {
            creative = creative.replace(adPlayerCallback, "callback(true);$adPlayerCallback")
        }

        return mapOf(
            "creativeId" to ad.creativeId,
            "headline" to ad.headline,
            "body" to ad.body,
            "displayLogo" to ad.profile.displayLogo,
            "displayName" to ad.profile.displayName,
            "extra" to ad.extra.toString(),
            "extraAssets" to extraAssetsJson(ad),
            "asset" to ad.asset,
            "destinationURL" to ad.destinationURL,
            "creative" to creative,
            "creativeSizeWidth" to ad.creativeSize.width,
            "creativeSizeHeight" to ad.creativeSize.height,
            "txId" to ad.txId,
            "campaignId" to ad.campaignId,
            "isBackfilled" to ad.isBackfilled,
            "callToAction" to ad.callToAction,
            "browserTarget" to ad.browserTarget,
            "creativeType" to ad.creativeType
        )
    }

    /** Passes a JSON string shaped like `extra`: `{ "<id>": { id, asset, creative, cover?, type?, isVideo } }` (server order preserved). */
    private fun extraAssetsJson(ad: AdropNativeAd): String {
        val json = JSONObject()
        ad.extraAssets.forEach { (id, asset) ->
            json.put(id, JSONObject().apply {
                put("id", asset.id)
                put("asset", asset.asset)
                put("creative", asset.creative)
                asset.cover?.let { put("cover", it) }
                asset.type?.let { put("type", it) }
                put("isVideo", asset.isVideo)
            })
        }
        return json.toString()
    }

    @Suppress("unused")
    fun onNativePaidEvent(ad: AdropNativeAd, value: AdropAdValue) {
        adropEventListenerChannel?.invokeMethod(AdropMethod.DID_PAID_EVENT, mapOf(
            *metadataOf(ad).toList().toTypedArray(),
            "value" to value.toMap()
        ))
    }

    companion object {
        /**
         * Maps the Dart `AdropAdChoicesPosition.value` to the core enum (unknown
         * values fall back to TOP_RIGHT). Shared by load and preload, whose pool
         * key includes this position. The core SDK's AdropAdChoicesPosition.fromValue
         * gets stripped by the release AAR proguard (which keeps only public
         * methods), so map here.
         */
        fun adChoicesPositionOf(value: Int): AdropAdChoicesPosition = when (value) {
            AdropAdChoicesPosition.TOP_LEFT.value -> AdropAdChoicesPosition.TOP_LEFT
            AdropAdChoicesPosition.BOTTOM_LEFT.value -> AdropAdChoicesPosition.BOTTOM_LEFT
            AdropAdChoicesPosition.BOTTOM_RIGHT.value -> AdropAdChoicesPosition.BOTTOM_RIGHT
            else -> AdropAdChoicesPosition.TOP_RIGHT
        }
    }
}
