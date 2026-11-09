import 'package:adrop_ads_flutter/adrop_ads_flutter.dart';
import 'package:adrop_ads_flutter/src/utils/id.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../bridge/adrop_channel.dart';
import '../model/call_create_ad.dart';
import '../utils/loads_batch.dart';
import 'adrop_ad_manager.dart';

// ignore: must_be_immutable
class AdropBannerView extends StatelessWidget {
  final String unitId;

  /// Optional context ID sent with the ad request for contextual targeting.
  final String? contextId;

  final AdropBannerListener? listener;

  /// Optional fixed size for the banner view (width, height)
  Size? adSize;

  final String _requestId;

  CreativeSize? get creativeSize =>
      adropAdManager.getCreativeSize(this, _requestId);

  /// Identifies this banner instance. With [loads] the same unitId can fill
  /// multiple slots — compare the `requestId` entry in a listener callback's
  /// metadata against this value to tell which slot fired.
  String get requestId => _requestId;

  /// Banner view class responsible for displaying banner ads to the user.
  ///
  /// [unitId] required Ad unit ID
  /// [contextId] optional context ID for contextual targeting
  /// [listener] optional invoked when the banner received, failed to receive and clicked
  AdropBannerView(
      {super.key, required this.unitId, this.contextId, this.listener})
      : _requestId = nanoid();

  /// Wraps a banner already loaded natively by [loads]; binds this widget to
  /// the pre-assigned [requestId] instead of minting a new one.
  ///
  /// Keyed by requestId: PlatformViewLink/UiKitView freeze their
  /// creationParams when the platform view is created, so a keyless widget
  /// reused at the same list position (e.g. a second loads() replacing the
  /// list) would keep rendering the previous — already disposed — banner.
  /// The key forces the element to be recreated instead.
  AdropBannerView._preloaded(
      {required this.unitId,
      required String requestId,
      this.contextId,
      this.listener})
      : _requestId = requestId,
        super(key: ValueKey(requestId));

  /// Loads up to 5 banners with a single network request and returns them as
  /// ready-to-mount widgets. Do NOT call [load] on the returned widgets — they
  /// are already loaded (a second load would issue another network request).
  ///
  /// The returned widgets are re-attachable: unmounting (e.g. a ListView
  /// recycling an off-screen item) only detaches the native view, and
  /// remounting re-binds it. The native banner lives until you call [dispose]
  /// on it — each returned widget owns a WebView (~5-15 MB), so dispose every
  /// one of them when the screen goes away, even those never mounted.
  ///
  /// [contextId] is sent with the batch request for contextual targeting.
  ///
  /// [listener] is shared by all returned banners; use the `requestId` entry
  /// in the callback metadata (see [requestId]) to tell slots apart.
  ///
  /// Throws a [PlatformException] whose `code` is an [AdropErrorCode] name
  /// (e.g. `ERROR_CODE_AD_NO_FILL` when nothing filled).
  static Future<List<AdropBannerView>> loads({
    required String unitId,
    String? contextId,
    AdropBannerListener? listener,
  }) async {
    final requestIds = List.generate(maxLoadsBatch, (_) => nanoid());
    final response =
        await adropAdManager.invokeLoadsBanners(unitId, requestIds, contextId);
    final map = response is Map ? response : const {};
    final filledIds = (map['requestIds'] as List?)?.cast<String>() ?? const [];
    final metas = map['ads'] as List? ?? const [];

    final views = <AdropBannerView>[];
    for (var i = 0; i < filledIds.length; i++) {
      final view = AdropBannerView._preloaded(
        unitId: unitId,
        requestId: filledIds[i],
        contextId: contextId,
        listener: listener,
      );
      adropAdManager.registerPreloadedBanner(
          view, filledIds[i], i < metas.length ? metas[i] as Map? : null);
      views.add(view);
    }
    return views;
  }

