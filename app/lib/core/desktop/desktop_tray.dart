import 'dart:async';

import 'package:flutter/foundation.dart';
// The 0.5.x-style APIs: the same calls on Windows and Linux.
// ignore_for_file: deprecated_member_use
import 'package:tray_manager/legacy.dart';
import 'package:window_manager/legacy.dart';

/// What the tray icon says about the assistant: always visible, so the user can tell at a glance
/// whether it is listening, has heard "Hey Jimi" or is working on a command.
enum TrayState { off, armed, heard, busy }

/// Texts of the tray menu (Uzbek).
class TrayTexts {
  const TrayTexts({
    required this.tooltip,
    required this.open,
    required this.listening,
    required this.quit,
    required this.states,
  });

  /// Tooltip per [TrayState].
  final Map<TrayState, String> states;

  final String tooltip;
  final String open;
  final String listening;
  final String quit;
}

/// The tray icon that keeps the assistant running when the window is closed.
///
/// Closing the window only hides it: "Hey Jimi" keeps being heard and the card keeps showing.
/// The menu switches listening on and off, brings the window back and quits for good.
class DesktopTray with TrayListener, WindowListener {
  DesktopTray({
    required this.texts,
    required this.isListening,
    required this.setListening,
  });

  final TrayTexts texts;
  final bool Function() isListening;
  final Future<void> Function(bool on) setListening;

  bool _trayOk = false;
  TrayState? _state;

  bool get available => _trayOk;

  static String iconFor(TrayState s) => switch (s) {
    TrayState.off => 'assets/desktop/tray_off.png',
    TrayState.armed => 'assets/desktop/tray_armed.png',
    TrayState.heard => 'assets/desktop/tray_heard.png',
    TrayState.busy => 'assets/desktop/tray_busy.png',
  };

  /// Changes the colour of the icon and its tooltip.
  Future<void> setState(TrayState s) async {
    if (!_trayOk || s == _state) return;
    _state = s;
    try {
      await trayManager.setIcon(iconFor(s));
      await trayManager.setToolTip(texts.states[s] ?? texts.tooltip);
    } on Object catch (e) {
      debugPrint('tray state: $e');
    }
  }

  Future<void> init({required String iconPath}) async {
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    try {
      trayManager.addListener(this);
      await trayManager.setIcon(iconPath);
      _state = null;
      await trayManager.setToolTip(texts.tooltip);
      _trayOk = true;
      await refresh();
    } on Object catch (e) {
      // No tray on this desktop (GNOME without the AppIndicator extension): closing the window
      // then minimizes it instead, so it can still be found in the dock.
      debugPrint('tray unavailable: $e');
    }
  }

  /// Rebuilds the menu with the current listening state.
  Future<void> refresh() async {
    if (!_trayOk) return;
    await trayManager.setContextMenu(
      Menu(
        items: [
          MenuItem(key: 'open', label: texts.open),
          MenuItem(
            key: 'listen',
            label: texts.listening,
            type: 'checkbox',
            checked: isListening(),
          ),
          MenuItem.separator(),
          MenuItem(key: 'quit', label: texts.quit),
        ],
      ),
    );
  }

  Future<void> showWindow() async {
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  void onTrayIconMouseDown() => unawaited(showWindow());

  @override
  void onTrayIconRightMouseDown() => unawaited(trayManager.popUpContextMenu());

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'open':
        unawaited(showWindow());
      case 'listen':
        unawaited(setListening(!isListening()).then((_) => refresh()));
      case 'quit':
        unawaited(quit());
    }
  }

  @override
  void onWindowClose() {
    unawaited(_trayOk ? windowManager.hide() : windowManager.minimize());
  }

  Future<void> quit() async {
    await trayManager.destroy();
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }
}
