import 'dart:async';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Alignment;
// The 0.5.x-style API: the same calls on Windows and Linux (X11/XWayland).
// ignore_for_file: deprecated_member_use
import 'package:window_manager/legacy.dart';

import '../background_bridge.dart' show OverlayMode;

/// What the small assistant card shows.
class OverlayCard {
  const OverlayCard({
    required this.status,
    required this.text,
    required this.mode,
  });

  final String status;
  final String text;
  final OverlayMode mode;
}

/// The window that turns into the card. A fake replaces it in tests.
abstract interface class OverlayWindow {
  /// Makes the window a small borderless card in the top right corner, above other windows,
  /// without taking the keyboard focus from what the user is doing.
  Future<void> showCard();

  /// Gives the window back its normal look, size and place.
  Future<void> hideCard();

  /// The main window gained (true) or lost (false) the keyboard focus.
  Stream<bool> get focusChanges;

  /// The window is on screen, not minimized and has the focus: the user is looking at it.
  Future<bool> isInFront();
}

class NoOverlayWindow implements OverlayWindow {
  const NoOverlayWindow();

  @override
  Future<void> showCard() async {}

  @override
  Future<void> hideCard() async {}

  @override
  Stream<bool> get focusChanges => const Stream.empty();

  @override
  Future<bool> isInFront() async => true;
}

/// The card size (logical pixels) and the gap to the screen corner.
const cardSize = Size(380, 200);
const cardMargin = 12.0;

class WindowManagerOverlayWindow with WindowListener implements OverlayWindow {
  WindowManagerOverlayWindow() {
    windowManager.addListener(this);
  }

  final _focus = StreamController<bool>.broadcast();
  bool _card = false;
  Rect? _bounds;
  bool _wasMinimized = false;
  bool _wasMaximized = false;
  bool _wasHidden = false;

  /// After a card the window goes back to the tray instead of staying on screen.
  bool returnToTray = false;

  @override
  Stream<bool> get focusChanges => _focus.stream;

  @override
  Future<bool> isInFront() async {
    try {
      final w = windowManager;
      return await w.isVisible() &&
          !await w.isMinimized() &&
          await w.isFocused();
    } on Object {
      return true;
    }
  }

  @override
  void onWindowFocus() => _focus.add(true);

  @override
  void onWindowBlur() => _focus.add(false);

  /// Start-up, before the first frame.
  static Future<void> initialize() => windowManager.ensureInitialized();

  /// Top right of the screen the mouse is on, inside the work area (below the top bar).
  Future<Offset> _corner() async {
    final p = await calcWindowPosition(cardSize, Alignment.topRight);
    return Offset(p.dx - cardMargin, p.dy + cardMargin);
  }

  /// show and hide run one after the other: a new card arriving while the last one is still
  /// being put away used to leave the window half way (small, or hidden).
  Future<void> _queue = Future.value();

  Future<void> _serial(Future<void> Function() job) {
    final next = _queue.then((_) => job()).catchError((Object _) {});
    _queue = next;
    return next;
  }

  @override
  Future<void> showCard() => _serial(_showCard);

  @override
  Future<void> hideCard() => _serial(_hideCard);

  Future<void> _showCard() async {
    if (_card) return;
    _card = true;
    try {
      final w = windowManager;
      _wasMinimized = await w.isMinimized();
      _wasMaximized = await w.isMaximized();
      if (_wasMinimized) await w.restore();
      if (_wasMaximized) await w.unmaximize();
      _bounds = await w.getBounds();
      // Change the look while the window is hidden, so the user does not see it jump around.
      final wasVisible = await w.isVisible();
      _wasHidden = !wasVisible;
      if (wasVisible) await w.hide();
      await w.setMinimumSize(const Size(100, 100));
      await w.setAsFrameless();
      await w.setHasShadow(false);
      await w.setSkipTaskbar(true);
      await w.setAlwaysOnTop(true);
      final target = Rect.fromPoints(
        await _corner(),
        await _corner() + Offset(cardSize.width, cardSize.height),
      );
      await w.setBounds(target);
      await w.show(inactive: true);
      // The window manager applies size and place a little after show(): say it again until it
      // has taken them.
      for (var i = 0; i < 6; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        final now = await w.getBounds();
        if ((now.left - target.left).abs() < 3 &&
            (now.top - target.top).abs() < 3 &&
            (now.width - target.width).abs() < 3 &&
            (now.height - target.height).abs() < 3) {
          break;
        }
        await w.setBounds(target);
      }
    } on Object catch (e) {
      debugPrint('overlay window: $e');
    }
  }

  Future<void> _hideCard() async {
    if (!_card) return;
    _card = false;
    try {
      final w = windowManager;
      await w.setAlwaysOnTop(false);
      await w.setSkipTaskbar(false);
      await w.setTitleBarStyle(TitleBarStyle.normal);
      await w.setHasShadow(true);
      final b = _bounds;
      if (b != null) {
        await w.setSize(b.size);
        await w.setPosition(b.topLeft);
      }
      if (_wasMaximized) await w.maximize();
      if (_wasMinimized) await w.minimize();
      // It came up from the tray for the card only: go back there.
      if (_wasHidden || returnToTray) await w.hide();
    } on Object catch (e) {
      debugPrint('overlay window: $e');
    }
  }
}
