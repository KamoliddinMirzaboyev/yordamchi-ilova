import 'dart:async';

import 'package:nlu/nlu.dart' show Contact;

import '../background_bridge.dart';
import '../contacts_repository.dart';
import '../dialer.dart';
import '../message_reader.dart';
import '../permissions.dart';
import '../sms_sender.dart';

/// Laptops have no runtime permission dialogs: the microphone is simply there. Contacts, calls,
/// SMS and notifications belong to the phone and stay "not granted".
class DesktopPermissionsGateway implements PermissionsGateway {
  const DesktopPermissionsGateway();

  @override
  Future<PermissionState> status(AppPermission permission) async =>
      permission == AppPermission.microphone
      ? PermissionState.granted
      : PermissionState.denied;

  @override
  Future<PermissionState> request(AppPermission permission) =>
      status(permission);

  @override
  Future<void> openSettings() async {}
}

/// No phone book on a laptop.
class NoContactsRepository implements ContactsRepository {
  const NoContactsRepository();

  @override
  Future<List<Contact>> loadAll() async => const [];
}

class NoDialer implements Dialer {
  const NoDialer();

  @override
  Future<bool> call(String number) async => false;
}

class NoSmsSender implements SmsSender {
  const NoSmsSender();

  @override
  Future<bool> send(String number, String text) async => false;

  @override
  Future<bool> compose(String number, String text) async => false;
}

class NoMessageReader implements MessageReader {
  const NoMessageReader();

  @override
  Future<bool> isEnabled() async => false;

  @override
  Future<void> openSettings() async {}

  @override
  Future<List<IncomingMessage>> recent() async => const [];
}

/// The laptop window is the "service": it runs while the app is open. There is no notification,
/// lock-screen card or battery setting; the heartbeat that drives the assistant's watchdog
/// comes from a timer instead of the Android service.
class DesktopBridgeBase implements BackgroundBridge {
  DesktopBridgeBase({this.tickEvery = const Duration(seconds: 5)});

  final Duration tickEvery;
  final _ticks = StreamController<void>.broadcast();
  Timer? _timer;

  @override
  Future<List<double>?> lastLocation() async => null;

  @override
  Stream<String> get triggers => const Stream.empty();

  @override
  Stream<void> get dismissals => const Stream.empty();

  @override
  Stream<void> get stopPressed => const Stream.empty();

  @override
  Stream<void> get ticks => _ticks.stream;

  @override
  Future<bool> startService() async {
    _timer ??= Timer.periodic(tickEvery, (_) => _ticks.add(null));
    return true;
  }

  @override
  Future<void> stopService() async {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Future<bool> isRunning() async => _timer != null;

  @override
  Future<void> updateStatus({
    required String title,
    required String text,
  }) async {}

  @override
  Future<void> wakeScreen() async {}

  @override
  Future<bool> otherAppRecording() async => false;

  @override
  Future<void> openBatterySettings() async {}

  @override
  Future<bool> isIgnoringBattery() async => true;

  @override
  Future<void> requestIgnoreBattery() async {}

  @override
  Future<bool> canShowOverlay() async => false;

  @override
  Future<void> openOverlaySettings() async {}

  @override
  Future<void> overlayShow({
    required String status,
    required String text,
    required OverlayMode mode,
  }) async {}

  @override
  Future<void> overlayLevel(double level) async {}

  @override
  Future<void> overlayHide() async {}

  void dispose() {
    _timer?.cancel();
    unawaited(_ticks.close());
  }
}

/// Without a card (tests, headless runs).
class DesktopBackgroundBridge extends DesktopBridgeBase {
  DesktopBackgroundBridge({super.tickEvery});
}
