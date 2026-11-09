import 'package:adrop_ads_flutter/adrop_ads_flutter.dart';
import 'package:adrop_ads_flutter/src/bridge/adrop_channel.dart';
import 'package:adrop_ads_flutter/src/bridge/adrop_method.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const bannerUnitId = 'PUBLIC_TEST_UNIT_ID_320_50';
  const nativeUnitId = 'PUBLIC_TEST_UNIT_ID_NATIVE';
  const invokeChannel = MethodChannel(AdropChannel.invokeChannel);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// Records every call on the shared invoke channel and answers each with
  /// [respond] (default: success with null, like the native bridges).
  List<MethodCall> mockInvokeChannel(
      [Future<Object?> Function(MethodCall call)? respond]) {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(invokeChannel, (call) async {
      calls.add(call);
      return respond == null ? null : await respond(call);
    });
    return calls;
  }

  Matcher platformExceptionWithCode(String code) =>
      isA<PlatformException>().having((e) => e.code, 'code', code);

  tearDown(() {
    messenger.setMockMethodCallHandler(invokeChannel, null);
  });

  group('AdropBannerView.preload', () {
    test('sends unitId and adSize, and no contextId', () async {
      final calls = mockInvokeChannel();

      await AdropBannerView.preload(
          unitId: bannerUnitId, adSize: const Size(320, 50));

      expect(calls, hasLength(1));
      expect(calls.single.method, AdropMethod.preloadBanner);
      expect(Map<Object?, Object?>.from(calls.single.arguments), {
        'unitId': bannerUnitId,
        'width': 320.0,
        'height': 50.0,
      });
    });

    test('sends null width and height when adSize is omitted', () async {
      final calls = mockInvokeChannel();

      await AdropBannerView.preload(unitId: bannerUnitId);

      final args = Map<Object?, Object?>.from(calls.single.arguments);
      expect(args['width'], isNull);
      expect(args['height'], isNull);
      expect(args.containsKey('contextId'), isFalse);
    });

    test('completes when the native preload succeeds', () async {
      mockInvokeChannel();

      await expectLater(
          AdropBannerView.preload(unitId: bannerUnitId), completes);
    });

    test('throws the native error code; skipped maps to preloadSkipped',
        () async {
      mockInvokeChannel((_) async =>
          throw PlatformException(code: 'ERROR_CODE_AD_PRELOAD_SKIPPED'));

      try {
        await AdropBannerView.preload(unitId: bannerUnitId);
        fail('preload should throw when skipped');
      } on PlatformException catch (e) {
        expect(e.code, 'ERROR_CODE_AD_PRELOAD_SKIPPED');
        expect(AdropErrorCode.getByCode(e.code), AdropErrorCode.preloadSkipped);
      }
    });

    test('passes other failure codes through unchanged', () async {
      mockInvokeChannel((_) async =>
          throw PlatformException(code: 'ERROR_CODE_AD_BACKFILL_NO_FILL'));

      await expectLater(AdropBannerView.preload(unitId: bannerUnitId),
          throwsA(platformExceptionWithCode('ERROR_CODE_AD_BACKFILL_NO_FILL')));
    });
  });

  group('AdropNativeAd.preload', () {
    test('sends unitId and the default topRight position, and no contextId',
        () async {
      final calls = mockInvokeChannel();

      await AdropNativeAd.preload(unitId: nativeUnitId);

      expect(calls, hasLength(1));
      expect(calls.single.method, AdropMethod.preloadNative);
      expect(Map<Object?, Object?>.from(calls.single.arguments), {
        'unitId': nativeUnitId,
        'preferredAdChoicesPosition': AdropAdChoicesPosition.topRight.value,
      });
    });

    test('sends the requested AdChoices position value', () async {
      final calls = mockInvokeChannel();

      await AdropNativeAd.preload(
        unitId: nativeUnitId,
        preferredAdChoicesPosition: AdropAdChoicesPosition.bottomLeft,
      );

      expect(calls.single.arguments['preferredAdChoicesPosition'], 2);
    });

    test('completes when the native preload succeeds', () async {
      mockInvokeChannel();

      await expectLater(AdropNativeAd.preload(unitId: nativeUnitId), completes);
    });

    test('throws the native error code; skipped maps to preloadSkipped',
        () async {
      mockInvokeChannel((_) async =>
          throw PlatformException(code: 'ERROR_CODE_AD_PRELOAD_SKIPPED'));

      try {
        await AdropNativeAd.preload(unitId: nativeUnitId);
        fail('preload should throw when skipped');
      } on PlatformException catch (e) {
        expect(AdropErrorCode.getByCode(e.code), AdropErrorCode.preloadSkipped);
      }
    });

    test('passes other failure codes through unchanged', () async {
      mockInvokeChannel(
          (_) async => throw PlatformException(code: 'ERROR_CODE_AD_NO_FILL'));

      await expectLater(AdropNativeAd.preload(unitId: nativeUnitId),
          throwsA(platformExceptionWithCode('ERROR_CODE_AD_NO_FILL')));
    });
  });
}
