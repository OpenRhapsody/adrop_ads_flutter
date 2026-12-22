# Adrop Ads Example - Flutter

Flutter에서 [Adrop Ads SDK](https://adrop.io)를 연동하는 예제 앱입니다.

[![pub package](https://img.shields.io/pub/v/adrop_ads_flutter)](https://pub.dev/packages/adrop_ads_flutter)
[![pub points](https://img.shields.io/pub/points/adrop_ads_flutter)](https://pub.dev/packages/adrop_ads_flutter/score)
[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android-blue)](https://pub.dev/packages/adrop_ads_flutter)
[![License](https://img.shields.io/github/license/OpenRhapsody/adrop_ads_flutter)](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/LICENSE)

Language: [English](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/README.md) | 한국어

## 시작하기

- [Adrop 콘솔](https://console.adrop.io) - 앱 등록 및 광고 단위 ID 발급
- [Adrop 개발자 문서](https://docs.adrop.io/ko/sdk/flutter) - SDK 연동 및 고급 기능
- [테스트 광고 단위 ID](https://docs.adrop.io/ko/sdk#테스트-환경) - 개발 중 테스트용 ID

## 예제

### Adrop Ads

| 광고 형식   | 예제 |
|---------|------|
| 배너      | [banner_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/banner_example.dart) |
| 전면      | [interstitial_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/interstitial_example.dart) |
| 보상형     | [rewarded_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/rewarded_example.dart) |
| 팝업      | [popup_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/popup_example.dart) |
| 네이티브    | [native_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/native_example.dart) |

### 타겟팅

|          | 예제 |
|----------|------|
| 속성 & 이벤트 | [property_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/property_example.dart) |

### 개인정보 & 동의

> **참고**: 동의 관리 기능은 [AdropAdsBackfill](https://docs.adrop.io/ko/sdk/flutter/backfill) 모듈이 필요합니다.

|                   | 예제 |
|-------------------|------|
| 동의 관리 (GDPR/CCPA) | [consent_example.dart](https://github.com/OpenRhapsody/adrop_ads_flutter/blob/master/example/lib/views/consent_example.dart) |

## 실행 방법

### 1. 저장소 클론

```bash
git clone https://github.com/OpenRhapsody/adrop_ads_flutter.git
```

### 2. example 디렉토리로 이동

```bash
cd adrop_ads_flutter/example
```

### 3. 의존성 설치

```bash
flutter pub get
```

### 4. 설정 파일 추가

[Adrop 콘솔](https://adrop.io)에서 `adrop_service.json`을 다운로드하고 다음 경로에 배치합니다:

#### Android
```
android/app/src/main/assets/adrop_service.json
```

#### iOS
> **중요**: iOS의 경우, `adrop_service.json`을 Xcode를 통해 추가해야 합니다.
>
> 1. Xcode에서 `ios/Runner.xcworkspace`를 엽니다
> 2. `Runner` 폴더를 우클릭하고 "Add Files to Runner..."를 선택합니다
> 3. `adrop_service.json`을 선택하고 "Copy items if needed"가 체크되어 있는지 확인합니다
> 4. 파일이 Runner 타겟에 추가되었는지 확인합니다

### 5. iOS 의존성 설치

플러그인은 Swift package와 podspec을 모두 제공하므로 어느 의존성 관리자든 사용할 수 있습니다.

**Swift Package Manager** (Flutter 3.44부터 기본 활성화): 별도로 설치할 것이 없습니다. 네이티브 `AdropAds` SDK는 빌드 시 자동으로 받아옵니다.

**CocoaPods** (SwiftPM을 끈 경우). Flutter 3.44 이상에서는 먼저 SwiftPM을 끄세요:

```yaml
# pubspec.yaml — Flutter 3.44+
flutter:
  config:
    enable-swift-package-manager: false
```

```bash
cd ios && pod install && cd ..
```

> **CocoaPods source (1.18.0부터 필수)**: 1.18.0부터 `adrop-ads`와 `adrop-ads-backfill`은 CocoaPods trunk 대신 [adrop-specs](https://github.com/OpenRhapsody/adrop-specs) spec 저장소에 배포됩니다. 앱의 `ios/Podfile` 맨 위에 다음 두 줄을 추가하세요 (1.18.0 이전 버전에서 미리 추가해도 문제없습니다):
>
> ```ruby
> source 'https://github.com/OpenRhapsody/adrop-specs.git'
> source 'https://cdn.cocoapods.org/'
> ```
>
> - 두 줄 모두 필요합니다. Podfile에 `source`가 하나라도 지정되면 CocoaPods는 trunk를 자동으로 추가하지 않는데, 다른 pod(Google Mobile Ads 포함)는 여전히 trunk에서 받아오기 때문입니다.
> - Podfile에 이미 `source 'https://github.com/CocoaPods/Specs.git'`가 있다면 첫 번째 줄만 추가하세요.
> - Podfile을 변경할 때마다(이 두 줄을 추가하는 경우 포함) `pod install`을 실행하고 갱신된 `Podfile.lock`을 커밋하세요 — 그렇지 않으면 `pod install --deployment`를 실행하는 CI가 실패합니다.
> - 업그레이드할 때는 `cd ios && pod update adrop-ads`를 실행하세요 (`adrop-ads-backfill`을 사용한다면 함께 추가). `pod install`만 실행하면 `Podfile.lock`에 기록된 버전과 source가 그대로 유지됩니다. `pod install`이 "… required a higher minimum deployment target"을 출력하거나 `flutter build ios`가 해당 pod이 "requires a higher minimum iOS deployment version than the plugin's reported minimum version"이라고 하면, deployment target 문제가 아니라 lock 때문입니다 — 위의 `pod update`를 실행하세요.
> - Add-to-app: 호스트 앱의 Podfile에 추가하세요.

> AdMob backfill 은 선택 사항이며, 플러그인이 아니라 앱에서 직접 추가합니다:
> - Swift Package Manager: Xcode 에서 Runner 타겟에 `https://github.com/OpenRhapsody/adrop-ads-backfill-pod` 를 추가합니다
> - CocoaPods: `ios/Podfile` 에 `pod 'adrop-ads-backfill'` 을 추가합니다
>
> backfill 은 의존성 관리자 하나만 선택하세요 — 플러그인이 SwiftPM 으로 해석되는 상태에서 CocoaPods 로 추가하면 네이티브 SDK 가 이중으로 링크되어 `Multiple commands produce '.../AdropAds.framework'` 오류로 빌드가 실패합니다.

> **Swift Package Manager로 backfill을 쓸 때 빌드 설정 (필수)**: 앱에 다음 두 설정을 추가하세요. CocoaPods는 필요한 설정을 자동으로 적용하므로, CocoaPods에서 SwiftPM으로 옮길 때는 직접 추가해야 합니다.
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
> - `-ObjC`가 없으면 앱이 실행 직후 크래시하거나, backfill 미디에이션 네트워크가 앱에 포함되지 않습니다.
> - `STRIP_STYLE = non-global`이 없으면 개발 중에는 정상 동작하지만 TestFlight·App Store 빌드에서 실행 직후 크래시합니다 (`symbol not found in flat namespace '_GADAdLoaderAdTypeNative'`). 출시 전에 TestFlight 빌드로 확인하세요.

### 6. 빌드 및 실행

```bash
flutter run
```
