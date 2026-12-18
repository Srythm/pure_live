import 'dart:ui' show Size;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/core/platform/mobile_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  bool canLock(Size display, double ratio, Size view, double viewRatio) =>
      MobileManager.canLockAndroidOrientation(
        displaySize: display,
        displayRatio: ratio,
        viewSize: view,
        viewRatio: viewRatio,
      );

  test('invalid metrics never grant a lock without a usable small view', () {
    const missing = Size(-1, -1);
    expect(canLock(missing, -1, Size.zero, 0), isFalse);
    expect(canLock(missing, -1, const Size(1080, 2400), 3), isTrue);
    expect(canLock(const Size(1800, 2400), 3, const Size(1080, 2400), 3), isFalse);
    expect(canLock(const Size(1797, 2400), 3, Size.zero, 0), isTrue);
    expect(canLock(missing, double.nan, missing, double.infinity), isFalse);
  });

  test('K Pad first fullscreen back and subsequent room exit both restore FULL_USER', () async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    for (final leaving in [false, true]) {
      await MobileManager.restoreExitOrientation(
        isAndroid: true,
        leavingLiveRoom: leaving,
        canLockOrientation: canLock(const Size(-1, -1), -1, const Size(3008, 1880), 2.8125),
        restorePortrait: () async => fail('Tablet should never request portrait'),
      );
    }
    expect(calls, hasLength(2));
    for (final call in calls) {
      expect(call.method, 'SystemChrome.setPreferredOrientations');
      expect(call.arguments, unorderedEquals(DeviceOrientation.values.map((o) => o.toString())));
    }
  });

  for (final android in [true, false]) {
    for (final leaving in [true, false]) {
      test('orientation on exit: android=$android, leavingLiveRoom=$leaving', () async {
        final calls = <MethodCall>[];
        final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          calls.add(call);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
        await MobileManager.restoreExitOrientation(
          isAndroid: android,
          leavingLiveRoom: leaving,
          canLockOrientation: true,
          restorePortrait: () => SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
        );
        expect(calls.single.method, 'SystemChrome.setPreferredOrientations');
        expect(calls.single.arguments, [
          'DeviceOrientation.portraitUp',
          if (android && leaving) ...[
            'DeviceOrientation.portraitDown',
            'DeviceOrientation.landscapeLeft',
            'DeviceOrientation.landscapeRight',
          ],
        ]);
      });
    }
  }
}
