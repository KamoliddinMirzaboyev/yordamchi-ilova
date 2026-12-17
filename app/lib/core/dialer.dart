import 'package:flutter/services.dart';

/// Places a phone call. Needs CALL_PHONE (checked by the caller).
abstract interface class Dialer {
  /// Returns false when the system refused to start the call.
  Future<bool> call(String number);
}

class MethodChannelDialer implements Dialer {
  static const _channel = MethodChannel('uz.yordamchi/background');

  @override
  Future<bool> call(String number) async {
    try {
      return await _channel.invokeMethod<bool>('call', {'number': number}) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
