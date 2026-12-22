## 1.19.0
- Update native SDK dependency range (Android: `[1.19, 1.20)`, iOS: `>= 1.19.0, < 1.20.0`). Update the backfill SDK to 1.19 as well. No Flutter API changes; this release changes how popup ads behave. Banner, native, interstitial and rewarded ads are unchanged
- Android: popup impressions now use the same rule as iOS — an ad counts once when at least 50% of it stays visible for 500 ms, including while the popup opens and closes. Previously an ad was counted 500 ms after the slide settled, however much of it was visible. Ads whose creative has not loaded or whose image failed are no longer counted. Impression counts can go up or down depending on the placement
- Android: only a short tap on an image popup is a click. Scrolling over the ad or long-pressing it no longer counts, so popup clicks may decrease. `onAdClicked` is now called on every tap, while the click is reported once per ad
- Android: when a popup ad fails to load, the same `AdropPopupAd` can be loaded again; previously `load()` failed with `ERROR_CODE_AD_LOAD_DUPLICATED`. Calling `show()` after a failed load reports `ERROR_CODE_AD_EMPTY` instead of opening a blank popup
- Android: if an image of the first popup ad cannot be loaded, `onAdFailedToReceive` is called with `ERROR_CODE_NETWORK`, matching iOS. Previously `onAdReceived` was called
- Android: when every received popup ad is hidden by "don't show again today", the error is `ERROR_CODE_AD_NO_FILL`, matching iOS. It was `ERROR_CODE_AD_EMPTY`
- Android: `close()` called while the popup is opening now closes it; previously it was ignored
- Android: a popup video plays only while its ad is visible, plays to the end after being touched, and continues where it stopped when the app returns from the background
- iOS: popup impressions include the time the ad is visible while the popup closes, so impression counts increase. An ad covered by a screen presented over the popup is not counted until that screen closes
- iOS: a second or later popup ad whose image arrives late is shown and counted, and one whose image failed is requested once more when it reaches the center
- iOS: `onAdImpression` is now called for a video ad that follows an image ad in a popup
- Android, iOS: `onAdImpression` can be called while the popup is closing, always before `onAdDidDismissFullScreen`. Touches are ignored while the popup closes
- Android, iOS: in `onAdVideoStart` and `onAdVideoEnd` of a popup, `txId`, `creativeId`, `campaignId` and `destinationURL` are those of the video that played. Previously they could belong to another ad in the same popup
- Android, iOS: if some ads in a popup have an empty creative, only those are left out and the rest are shown. `ERROR_CODE_AD_NO_FILL` is reported only when all of them are empty

