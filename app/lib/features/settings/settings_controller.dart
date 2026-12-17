import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/permissions.dart';
import '../../core/providers.dart';
import '../../core/settings_store.dart';

final settingsProvider = AsyncNotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() => ref.read(settingsStoreProvider).load();

  Future<void> change(AppSettings Function(AppSettings current) edit) async {
    final next = edit(state.value ?? const AppSettings());
    state = AsyncData(next);
    await ref.read(settingsStoreProvider).save(next);
  }
}

/// Current state of one runtime permission, for the settings page.
final permissionStateProvider = FutureProvider.autoDispose
    .family<PermissionState, AppPermission>(
      (ref, permission) => ref.read(permissionsProvider).status(permission),
    );

/// "Display over other apps" state, for the settings page.
final overlayAllowedProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.read(backgroundBridgeProvider).canShowOverlay(),
);
