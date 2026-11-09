package io.adrop.adrop_ads

import android.app.Activity
import android.app.Application
import android.content.Context
import androidx.annotation.NonNull
import io.adrop.adrop_ads.banner.AdropBannerManager
import io.adrop.adrop_ads.banner.AdropBannerViewFactory
import io.adrop.adrop_ads.bridge.AdropChannel
import io.adrop.adrop_ads.bridge.AdropError
import io.adrop.adrop_ads.bridge.AdropMethod
import io.adrop.adrop_ads.consent.FlutterAdropConsentManager
import io.adrop.adrop_ads.metrics.FlutterAdropMetrics
import io.adrop.adrop_ads.native.AdropNativeAdViewFactory
import io.adrop.ads.Adrop
import io.adrop.ads.metrics.AdropEventParam
import io.adrop.ads.metrics.AdropMetrics
import io.adrop.ads.model.AdropErrorCode
import io.adrop.ads.nativeAd.AdropAdChoicesPosition
import io.adrop.ads.rewardedAd.ServerSideVerificationOptions
import io.adrop.ads.model.AdropTheme
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result


class AdropAdsFlutterPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {
    private var activity: Activity? = null
    private var context: Context? = null
    private var flutterPluginBinding: FlutterPlugin.FlutterPluginBinding? = null

    private lateinit var invokeChannel: MethodChannel
    private lateinit var bannerManager: AdropBannerManager
    private lateinit var messenger: BinaryMessenger
    private val adManager = AdropAdManager()
    private val consentManager = FlutterAdropConsentManager()

    private lateinit var nativeAdViewFactory: AdropNativeAdViewFactory

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        this.flutterPluginBinding = flutterPluginBinding
        context = flutterPluginBinding.applicationContext
        messenger = flutterPluginBinding.binaryMessenger
        invokeChannel = MethodChannel(messenger, AdropChannel.INVOKE_CHANNEL)
        invokeChannel.setMethodCallHandler(this)
        bannerManager = AdropBannerManager(context, messenger)

        flutterPluginBinding.platformViewRegistry.registerViewFactory(
            AdropChannel.BANNER_EVENT_LISTENER_CHANNEL,
            AdropBannerViewFactory(bannerManager),
        )

