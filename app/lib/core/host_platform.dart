import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the app runs. The phone build talks to its Kotlin side over a MethodChannel;
/// on a laptop the same Dart interfaces are backed by system commands instead.
enum HostPlatform {
  android,
  linux,
  windows;

  bool get isDesktop => this != HostPlatform.android;

  /// The real platform (anything that is neither Linux nor Windows behaves like the phone).
  static HostPlatform get current => Platform.isLinux
      ? HostPlatform.linux
      : Platform.isWindows
      ? HostPlatform.windows
      : HostPlatform.android;
}

/// `main()` sets the real platform. The default is the phone, so the existing tests
/// (which run on a Linux host) keep testing the Android behaviour unless they ask otherwise.
final hostPlatformProvider = Provider<HostPlatform>(
  (ref) => HostPlatform.android,
);
