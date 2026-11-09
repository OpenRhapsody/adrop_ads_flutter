import 'package:adrop_ads_flutter/adrop_ads_flutter.dart';
import 'package:adrop_ads_flutter/src/bridge/adrop_channel.dart';
import 'package:adrop_ads_flutter/src/bridge/adrop_method.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// contextId must reach the native request on every banner/native entry point
/// (singular load and batch loads), and fall back to '' when omitted — the
/// native SDKs treat '' as "no context".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const unitId = 'PUBLIC_TEST_UNIT_ID';
  const contextId = 'ctx-sports';
  const invokeChannel = MethodChannel(AdropChannel.invokeChannel);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(invokeChannel, (call) async {
      calls.add(call);
      if (call.method == AdropMethod.loadsBanner ||
          call.method == AdropMethod.loadsNative) {
        final ids = List<String>.from(call.arguments['requestIds']);
        return {
          'requestIds': ids.sublist(0, 1),
          'ads': [<String, Object?>{}],
        };
      }
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(invokeChannel, null);
  });

  Object? sentContextId(String method) =>
      calls.singleWhere((c) => c.method == method).arguments['contextId'];

  group('AdropBannerView', () {
    test('load forwards contextId', () async {
      final banner = AdropBannerView(unitId: unitId, contextId: contextId);
      expect(banner.contextId, contextId);
      await banner.load();
      expect(sentContextId(AdropMethod.loadBanner), contextId);
    });

    test('load sends empty contextId when omitted', () async {
      await AdropBannerView(unitId: unitId).load();
      expect(sentContextId(AdropMethod.loadBanner), '');
    });

    test('loads forwards contextId and keeps it on returned views', () async {
      final views =
          await AdropBannerView.loads(unitId: unitId, contextId: contextId);
      expect(sentContextId(AdropMethod.loadsBanner), contextId);
      expect(views.single.contextId, contextId);
    });

    test('loads sends empty contextId when omitted', () async {
      await AdropBannerView.loads(unitId: unitId);
      expect(sentContextId(AdropMethod.loadsBanner), '');
    });
  });

  group('AdropNativeAd', () {
    test('load forwards contextId', () async {
      final ad = AdropNativeAd(unitId: unitId, contextId: contextId);
      expect(ad.contextId, contextId);
      await ad.load();
      expect(sentContextId(AdropMethod.loadAd), contextId);
    });

    test('load sends empty contextId when omitted', () async {
      await AdropNativeAd(unitId: unitId).load();
      expect(sentContextId(AdropMethod.loadAd), '');
    });

    test('loads forwards contextId and keeps it on returned ads', () async {
      final ads =
          await AdropNativeAd.loads(unitId: unitId, contextId: contextId);
      expect(sentContextId(AdropMethod.loadsNative), contextId);
      expect(ads.single.contextId, contextId);
    });

    test('loads sends empty contextId when omitted', () async {
      await AdropNativeAd.loads(unitId: unitId);
      expect(sentContextId(AdropMethod.loadsNative), '');
    });
  });
}