        nativeAdViewFactory = AdropNativeAdViewFactory(adManager)
        flutterPluginBinding.platformViewRegistry.registerViewFactory(
            AdropChannel.NATIVE_EVENT_LISTENER_CHANNEL,
            nativeAdViewFactory,
        )
        // Wire backfill rebind: FlutterAdropNativeAd will invoke this on onAdReceived
        // for backfill ads, so the PlatformView re-binds to the new AdMob NativeAd.
        adManager.nativeRebindCallback = nativeAdViewFactory::rebind
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        invokeChannel.setMethodCallHandler(null)
        // Engine teardown: sweep batch-loaded instances so their WebViews don't
        // outlive the engine. (Dart hot restart does NOT reach here — it restarts
        // the isolate without detaching plugins, so preloaded instances from the
        // previous run leak until app restart. Dev-only, accepted.)
        bannerManager.destroyAllPreloaded()
        adManager.destroyAllPreloadedNative()
        flutterPluginBinding = null
    }

    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
        try {
            when (call.method) {
                AdropMethod.INITIALIZE -> {
                    val production = call.argument("production") as Boolean? ?: false
                    val targetCountries = call.argument("targetCountries") as List<String>?
                    initialize(production, targetCountries?.toTypedArray())
                    result.success(null)
                }
                AdropMethod.SET_UID -> {
                    val uid = call.argument("uid") as String? ?: ""
                    if (uid.isEmpty()) {
                        result.error(
                            AdropErrorCode.ERROR_CODE_INTERNAL.name,
                            "Invalid uid",
                            "Expected not empty string"
                        )
                        return
                    }

                    Adrop.setUID(uid)
                    result.success(null)
                }

                AdropMethod.SET_MARKETING_CONSENT -> {
                    val consent = call.argument<Boolean>("consent")
                    if (consent == null) {
                        result.error(
                            AdropErrorCode.ERROR_CODE_INTERNAL.name,
                            "Invalid consent",
                            "Expected non-null Boolean"
                        )
                        return
                    }

                    Adrop.setMarketingConsent(consent)
                    result.success(null)
                }

                AdropMethod.SET_THEME -> {
                    val theme = call.argument("theme") as String? ?: "auto"
                    val converted = when (theme.lowercase()) {
                        "light" -> AdropTheme.LIGHT
                        "dark" -> AdropTheme.DARK
                        else -> AdropTheme.AUTO
                    }

                    Adrop.setTheme(converted)
                    result.success(null)
                }

                AdropMethod.SET_PROPERTY -> {
                    val key = call.argument("key") as String? ?: ""
                    val value = call.argument("value") as Any? ?: arrayOf<Int>()

                    FlutterAdropMetrics.setProperty(key, value)

                    result.success(null)
                }

                AdropMethod.GET_PROPERTY -> {
                    result.success(FlutterAdropMetrics.properties())
                }

                AdropMethod.LOG_EVENT -> {
                    val name = call.argument("name") as String? ?: ""
                    val mapValue = call.argument("params") as? Map<String, Any> ?: HashMap()

                    val builder = AdropEventParam.Builder()
                    mapValue.keys.forEach {
                        when (val value = mapValue[it]) {
                            is String -> builder.putString(it, value)
                            is Int -> builder.putInt(it, value)
                            is Float -> builder.putFloat(it, value)
                            is Double -> builder.putFloat(it, value.toFloat())
                            is Boolean -> builder.putBoolean(it, value)
                            else -> {}
                        }
                    }

                    AdropMetrics.logEvent(name, builder.build())
                    result.success(null)
                }

                AdropMethod.SEND_EVENT -> {
                    val name = call.argument("name") as String? ?: ""
                    val params = call.argument("params") as? Map<String, Any>

                    FlutterAdropMetrics.sendEvent(name, params)
                    result.success(null)
                }

                AdropMethod.LOAD_BANNER -> {
                    val unitId = call.argument("unitId") as String? ?: ""
                    val requestId = call.argument("requestId") as String? ?: ""
                    val contextId = call.argument("contextId") as String? ?: ""
                    val width = call.argument("width") as Double? ?: 0.0
                    val height = call.argument("height") as Double? ?: 0.0
                    bannerManager.load(unitId, requestId, contextId, width, height)
                    result.success(null)
                }

                AdropMethod.LOADS_BANNER -> {
                    val unitId = call.argument("unitId") as String? ?: ""
                    val requestIds = call.argument("requestIds") as List<String>? ?: emptyList()
                    val contextId = call.argument("contextId") as String? ?: ""
                    bannerManager.loads(unitId, requestIds, contextId, result)
                }

                AdropMethod.LOADS_NATIVE -> {
                    if (context == null) {
                        result.error(AdropErrorCode.ERROR_CODE_INITIALIZE.name, "method call received before context initialized", null)
                        return
                    }
                    val unitId = call.argument("unitId") as String? ?: ""
                    val requestIds = call.argument("requestIds") as List<String>? ?: emptyList()
                    val contextId = call.argument("contextId") as String? ?: ""
                    val useCustomClick = call.argument("useCustomClick") as Boolean? ?: false
                    adManager.loadsNative(context!!, unitId, requestIds, contextId, useCustomClick, messenger, result)
                }

                AdropMethod.PRELOAD_BANNER -> {
                    val requestContext = preloadContext() ?: run {
                        result.error(AdropErrorCode.ERROR_CODE_INITIALIZE.name, "method call received before context initialized", null)
                        return
                    }
                    val unitId = call.argument("unitId") as String? ?: ""
                    val width = call.argument("width") as Double? ?: 0.0
                    val height = call.argument("height") as Double? ?: 0.0
                    bannerManager.preload(requestContext, unitId, width, height, result)
                }

                AdropMethod.PRELOAD_NATIVE -> {
                    val requestContext = preloadContext() ?: run {
                        result.error(AdropErrorCode.ERROR_CODE_INITIALIZE.name, "method call received before context initialized", null)
                        return
                    }
                    val unitId = call.argument("unitId") as String? ?: ""
                    val preferredAdChoicesPosition = call.argument("preferredAdChoicesPosition") as Int?
                        ?: AdropAdChoicesPosition.TOP_RIGHT.value
                    adManager.preloadNative(requestContext, unitId, preferredAdChoicesPosition, result)
                }

                AdropMethod.DISPOSE_BANNER -> {
                    val unitId = call.argument("unitId") as String? ?: ""
                    val requestId = call.argument("requestId") as String? ?: ""
                    bannerManager.destroy(unitId, requestId)
                    result.success(null)
                }

                AdropMethod.PLAY_BANNER -> {
                    val unitId = call.argument("unitId") as String? ?: ""
                    val requestId = call.argument("requestId") as String? ?: ""
                    bannerManager.play(unitId, requestId)
                    result.success(null)
                }

                AdropMethod.PAUSE_BANNER -> {
                    val unitId = call.argument("unitId") as String? ?: ""
                    val requestId = call.argument("requestId") as String? ?: ""
                    bannerManager.pause(unitId, requestId)
                    result.success(null)
                }

                AdropMethod.LOAD_AD -> {
                    if (context == null) {
                        result.error(AdropErrorCode.ERROR_CODE_INITIALIZE.name, "method call received before context initialized", null)
                        return
                    }
                    val adTypeIndex = call.argument("adType") as Int? ?: 0
                    if (adTypeIndex == AdType.Undefined.ordinal) {
                        result.error(AdropErrorCode.ERROR_CODE_INTERNAL.name, "AdType is undefined", "Expected adType enum index larger than 0")
                        return
                    }
                    val userId = call.argument("userId") as String?
                    val customData = call.argument("customData") as String?
                    val ssvOptions = if (userId != null || customData != null) {
                        ServerSideVerificationOptions(userId, customData)
                    } else null

                    adManager.load(
                        context!!,
                        AdType.values()[adTypeIndex],
                        call.argument("unitId") as String? ?: "",
                        call.argument("requestId") as String? ?: "",
                        call.argument("contextId") as String? ?: "",
                        call.argument("useCustomClick") as Boolean? ?: false,
                        call.argument("preferredAdChoicesPosition") as Int? ?: AdropAdChoicesPosition.TOP_RIGHT.value,
                        messenger,
                        ssvOptions
                    )
                    result.success(null)
                }

                AdropMethod.SHOW_AD -> {
                    if (activity == null) {
                        result.error(AdropErrorCode.ERROR_CODE_INITIALIZE.name, "method call received before activity initialized", null)
                        return
                    }
                    val adTypeIndex = call.argument("adType") as Int? ?: 0
                    if (adTypeIndex == AdType.Undefined.ordinal) {
                        result.error(AdropErrorCode.ERROR_CODE_INTERNAL.name, "AdType is undefined", "Expected adType enum index larger than 0")
                        return
                    }

                    val requestId = call.argument("requestId") as String? ?: ""

                    adManager.show(
                        AdType.values()[adTypeIndex],
                        requestId,
                        activity!!
                    )
                    result.success(null)
                }

                AdropMethod.CLOSE_AD -> {
                    val adTypeIndex = call.argument("adType") as Int? ?: 0
                    if (adTypeIndex == AdType.Undefined.ordinal) {
                        result.error(AdropErrorCode.ERROR_CODE_INTERNAL.name, "AdType is undefined", "Expected adType enum index larger than 0")
                        return
                    }

                    adManager.close(AdType.values()[adTypeIndex], call.argument("requestId") as String? ?: "")
                    result.success(null)
                }

                AdropMethod.CUSTOMIZE_AD -> {
                    val adTypeIndex = call.argument("adType") as Int? ?: 0
                    if (adTypeIndex == AdType.Undefined.ordinal) {
                        result.error(AdropErrorCode.ERROR_CODE_INTERNAL.name, "AdType is undefined", "Expected adType enum index larger than 0")
                        return
                    }

                    adManager.customize(
                        AdType.values()[adTypeIndex],
                        call.argument("requestId") as String? ?: "",
                        call.argument("data") as? Map<String, Any> ?: HashMap()
                        )
                    result.success(null)
                }

                AdropMethod.DISPOSE_AD -> {
                    val adTypeIndex = call.argument("adType") as Int? ?: 0
                    if (adTypeIndex == AdType.Undefined.ordinal) {
                        result.error(AdropErrorCode.ERROR_CODE_INTERNAL.name, "AdType is undefined", "Expected adType enum index larger than 0")
                        return
                    }
                    adManager.destroy(
                        AdType.values()[adTypeIndex],
                        call.argument("requestId") as String? ?: ""
                    )
                    result.success(null)
                }
                AdropMethod.PERFORM_CLICK -> {
                    nativeAdViewFactory.performClick(call.argument("requestId") as String? ?: "")
                    result.success(null)
                }

                AdropMethod.REQUEST_CONSENT_INFO_UPDATE -> {
                    consentManager.requestConsentInfoUpdate(activity, result)
                }

                AdropMethod.GET_CONSENT_STATUS -> {
                    consentManager.getConsentStatus(context, result)
                }

                AdropMethod.CAN_REQUEST_ADS -> {
                    consentManager.canRequestAds(context, result)
                }

                AdropMethod.RESET_CONSENT -> {
                    consentManager.reset(context, result)
                }

                AdropMethod.SET_CONSENT_DEBUG_SETTINGS -> {
                    val geographyValue = call.argument("geography") as Int? ?: 0
                    consentManager.setDebugSettings(context, geographyValue, result)
                }

                AdropMethod.GET_PRIVACY_OPTIONS_REQUIREMENT_STATUS -> {
                    consentManager.getPrivacyOptionsRequirementStatus(context, result)
                }

                AdropMethod.SHOW_PRIVACY_OPTIONS_FORM -> {
                    consentManager.showPrivacyOptionsForm(activity, result)
                }

                AdropMethod.REGISTER_WEB_VIEW -> {
                    val webViewId = call.argument("webViewId") as? Long
                        ?: call.argument<Int>("webViewId")?.toLong()
                    if (webViewId != null) {
                        registerWebView(webViewId)
                    }
                    result.success(null)
                }

                else -> result.notImplemented()
            }
        } catch (e: AdropError) {
            result.error(e.code, e.message, null)
        } catch (e: Exception) {
            e.printStackTrace()
            result.error("EXCEPTION", e.message, e.stackTraceToString())
        } catch (e: Error) {
            e.printStackTrace()
            result.error("ERROR", e.message, e.stackTraceToString())
        }
    }

    private fun registerWebView(webViewId: Long) {
        try {
            val externalApiClass = Class.forName(
                "io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi"
            )
            val getWebViewMethod = externalApiClass.getMethod(
                "getWebView",
                io.flutter.embedding.engine.FlutterEngine::class.java,
                Long::class.javaPrimitiveType
            )
            val engine = flutterPluginBinding?.flutterEngine ?: return
            val webView = getWebViewMethod.invoke(null, engine, webViewId) as? android.webkit.WebView
            if (webView != null) {
                Adrop.registerWebView(webView)
            }
        } catch (_: Throwable) {
            // Ignored if webview_flutter_android is not installed or API has changed
        }
    }

    /**
     * Context for preload requests. The pooled ad is requested with it, and some
     * mediation adapters fail to load without an Activity, so prefer the attached
     * Activity while it is alive (the pool also drops entries made with an Activity
     * once it is destroyed). Falls back to the application context — [activity] is
     * not cleared on detach, so a stale one is skipped here.
     */
    private fun preloadContext(): Context? =
        activity?.takeUnless { it.isFinishing || it.isDestroyed } ?: context

    @Throws(AdropError::class)
    private fun initialize(production: Boolean?, targetCountries: Array<String>? = null) {
        val context = context ?: return
        if (context is Application) {
            Adrop.initialize(context, production ?: false, targetCountries ?: arrayOf())
            return
        } else {
            throw AdropError(AdropErrorCode.ERROR_CODE_INITIALIZE)
        }
    }

    /** ActivityAware **/

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.activity = binding.activity
        this.context = binding.activity.applicationContext
    }

    override fun onDetachedFromActivityForConfigChanges() {
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        this.activity = binding.activity
        this.context = binding.activity.applicationContext
    }

    override fun onDetachedFromActivity() {
    }
}
