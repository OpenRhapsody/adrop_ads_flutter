# Adrop Ads - Flutter

Adrop ads plugin for Flutter

[![pub package](https://img.shields.io/pub/v/adrop_ads_flutter)](https://pub.dev/packages/adrop_ads_flutter)
[![pub points](https://img.shields.io/pub/points/adrop_ads_flutter)](https://pub.dev/packages/adrop_ads_flutter/score)
[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android-blue)](https://pub.dev/packages/adrop_ads_flutter)
[![License](https://img.shields.io/github/license/OpenRhapsody/adrop_ads_flutter)](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/LICENSE)

Language: English | [한국어](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/README.ko.md)

## Getting Started

- [Adrop Console](https://console.adrop.io) - Register your app and issue ad unit IDs
- [Adrop Developer Docs](https://docs.adrop.io/sdk/flutter) - SDK integration and advanced features
- [Test Ad Unit IDs](https://docs.adrop.io/sdk#test-environment) - Use test IDs during development

## Examples

### Adrop Ads

| Ad Format    | Example |
|--------------|---------|
| Banner       | [banner_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/banner_example.dart) |
| Interstitial | [interstitial_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/interstitial_example.dart) |
| Rewarded     | [rewarded_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/rewarded_example.dart) |
| Popup        | [popup_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/popup_example.dart) |
| Native       | [native_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/native_example.dart) |

### Targeting

|                  | Example |
|------------------|---------|
| Property & Event | [property_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/property_example.dart) |

### Privacy & Consent

> **Note**: Consent features require [AdropAdsBackfill](https://docs.adrop.io/sdk/flutter/backfill) module.

|                     | Example |
|---------------------|---------|
| Consent (GDPR/CCPA) | [consent_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/consent_example.dart) |

## How to Run Examples

### 1. Clone the repository

```bash
git clone https://github.com/OpenRhapsody/adrop_ads_flutter.git
```

### 2. Navigate to the example directory

```bash
cd adrop_ads_flutter/example
```

### 3. Install dependencies

```bash
flutter pub get
```

### 4. Add configuration file

Download `adrop_service.json` from [Adrop Console](https://adrop.io) and place it in:

#### Android
```
android/app/src/main/assets/adrop_service.json
```

#### iOS
> **Important**: For iOS, you must add `adrop_service.json` through Xcode.
>
> 1. Open `ios/Runner.xcworkspace` in Xcode
> 2. Right-click on the `Runner` folder and select "Add Files to Runner..."
> 3. Select `adrop_service.json` and ensure "Copy items if needed" is checked
> 4. Make sure the file is added to the Runner target

### 5. Install iOS dependencies

The plugin ships both a Swift package and a podspec, so either dependency manager works.

**Swift Package Manager** (on by default since Flutter 3.44): nothing to install. The native `AdropAds` SDK is resolved when you build.

**CocoaPods** (when SwiftPM is turned off). With Flutter 3.44 or later, turn SwiftPM off first:

```yaml
# pubspec.yaml — Flutter 3.44+
flutter:
  config:
    enable-swift-package-manager: false
```

```bash
cd ios && pod install && cd ..
```

> **CocoaPods source (required from 1.18.0)**: from 1.18.0, `adrop-ads` and `adrop-ads-backfill` are published to the [adrop-specs](https://github.com/OpenRhapsody/adrop-specs) spec repo instead of CocoaPods trunk. Add both lines at the top of your app's `ios/Podfile` (adding them before 1.18.0 is harmless):
>
> ```ruby
> source 'https://github.com/OpenRhapsody/adrop-specs.git'
> source 'https://cdn.cocoapods.org/'
> ```
>
> - Both lines are needed. Once a Podfile lists any `source`, CocoaPods stops adding trunk on its own, and the other pods (including Google Mobile Ads) still come from trunk.
> - If your Podfile already has `source 'https://github.com/CocoaPods/Specs.git'`, add only the first line.
> - Whenever you change the Podfile (including adding these lines), run `pod install` and commit the updated `Podfile.lock` — CI that runs `pod install --deployment` fails otherwise.
> - When upgrading, run `cd ios && pod update adrop-ads` (add `adrop-ads-backfill` if you use it). `pod install` alone keeps the versions and sources recorded in `Podfile.lock`. If `pod install` reports "… required a higher minimum deployment target" (or `flutter build ios` says the pod "requires a higher minimum iOS deployment version than the plugin's reported minimum version"), that is the lock, not your deployment target — run the `pod update` above.
> - Add-to-app: put the lines in the host app's Podfile.

> AdMob backfill is optional and is added by the app, not by the plugin:
> - Swift Package Manager: add `https://github.com/OpenRhapsody/adrop-ads-backfill-pod` to the Runner target in Xcode
> - CocoaPods: add `pod 'adrop-ads-backfill'` to `ios/Podfile`
>
> Pick one dependency manager for backfill — adding it through CocoaPods while the plugin resolves through SwiftPM links the native SDK twice, and the build fails with `Multiple commands produce '.../AdropAds.framework'`.

> **Build settings for backfill with Swift Package Manager (required)**: add both settings to your app. CocoaPods applies the required settings for you, so add them yourself when you move from CocoaPods to SwiftPM.
>
> ```
> // ios/Flutter/Debug.xcconfig
> OTHER_LDFLAGS = $(inherited) -ObjC
>
> // ios/Flutter/Release.xcconfig
> OTHER_LDFLAGS = $(inherited) -ObjC
> STRIP_STYLE = non-global
> ```
>
> - Without `-ObjC`, the app crashes on launch, or the backfill mediation networks are left out of the app.
> - Without `STRIP_STYLE = non-global`, the app works during development but crashes on launch in TestFlight and App Store builds (`symbol not found in flat namespace '_GADAdLoaderAdTypeNative'`). Check a TestFlight build before you release.

### 6. Build and run

```bash
flutter run
```
