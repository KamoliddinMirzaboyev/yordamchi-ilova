import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

import '../background_bridge.dart';
import 'desktop_stubs.dart';
import 'overlay_window.dart';

/// State of the laptop's assistant card, shared by the bridge (which the assistant talks to)
/// and the widgets (which draw it).
class DesktopOverlay {
  DesktopOverlay({
    OverlayWindow? window,
    this.linger = const Duration(milliseconds: 1800),
    bool poll = false,
  }) : window = window ?? const NoOverlayWindow() {
    _focusSub = this.window.focusChanges.listen((f) => _focused = f);
    // Focus events alone are not enough: a window that appears at login, or comes back from
    // the tray, may never report one, and the card would then not show. Ask the window.
    if (poll) {
      _poll = Timer.periodic(const Duration(milliseconds: 300), (_) async {
        _focused = await this.window.isInFront();
      });
    }
  }

  final OverlayWindow window;

  /// How long the answer stays on the card after the assistant says it is done.
  final Duration linger;

  /// What the card shows; null while hidden.
  final card = ValueNotifier<OverlayCard?>(null);

  /// Microphone loudness 0..1.
  final level = ValueNotifier<double>(0);

  StreamSubscription<bool>? _focusSub;
  bool _focused = true;
  Timer? _hideTimer;
  Timer? _poll;

  /// The main window is in front: the card is not needed and the assistant does not use it.
  bool get mainWindowVisible => _focused && card.value == null && !_alwaysCard;

  /// Testing aid: `KOMA_ASIST_ALWAYS_CARD=1` answers on the card even with the window in front.
  static final _alwaysCard =
      Platform.environment['KOMA_ASIST_ALWAYS_CARD'] == '1';

  Future<void> show(OverlayCard c) async {
    _hideTimer?.cancel();
    _hideTimer = null;
    final first = card.value == null;
    card.value = c;
    if (first) {
      await window.showCard();
    }
  }

  /// Hides the card after [linger], so a short answer ("Wi-Fi yoqildi") can be read.
  void hideSoon() {
    if (card.value == null) return;
    _hideTimer?.cancel();
    _hideTimer = Timer(linger, hideNow);
  }

  Future<void> hideNow() async {
    _hideTimer?.cancel();
    _hideTimer = null;
    if (card.value == null) return;
    card.value = null;
    level.value = 0;
    await window.hideCard();
  }

  void dispose() {
    _hideTimer?.cancel();
    _poll?.cancel();
    unawaited(_focusSub?.cancel());
    card.dispose();
    level.dispose();
  }
}

/// The laptop has no foreground service: the window is the assistant. Its "service" is a
/// heartbeat for the watchdog, and the card over other windows is the [DesktopOverlay].
class DesktopCardBridge extends DesktopBridgeBase {
  DesktopCardBridge(this.overlay, {super.tickEvery});

  final DesktopOverlay overlay;

  @override
  Future<bool> canShowOverlay() async => true;

  @override
  Future<void> overlayShow({
    required String status,
    required String text,
    required OverlayMode mode,
  }) => overlay.show(OverlayCard(status: status, text: text, mode: mode));

  @override
  Future<void> overlayLevel(double level) async => overlay.level.value = level;

  @override
  Future<void> overlayHide() async => overlay.hideSoon();
}