## 1.18.0
- Update native SDK dependency range (Android: `[1.18, 1.19)`, iOS: `>= 1.18.0, < 1.19.0`). Update the backfill SDK to 1.18 as well
- iOS (CocoaPods): from 1.18.0, `adrop-ads` and `adrop-ads-backfill` are published to the [adrop-specs](https://github.com/OpenRhapsody/adrop-specs) spec repo instead of CocoaPods trunk. Add `source 'https://github.com/OpenRhapsody/adrop-specs.git'` and `source 'https://cdn.cocoapods.org/'` at the top of `ios/Podfile`, then run `cd ios && pod update adrop-ads` (add `adrop-ads-backfill` if you use it). Swift Package Manager is not affected
- iOS: the AdMob backfill 1.18.0 requires Google Mobile Ads SDK 13 (`>= 13.0, < 14`). If another plugin in the app pins Google Mobile Ads SDK 12 (for example `google_mobile_ads` 7.x or earlier), installation fails; upgrade that plugin, or stay on 1.17.x
- iOS: interstitial, rewarded and popup ads and the consent form are now presented from an app window scene — an active one first, then a foreground one, then any app window — preferring the window that hosts the Flutter view. Scenes that are not app windows (CarPlay, external displays) are skipped. Previously ads used the first connected scene and the consent form used the key window of any scene
- iOS: `show()` no longer returns silently when no app window is available; interstitial, rewarded and popup ads report `onAdFailedToShowFullScreen` with `ERROR_CODE_INTERNAL`. Showing an interstitial or rewarded ad while the app is in the background reports `onAdFailedToShowFullScreen` as before
- iOS: native SDK 1.18.0 includes the iPhone Duo and split view fixes — the bottom popup and full-screen ad controls stay within the safe area. With the AdMob backfill 1.18.0, backfill interstitial and rewarded ads also show in split view

## 1.17.0
- Added `AdropBannerView.preload(unitId:, adSize:)` and `AdropNativeAd.preload(unitId:, preferredAdChoicesPosition:)`. Call it before creating the ad view, and the AdMob backfill ad is loaded in advance; the next `load()` of the same unit that falls back to backfill attaches it without waiting for AdMob
- Preload only requests AdMob while the server reports that the app has no direct ads to serve (remote config `active: false`), in both production and test mode. Otherwise it completes with `PlatformException` code `ERROR_CODE_AD_PRELOAD_SKIPPED` and makes no AdMob request, so apps that also run direct campaigns are not affected. Right after install, an app key change or `setUID`, it is skipped until the first remote config arrives. The public test units are always skipped
- `await` the call inside `try`/`catch`, or for fire-and-forget append `.catchError((_) {})`. Every non-success outcome, including the skip, is thrown as a `PlatformException` whose `code` is the `AdropErrorCode` name; an un-awaited call without a handler reports each skip as an uncaught async error
- `ERROR_CODE_AD_NO_FILL` means the backfill module or the unit's AdMob mapping is missing; retry later, not in a loop. `ERROR_CODE_INTERNAL` means the request was dropped (e.g. the Android Activity was destroyed while loading)
- Android: a preloaded ad is dropped when the Activity that preloaded it is destroyed
- One ad is kept per slot: a banner must be loaded with the same `adSize` (if `adSize` is omitted (320x50), set `AdropBannerView.adSize = const Size(320, 50)` on the consuming banner), a native ad with the same `preferredAdChoicesPosition`. Calling it again for a filled slot does not refresh it. Up to 5 different slots per format are kept, each for 30 minutes
- Added `AdropErrorCode.preloadSkipped` (an exhaustive `switch` over `AdropErrorCode` without `default` needs the new case)
- Update native SDK dependency range (Android: `[1.17, 1.18)`, iOS: `>= 1.17.0, < 1.18.0`). Update the backfill SDK to 1.17 as well

## 1.16.0
- Added `AdropNativeProperties.extraAssets` — every media slot defined on a native unit, keyed by slot ID (`Map<String, AdropNativeAsset>`: `id`, `asset`, `creative`, `cover`, `type`, `isVideo`). Only multi-media (slot) creatives carry entries; single-media creatives, legacy responses and backfill ads return an empty map (read the primary media from the existing fields). Data only — per-slot rendering and tracking are up to the publisher
- Android: `AdropNativeProperties.callToAction` now returns the localized label for CTA keys (e.g. `view_details` → "View Details"), matching iOS. Empty values stay empty
- Popup ads are now shown in landscape on Android phones as well (previously `show()` failed with `ERROR_CODE_LANDSCAPE_UNSUPPORTED`, which is no longer returned). While shown, the popup follows the app's rotation and re-lays out in place instead of locking the screen to portrait
- Android: calling `show()` for a popup unit that is already on screen, even from another instance, now fails with `ERROR_CODE_AD_SHOWN`
- iOS: the bottom popup is now at most 420pt wide on landscape phones and full-screen iPad. Portrait phones and narrow iPad windows keep the window width
- Android: the native SDK now isolates exceptions in its callbacks and internal async paths so they cannot crash the app
- Update native SDK dependency range (Android: `[1.16, 1.17)`, iOS: `>= 1.16.0, < 1.17.0`). Update the backfill SDK to 1.16 as well

## 1.15.0
- Added privacy options to `AdropConsentManager` so users can change their consent later, e.g. from a "Privacy settings" entry in your settings screen
  - `getPrivacyOptionsRequirementStatus()` returns `AdropPrivacyOptionsRequirementStatus` (`unknown` / `required` / `notRequired`). When it is `required`, the entry point must be shown
  - `showPrivacyOptionsForm(listener)` shows the form and delivers the updated `AdropConsentResult` after the form closes. The change is applied to the SDK before the listener is called
  - Call `requestConsentInfoUpdate()` on every app launch, even when consent was already obtained. The requirement status stays `unknown` until it completes in the current session
- `reset()` is for testing only and must not be called in production code. It no longer marks the user as consented; the previous choice is kept until consent is determined again
- Android: `requestConsentInfoUpdate` now always calls the listener, even if the activity is finishing when the consent form closes (e.g. on rotation). Previously the listener could be skipped and the `Future` never completed
- Changes made in the privacy options form cover GDPR (TCF) consent. US state privacy opt-outs are not yet reflected
- Update native SDK dependency range (Android: `[1.15, 1.16)`, iOS: `>= 1.15.0, < 1.16.0`). Update the backfill SDK to 1.15 as well

## 1.14.0
- Added `externalUid` to `AdropAdValue` in `onPaidEvent` — the original value passed to `Adrop.setUID()`, or `null` if not set
- AdMob backfill banners may fire `onAdReceived` again when AdMob refreshes the creative
- Splash (native): the error code when no ad is available is now `ERROR_CODE_AD_INACTIVE` instead of `ERROR_CODE_AD_NO_FILL`
- Update native SDK dependency range (Android: `[1.14, 1.15)`, iOS: `>= 1.14.0, < 1.15.0`)

## 1.13.0
- Added Swift Package Manager support on iOS. The plugin now ships a Swift package alongside the podspec, so it builds under Flutter's SwiftPM integration (on by default since Flutter 3.44) with nothing to install, and continues to work with CocoaPods when SwiftPM is turned off
- AdMob backfill stays app-installed and must use the same dependency manager as the plugin — add `https://github.com/OpenRhapsody/adrop-ads-backfill-pod` in Xcode for SwiftPM, or `pod 'adrop-ads-backfill'` for CocoaPods. Mixing the two links the native SDK twice
- Added `onPaidEvent`, an impression-level ad revenue callback for AdMob backfill ads, on banner, native, interstitial and rewarded (including banner/native refresh). Adrop direct ads do not fire it
- The callback delivers the ad and an `AdropAdValue` (`network`, `adSourceName`, `valueMicros`, `currencyCode`, `precision`). The value is the ad provider's own gross estimate, not a settlement figure
- Update native SDK dependency range (Android: `[1.13, 1.14)`, iOS: `>= 1.13.0, < 1.14.0`)

## 1.12.0
- Update native SDK dependency range (Android: `[1.12, 1.13)`, iOS: `>= 1.12.0, < 1.13.0`)
- Fixed callback order on iOS interstitial/rewarded direct ads: `onAdImpression` is now fired after the ad is actually presented on screen (previously fired right after `show()`, which could arrive before `onAdShown`), with a duplicate-impression guard and detection of presentation failures
- Fixed banner backfill (AdMob) `AdView` leaks on Android: the backfill view is now fully released when the banner is disposed, when a refresh swaps the creative, and when a direct ad replaces a backfill ad
- Fixed banner teardown on iOS: a playing `<video>` element and its media session are now stopped when the banner is released, and the banner no longer resurrects (re-injecting the creative / re-counting impressions) after teardown

## 1.11.2
- Added `AdropNativeAd.dispose()` to release native ad resources (the underlying WebView and, for backfill ads, the AdMob native ad). Call it when the ad is no longer displayed; a disposed instance cannot be reused. Not disposing leaks the native WebView and can lead to OOM in feed-style screens
- Fixed native ad view leaks: the core native view is now destroyed on widget unmount (Android), and the platform-view registry no longer grows unbounded (Android/iOS)
- Fixed banner leaks: `dispose()` now destroys the underlying native banner, and stale event-handler references are released
- Behavior change: `dispose()` on interstitial/rewarded/popup ads now detaches the event handler, so a disposed ad no longer delivers callbacks and must not be reused — create a new instance instead

## 1.11.1
- Fixed missing impression tracking on backfill (AdMob) native ads by re-binding the platform view to the new native ad instance when a backfill ad is received
- Updated backfill SDK dependency range (Android: `[1.11, 1.12)`, iOS: `>= 1.11.0, < 1.12.0`)

## 1.11.0
- Added `Adrop.setMarketingConsent()` to set the user's marketing consent for push notification ad targeting
- Added `AdropAdChoicesPosition` enum and `preferredAdChoicesPosition` parameter to `AdropNativeAd` to hint the AdChoices icon position on AdMob backfill native ads
- Added `creativeType` getter (`'display'` / `'video'`) to all ad types
- Update native SDK dependency range (Android: `[1.11, 1.12)`, iOS: `>= 1.11.0, < 1.12.0`)

## 1.10.0
- Added video callbacks (`onAdVideoStart`, `onAdVideoEnd`) for Banner, Native, Popup ads
- Update native SDK dependency range (Android: `[1.10, 1.11)`, iOS: `>= 1.10.0, < 1.11.0`)

## 1.9.1
- Added `Adrop.registerWebView()` API for WebView registration
- Fixed native ad click handling improvement

## 1.9.0
- Update native SDK dependency range (Android: `[1.9, 1.10)`, iOS: `>= 1.9.0, < 1.10.0`)

## 1.8.0
- Added `AdropMetrics.sendEvent()` method with typed `Map<String, dynamic>` params support
- Deprecated `AdropMetrics.logEvent()` in favor of `sendEvent()`

## 1.7.4
- [Android] Added `close()` method and back button support for `AdropInterstitialAd`

## 1.7.3
- Added `BrowserTarget` support to control how ad destination URLs open (`external` for system browser, `internal` for in-app browser)
- Added `browserTarget` property to all ad types (`AdropBannerView`, `AdropInterstitialAd`, `AdropNativeAd`, `AdropPopupAd`, `AdropRewardedAd`)

## 1.7.2
- Added User Messaging Platform (UMP) support for GDPR consent management on Android and iOS

## 1.7.1
- Support video ad
- Update dependencies
- Add gesture recognizers to UIKitView
- Fix Android and iOS useCustomClick functionality
- Added error code for backfill ad load failures

## 1.7.0
- Added backfill ad support: Automatically serves network ads when Adrop direct ads fail to load
- Added `Adrop.setTheme()` method to control ad display theme (light, dark, auto)
- Support for performance template in `AdropPopupAd`

## 1.2.0
- Added `close()` method to `AdropPopupAd` for programmatic ad dismissal
- Enhanced ad metadata with `txId` and `campaignId` for all ad types (`AdropBannerView`, `AdropInterstitialAd`, `AdropNativeAd`, `AdropPopupAd`, `AdropRewardedAd`)
- **Breaking Change**: Updated `AdropAdEventCallback` signature to provide comprehensive metadata instead of just `creativeId`
  - Before: `void Function(String unitId, String? creativeId)`
  - After: `void Function(String unitId, Map<String, dynamic>? metadata)`
  - Metadata includes: `creativeId`, `txId`, `campaignId`, `requestId`, `destinationURL`, `creativeSizeWidth`, `creativeSizeHeight`

## 1.1.8
- Improved gesture handling for `AdropBannerView` to prevent touch event conflicts with scrollable parent views
- Fixed iOS banner scroll interference issue by implementing proper gesture recognizers

## 1.1.7
- Enhanced layout rendering stability for `AdropBannerView`
- Enabled support for `useCustomClick` in `AdropNativeAd` to handle manual click events

## 1.1.6
- Fix the issue where the `onAdClicked` of the `AdropNativeAd` is not being called. 

## 1.1.5
- Android: Improved stability of `AdropNativeAdView`

## 1.1.4
- Added `AdropBannerView`, `AdropNativeAd` to support creative size

## 1.1.3
- Updated `AdropBannerView` mapping key to ensure unique native view identification and prevent conflicts in multiple view instances.

## 1.1.2
- Close `AdropPopupAd` when the ad called `dispose`

## 1.1.1
- Support preview ads using adId

## 1.1.0
- Support for multiple templates in `AdropPopupAd`
- [iOS] Resolved overlapping issue between Flutter platform view and `AdropPopupAd`

## 1.0.4
- Support `creative` in `AdropNativeProperties` for displaying CTA 

## 1.0.3
- Updated **dependency configuration**:
  `implementation 'io.adrop:adrop-ads'` -> `api 'io.adrop:adrop-ads'`

## 1.0.2
- use `Color.value` in `AdropPopupAd`

## 1.0.1
- Support `Adrop.setUID` for consistent web and app targeting
- Add the `destinationURL` property to the `AdropNativeProperties` class. 

## 1.0.0
- Support Adrop 1.0.0
- `AdropMetrics.properties()` for getting user properties 

## 0.7.0
- Support `AdropNativeAd`
- [iOS] Support enable to use in-app browser

## 0.6.1
- [iOS] Support `useInAppBrowser`

## 0.6.0
- Support property types - `String`, `int`, `double`, `bool`
- Callback for creative id
- Deprecated `AdropNavigatorObserver`

## 0.5.2
- Add error code: Account usage limit exceeded 

## 0.5.1
- Update sdk

## 0.5.0
- Add `AdropPopupAd`
- Support Splash Ad
- Target countries

## 0.4.2
- Add `AdropNavigatorObserver` to measure the frequency of ad impressions

## 0.4.1
- Add `AdropMetrics`
- `setProperty` for setting a user property
- `logEvent` for logging custom event

## 0.4.0
- [iOS] Privacy Policy Update (Effective from May 1, 2024)

## 0.3.1
- Support adrop-ads version dynamically

## 0.3.0
- Add `AdropInterstitialAd`
- Add `AdropRewardedAd`

## 0.2.9
- AdropBannerView dispose

## 0.2.8
- flutter 3.3.0

## 0.2.7
- [Android] minSdkVersion 23
- [iOS] 13.0
- Add AdropBannerView
- Deprecated `AdropBannerController`, `AdropBanner`

## 0.2.6
- [iOS] initialize
- check production level

## 0.2.5
- API Documentation

## 0.2.3
- Support kotlin 1.7.10 or higher

## 0.2.1
- Update sdk

## 0.2.0
- Network update

## 0.1.1
- Update use ios sdk 

## 0.1.0+1
- `adrop_ads_flutter` release
