import 'package:permission_handler/permission_handler.dart';

/// Runtime permissions the app asks for. More are added here as features arrive
/// (phone call, notifications...).
enum AppPermission { microphone, contacts, notifications, phone, sms, location }

enum PermissionState {
  granted,

  /// Not granted yet; asking again shows the system dialog.
  denied,

  /// "Don't ask again": the system dialog no longer appears, only Settings can fix it.
  permanentlyDenied,
}

abstract interface class PermissionsGateway {
  Future<PermissionState> status(AppPermission permission);
  Future<PermissionState> request(AppPermission permission);
  Future<void> openSettings();
}

class SystemPermissionsGateway implements PermissionsGateway {
  static Permission _native(AppPermission p) => switch (p) {
    AppPermission.microphone => Permission.microphone,
    AppPermission.contacts => Permission.contacts,
    AppPermission.notifications => Permission.notification,
    AppPermission.phone => Permission.phone,
    AppPermission.sms => Permission.sms,
    AppPermission.location => Permission.locationWhenInUse,
  };

  static PermissionState _map(PermissionStatus s) {
    if (s.isGranted) {
      return PermissionState.granted;
    }
    if (s.isPermanentlyDenied) {
      return PermissionState.permanentlyDenied;
    }
    return PermissionState.denied;
  }

  @override
  Future<PermissionState> status(AppPermission permission) async =>
      _map(await _native(permission).status);

  @override
  Future<PermissionState> request(AppPermission permission) async =>
      _map(await _native(permission).request());

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }
}
