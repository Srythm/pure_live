import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pure_live/core/platform/mobile_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
