import 'package:permission_handler/permission_handler.dart';

enum MicPermission {
  granted,

  /// Not granted yet; asking again shows the system dialog.
  denied,

  /// "Don't ask again": the system dialog no longer appears, only Settings can fix it.
  permanentlyDenied,
}

abstract interface class MicPermissionGateway {
  Future<MicPermission> status();
  Future<MicPermission> request();
  Future<void> openSettings();
}

class SystemMicPermissionGateway implements MicPermissionGateway {
  static MicPermission _map(PermissionStatus s) {
    if (s.isGranted) return MicPermission.granted;
    if (s.isPermanentlyDenied) return MicPermission.permanentlyDenied;
    return MicPermission.denied;
  }

  @override
  Future<MicPermission> status() async =>
      _map(await Permission.microphone.status);

  @override
  Future<MicPermission> request() async =>
      _map(await Permission.microphone.request());

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }
}
