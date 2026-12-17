import 'package:flutter/services.dart';

/// Places a phone call. Needs CALL_PHONE (checked by the caller).
abstract interface class Dialer {
  /// Returns false when the system refused to start the call.
  Future<bool> call(String number);
}

/// Keeps what a phone can dial: digits and a leading "+" ("+998 90 123-45-67" -> "+998901234567").
String cleanNumber(String number) {
  final t = number.trim();
  final digits = t.replaceAll(RegExp(r'[^0-9]'), '');
  return t.startsWith('+') ? '+$digits' : digits;
}

class MethodChannelDialer implements Dialer {
  static const _channel = MethodChannel('uz.yordamchi/background');

  @override
  Future<bool> call(String number) async {
    final clean = cleanNumber(number);
    if (clean.isEmpty) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('call', {'number': clean}) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
