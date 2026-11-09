class AdropMethod {
  static const initialize = "initialize";
  static const setUID = "setUid";
  static const setTheme = "setTheme";
  static const loadBanner = "loadBanner";
  static const loadsBanner = "loadsBanner";
  static const loadsNative = "loadsNative";
  static const preloadBanner = "preloadBanner";
  static const preloadNative = "preloadNative";
  static const disposeBanner = "disposeBanner";
  static const playBanner = "playBanner";
  static const pauseBanner = "pauseBanner";

  static const loadAd = "loadAd";
  static const showAd = "showAd";
  static const closeAd = "closeAd";
  static const customizeAd = "customizeAd";
  static const disposeAd = "disposeAd";

  static const setProperty = "setProperty";
  static const getProperty = "getProperty";
  static const logEvent = "logEvent";
  static const sendEvent = "sendEvent";
  static const pageTrack = "pageTrack";
  static const pageAttach = "pageAttach";

  static const performClick = "performClick";
  static const registerWebView = "registerWebView";
  static const setMarketingConsent = "setMarketingConsent";

  // Consent methods
  static const requestConsentInfoUpdate = "requestConsentInfoUpdate";
  static const getConsentStatus = "getConsentStatus";
  static const canRequestAds = "canRequestAds";
  static const resetConsent = "resetConsent";
  static const setConsentDebugSettings = "setConsentDebugSettings";
  static const getPrivacyOptionsRequirementStatus =
      "getPrivacyOptionsRequirementStatus";
  static const showPrivacyOptionsForm = "showPrivacyOptionsForm";

  static const didReceiveAd = "onAdReceived";
  static const didClickAd = "onAdClicked";
  static const didFailToReceiveAd = "onAdFailedToReceive";

  static const didDismissFullScreen = "onAdDidDismissFullScreen";
  static const didPresentFullScreen = "onAdDidPresentFullScreen";
  static const didFailedToShowFullScreen = "onAdFailedToShowFullScreen";
  static const didImpression = "onAdImpression";
  static const willDismissFullScreen = "onAdWillDismissFullScreen";
  static const willPresentFullScreen = "onAdWillPresentFullScreen";
  static const didHandleEarnReward = "handleEarnReward";
  static const didBackButtonPressed = "onAdBackButtonPressed";
  static const didVideoStart = "onAdVideoStart";
  static const didVideoEnd = "onAdVideoEnd";
  static const didPaidEvent = "onPaidEvent";
}