  /// Preloads a **backfill (AdMob)** banner into an in-memory pool so that a
  /// later [load] of the same [unitId] **and the same size** that falls back to
  /// backfill shows it without waiting for the AdMob round trip. The direct ad
  /// request of that [load] still runs first — preload never changes which ad
  /// wins.
  ///
  /// Completes when the banner is preloaded. Every other outcome throws a
  /// [PlatformException] whose `code` is an [AdropErrorCode] name
  /// (`AdropErrorCode.getByCode(e.code)`), so always `await` it inside
  /// `try`/`catch` (or add `catchError`):
  /// - `ERROR_CODE_AD_PRELOAD_SKIPPED` — the app has direct ads to serve (or
  ///   that is not known yet), so no AdMob request was made. This is the
  ///   normal result for apps with direct campaigns; call [preload] again right
  ///   before the next screen. Public test units always skip.
  /// - `ERROR_CODE_AD_NO_FILL` — no backfill module, or no AdMob mapping for
  ///   the unit yet (e.g. right after `Adrop.initialize`). Retry later (e.g.
  ///   before the next screen), not in a loop: without the backfill module it
  ///   never changes.
  /// - `ERROR_CODE_AD_BACKFILL_NO_FILL` — AdMob had no ad.
  /// - `ERROR_CODE_INTERNAL` — the request was dropped (e.g. on Android the
  ///   Activity was destroyed while the ad was loading); retry later.
  /// - `ERROR_CODE_INVALID_UNIT` / `ERROR_CODE_INITIALIZE`. On a device outside
  ///   the target countries, Android reports `ERROR_CODE_INITIALIZE` and iOS
  ///   `ERROR_CODE_AD_NO_FILL`.
  ///
  /// [adSize] is the slot size in logical pixels; `null` means 320x50. The
  /// pool is keyed by the unit **and** this size, so give the banner that will
  /// consume it the same [AdropBannerView.adSize] before calling [load];
  /// otherwise the preloaded ad is left in the pool and [load] requests AdMob
  /// as usual. Laying the banner out at this size without setting
  /// [AdropBannerView.adSize] is not enough on Android: the measured size can
  /// resolve 1dp smaller on some screen densities.
  /// If [adSize] is omitted (320x50), set
  /// `AdropBannerView.adSize = const Size(320, 50)` on the consuming banner.
  ///
  /// Calling again for the same unit and size does not send another request:
  /// it completes again if the ad is ready, or joins the in-flight request. It
  /// is **not** a refresh. One ad per slot (unit and size), at most 5 slots per
  /// format (the oldest is dropped beyond that); entries expire after 30
  /// minutes. Completion means
  /// the preload finished — a [load] that was already waiting may have taken
  /// it.
  ///
  /// On Android the ad is requested with the current Activity (some mediation
  /// networks require one) and is dropped when that Activity is destroyed.
  /// A Flutter banner is created without an Activity, so [load] is not
  /// restricted to the Activity that preloaded. A call from another Activity,
  /// or after a consent change, replaces the slot with a new request.
  static Future<void> preload({
    required String unitId,
    Size? adSize,
  }) {
    return adropAdManager.invokePreloadBanner(
        unitId, adSize?.width, adSize?.height);
  }

  @override
  Widget build(BuildContext context) {
    final creationParams = CallCreateAd(unitId: unitId, requestId: _requestId);

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return PlatformViewLink(
            viewType: AdropChannel.bannerEventListenerChannel,
            surfaceFactory: (context, controller) {
              return AndroidViewSurface(
                controller: controller as AndroidViewController,
                gestureRecognizers: {
                  Factory<OneSequenceGestureRecognizer>(
                      () => PanGestureRecognizer())
                },
                hitTestBehavior: PlatformViewHitTestBehavior.opaque,
              );
            },
            onCreatePlatformView: (params) {
              return PlatformViewsService.initSurfaceAndroidView(
                id: params.id,
                viewType: AdropChannel.bannerEventListenerChannel,
                layoutDirection: TextDirection.ltr,
                creationParams: creationParams.toJson(),
                creationParamsCodec: const StandardMessageCodec(),
              )
                ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
                ..create();
            });
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: AdropChannel.bannerEventListenerChannel,
          creationParams: creationParams.toJson(),
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: (_) {},
          gestureRecognizers: {
            Factory<OneSequenceGestureRecognizer>(() => PanGestureRecognizer())
          },
          hitTestBehavior: PlatformViewHitTestBehavior.opaque,
        );
      default:
        return Text('$defaultTargetPlatform is not yet supported');
    }
  }

  /// Requests an ad from Adrop using the Ad unit ID of the AdropBannerView.
  Future<void> load() async {
    return await adropAdManager.load(this, _requestId);
  }

  /// Invoked when dispose() is called on the corresponding AdropBannerView
  Future<void> dispose() async {
    return await adropAdManager.dispose(this, _requestId);
  }

  /// Starts or resumes playback of the video banner ad.
  Future<void> play() async {
    return await adropAdManager.play(this, _requestId);
  }

  /// Pauses playback of the video banner ad.
  Future<void> pause() async {
    return await adropAdManager.pause(this, _requestId);
  }
}
