// KAN-1066: Live Activities ship enabled; the provider must hand out the real
// platform bridge on iOS/Android (the stub stays for web, see kIsWeb guard).

import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/services/live_activity/live_activity_providers.dart';
import 'package:dabbler/services/live_activity/live_activity_service.dart';
import 'package:dabbler/services/live_activity/live_activity_service_mobile.dart';
import 'package:dabbler/services/live_activity/live_activity_service_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the flag is on for launch', () {
    expect(FeatureFlags.liveActivities, isTrue);
  });

  // With the flag on, the provider no longer forces the stub: it returns
  // whatever the platform factory gives (the channel on iOS/Android; the stub
  // on a desktop test host).
  test('off web, the provider returns the platform implementation', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final service = container.read(liveActivityServiceProvider);
    expect(service.runtimeType, LiveActivityService.platform().runtimeType);
  });

  test('the platform factory picks the channel only on iOS/Android', () {
    final service = LiveActivityService.platform();
    if (Platform.isIOS || Platform.isAndroid) {
      expect(service, isA<ChannelLiveActivityService>());
    } else {
      expect(service, isA<StubLiveActivityService>());
    }
  });
}
