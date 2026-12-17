import 'package:flutter/services.dart';

import 'dialer.dart' show cleanNumber;

/// Sends a text message through the phone's own SMS service. Needs SEND_SMS (checked by the caller).
abstract interface class SmsSender {
  /// True when the system accepted the message for sending (delivery is not tracked).
  Future<bool> send(String number, String text);

  /// Opens the SMS app with the text ready; the user presses "send" (the Google Play build).
  Future<bool> compose(String number, String text);
}

class MethodChannelSmsSender implements SmsSender {
  static const _channel = MethodChannel('uz.yordamchi/background');

  @override
  Future<bool> compose(String number, String text) async {
    final clean = cleanNumber(number);
    if (clean.isEmpty || text.trim().isEmpty) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('composeSms', {
            'number': clean,
            'text': text,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<bool> send(String number, String text) async {
    final clean = cleanNumber(number);
    if (clean.isEmpty || text.trim().isEmpty) {
      return false;
    }
    try {
      return await _channel.invokeMethod<bool>('sendSms', {
            'number': clean,
            'text': text,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
