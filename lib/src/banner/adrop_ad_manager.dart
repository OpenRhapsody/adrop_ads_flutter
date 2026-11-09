import 'package:flutter/services.dart';
import '../adrop_error_code.dart';
import '../banner/adrop_banner_view.dart';
import '../bridge/adrop_channel.dart';
import '../bridge/adrop_method.dart';
import '../model/adrop_ad_value.dart';
import '../model/creative_size.dart';

final AdropAdManager adropAdManager =
    AdropAdManager(AdropChannel.invokeChannel);

class AdropAdManager {
  final MethodChannel _invokeChannel;
  final Map<String, AdropBannerView> _loadedAds = <String, AdropBannerView>{};
  final Map<String, CreativeSize> _creativeSizes = <String, CreativeSize>{};

  AdropAdManager(String channelName)
      : _invokeChannel = MethodChannel(channelName) {
    _invokeChannel.setMethodCallHandler((call) async {
      var args = call.arguments;
      var unitId = args["unitId"] ?? "";
      var creativeId = args["creativeId"] ?? "";
      var requestId = args["requestId"] ?? "";
      var txId = args["txId"] ?? "";
      var campaignId = args["campaignId"] ?? "";
      var destinationURL = args["destinationURL"] ?? "";
      var key = "${unitId}_$requestId";

      if (args['creativeSizeWidth'] != null &&
          args['creativeSizeHeight'] != null) {
        _creativeSizes[key] = CreativeSize(
          width: args['creativeSizeWidth'],
          height: args['creativeSizeHeight'],
        );
      }

      var metadata = {
        'creativeId': creativeId,
        'txId': txId,
        'campaignId': campaignId,
        // Slot identifier — with loads() the same unitId fills multiple
        // banners sharing one listener, so callbacks need it to tell slots
        // apart. Harmless on the singular path.
        'requestId': requestId,
        'destinationURL': destinationURL,
        'browserTarget': args['browserTarget'],
        'creativeType': args['creativeType'] ?? 'display',
      };

      switch (call.method) {
        case AdropMethod.didReceiveAd:
          _loadedAds[key]?.listener?.onAdReceived?.call(unitId, metadata);
          break;
        case AdropMethod.didClickAd:
          _loadedAds[key]?.listener?.onAdClicked?.call(unitId, metadata);
          break;
        case AdropMethod.didImpression:
          _loadedAds[key]?.listener?.onAdImpression?.call(unitId, metadata);
          break;
        case AdropMethod.didFailToReceiveAd:
          _loadedAds[key]
              ?.listener
              ?.onAdFailedToReceive
              ?.call(unitId, AdropErrorCode.getByCode(args["error"]));
          break;
        case AdropMethod.didVideoStart:
          _loadedAds[key]?.listener?.onAdVideoStart?.call(unitId);
          break;
        case AdropMethod.didVideoEnd:
          _loadedAds[key]?.listener?.onAdVideoEnd?.call(unitId);
          break;
        case AdropMethod.didPaidEvent:
          final valueMap = args['value'];
          if (valueMap is Map) {
            _loadedAds[key]
                ?.listener
                ?.onPaidEvent
                ?.call(unitId, AdropAdValue.fromMap(valueMap));
          }
          break;
      }
    });
  }

  /// Invokes the native batch load. Returns the raw response map:
  /// `{ 'requestIds': List<String>, 'ads': List<Map> }`.
  Future<dynamic> invokeLoadsBanners(
      String unitId, List<String> requestIds, String? contextId) async {
    return await _invokeChannel.invokeMethod(AdropMethod.loadsBanner, {
      'unitId': unitId,
      'requestIds': requestIds,
      'contextId': contextId ?? '',
    });
  }

  /// Invokes the native backfill banner preload. Completes once the native
  /// preload succeeded; otherwise throws a [PlatformException] whose `code` is
  /// an [AdropErrorCode] name. No contextId is sent — the bridge always uses
  /// the empty one.
  Future<void> invokePreloadBanner(
      String unitId, double? width, double? height) async {
    await _invokeChannel.invokeMethod(AdropMethod.preloadBanner, {
      'unitId': unitId,
      'width': width,
      'height': height,
    });
  }

  /// Registers a banner returned by the batch path so the existing event
  /// dispatch (keyed `{unitId}_{requestId}`) and [dispose] work unchanged,
  /// and seeds [getCreativeSize] from the batch response (the singular
  /// onAdReceived event never fires on this path).
  void registerPreloadedBanner(
      AdropBannerView banner, String requestId, Map? metadata) {
    final key = "${banner.unitId}_$requestId";
    _loadedAds[key] = banner;
    final width = metadata?['creativeSizeWidth'];
    final height = metadata?['creativeSizeHeight'];
    if (width != null && height != null) {
      _creativeSizes[key] = CreativeSize(width: width, height: height);
    }
  }

  Future<void> load(AdropBannerView banner, String requestId) async {
    _loadedAds["${banner.unitId}_$requestId"] = banner;
    return await _invokeChannel.invokeMethod(AdropMethod.loadBanner, {
      'unitId': banner.unitId,
      'requestId': requestId,
      'contextId': banner.contextId ?? '',
      'width': banner.adSize?.width,
      'height': banner.adSize?.height,
    });
  }

  Future<void> dispose(AdropBannerView banner, String requestId) async {
    _loadedAds.remove("${banner.unitId}_$requestId");
    _creativeSizes.remove("${banner.unitId}_$requestId");
    return await _invokeChannel.invokeMethod(AdropMethod.disposeBanner,
        {'unitId': banner.unitId, 'requestId': requestId});
  }

  Future<void> play(AdropBannerView banner, String requestId) async {
    return await _invokeChannel.invokeMethod(AdropMethod.playBanner,
        {'unitId': banner.unitId, 'requestId': requestId});
  }

  Future<void> pause(AdropBannerView banner, String requestId) async {
    return await _invokeChannel.invokeMethod(AdropMethod.pauseBanner,
        {'unitId': banner.unitId, 'requestId': requestId});
  }

  CreativeSize? getCreativeSize(AdropBannerView banner, String requestId) {
    return _creativeSizes["${banner.unitId}_$requestId"];
  }
}
