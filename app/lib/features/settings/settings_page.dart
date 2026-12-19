import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nlu/nlu.dart' show cities, cityById;
import 'package:material_ui/material_ui.dart';

import '../../core/permissions.dart';
import '../../core/providers.dart';
import '../../core/settings_store.dart';
import '../../l10n/app_localizations.dart';
import '../assistant/assistant_controller.dart';
import '../background/background_coordinator.dart';
import '../help/help_page.dart';
import '../onboarding/onboarding_page.dart';
import 'settings_controller.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// The user may have changed a permission in the system Settings: re-read it on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(permissionStateProvider);
      ref.invalidate(overlayAllowedProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider).value ?? const AppSettings();
    final controller = ref.read(settingsProvider.notifier);
    final desktop = ref.watch(hostPlatformProvider).isDesktop;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          _Section(l10n.settingsSectionRecognition),
          ListTile(
            title: Text(l10n.settingsLanguage),
            subtitle: Text(l10n.settingsLanguageHelp),
          ),
          RadioGroup<String>(
            groupValue: settings.asrLanguage,
            onChanged: (v) {
              if (v != null) {
                controller.change((s) => s.copyWith(asrLanguage: v));
              }
            },
            child: Column(
              children: [
                for (final code in asrLanguages)
                  RadioListTile<String>(
                    value: code,
                    title: Text(_languageLabel(l10n, code)),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            title: Text(l10n.settingsAutoStop),
            subtitle: Text(l10n.settingsAutoStopHelp),
            value: settings.autoStopOnEndOfTurn,
            onChanged: (v) =>
                controller.change((s) => s.copyWith(autoStopOnEndOfTurn: v)),
          ),
          _Section(l10n.settingsSectionDisplay),
          SwitchListTile(
            title: Text(l10n.settingsDebugInfo),
            subtitle: Text(l10n.settingsDebugInfoHelp),
            value: settings.showDebugInfo,
            onChanged: (v) =>
                controller.change((s) => s.copyWith(showDebugInfo: v)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.my_location_outlined),
            title: Text(l10n.settingsLocation),
            subtitle: Text(l10n.settingsLocationHelp),
            value: settings.useLocation,
            onChanged: (v) async {
              await controller.change((s) => s.copyWith(useLocation: v));
              if (v) {
                await ref
                    .read(assistantControllerProvider.notifier)
                    .refreshLocation(ask: true);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.location_city_outlined),
            title: Text(l10n.settingsCity),
            subtitle: Text(l10n.settingsCityHelp),
            trailing: DropdownButton<String>(
              value: cityById(settings.cityId).id,
              onChanged: (id) {
                if (id != null) {
                  controller.change((s) => s.copyWith(cityId: id));
                }
              },
              items: [
                for (final c in cities)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
            ),
          ),
          _Section(l10n.settingsSectionBackground),
          if (desktop) ListTile(title: Text(l10n.desktopPhoneOnlyNote)),
          if (desktop) const _AutostartSwitch(),
          SwitchListTile(
            title: Text(
              desktop
                  ? l10n.settingsBackgroundDesktop
                  : l10n.settingsBackground,
            ),
            subtitle: Text(
              desktop
                  ? l10n.settingsBackgroundDesktopHelp
                  : l10n.settingsBackgroundHelp,
            ),
            value: settings.backgroundEnabled,
            onChanged: (v) async {
              final ok = await ref
                  .read(backgroundCoordinatorProvider)
                  .setEnabled(v);
              ref.invalidate(permissionStateProvider);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.settingsBackgroundNeedsMic)),
                );
              }
            },
          ),
          SwitchListTile(
            title: Text(l10n.settingsWakeEnabled(settings.wakeName)),
            subtitle: Text(l10n.settingsWakeHelp),
            value: settings.wakeEnabled,
            onChanged: (v) => ref
                .read(settingsProvider.notifier)
                .change((s) => s.copyWith(wakeEnabled: v)),
          ),
          SwitchListTile(
            title: Text(l10n.settingsVoice),
            subtitle: Text(l10n.settingsVoiceHelp),
            value: settings.voiceEnabled,
            onChanged: (v) => ref
                .read(settingsProvider.notifier)
                .change((s) => s.copyWith(voiceEnabled: v)),
          ),
          ListTile(
            enabled: settings.voiceEnabled,
            title: Text(l10n.settingsVoiceSpeed),
            subtitle: Slider(
              min: 0.7,
              max: 1.4,
              divisions: 7,
              label: '${settings.voiceSpeed.toStringAsFixed(1)}x',
              value: settings.voiceSpeed.clamp(0.7, 1.4),
              onChanged: settings.voiceEnabled
                  ? (v) => ref
                        .read(settingsProvider.notifier)
                        .change((s) => s.copyWith(voiceSpeed: v))
                  : null,
            ),
            trailing: TextButton(
              onPressed: settings.voiceEnabled
                  ? () {
                      final voice = ref.read(voiceProvider)
                        ..speed = settings.voiceSpeed;
                      unawaited(voice.speak(l10n.settingsVoiceSample));
                    }
                  : null,
              child: Text(l10n.settingsVoiceTry),
            ),
          ),
          ListTile(
            enabled: settings.wakeEnabled,
            title: Text(l10n.settingsWakeName),
            subtitle: Text(settings.wakeName),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editWakeName(context, ref, settings.wakeName),
          ),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: Text(l10n.helpTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const HelpPage())),
          ),
          if (!desktop) ...[
            ListTile(
              title: Text(l10n.onbTitle),
              subtitle: Text(l10n.onbIntro),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const OnboardingPage()),
              ),
            ),
            ListTile(
              title: Text(l10n.settingsBattery),
              subtitle: Text(l10n.settingsBatteryHelp),
              trailing: const Icon(Icons.chevron_right),
              onTap: ref.read(backgroundBridgeProvider).openBatterySettings,
            ),
            ListTile(
              title: Text(l10n.settingsOverlay),
              subtitle: Text(
                (ref.watch(overlayAllowedProvider).value ?? false)
                    ? l10n.overlayGranted
                    : l10n.overlayDenied,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: ref.read(backgroundBridgeProvider).openOverlaySettings,
            ),
            _Section(l10n.settingsSectionPermissions),
            _PermissionTile(
              permission: AppPermission.microphone,
              label: l10n.permissionMicrophone,
            ),
            _PermissionTile(
              permission: AppPermission.contacts,
              label: l10n.permissionContacts,
            ),
            _PermissionTile(
              permission: AppPermission.phone,
              label: l10n.permissionPhone,
            ),
            _PermissionTile(
              permission: AppPermission.notifications,
              label: l10n.permissionNotifications,
            ),
          ],
          _Section(l10n.settingsSectionAbout),
          ListTile(title: Text(l10n.settingsAboutOffline)),
          ListTile(title: Text(l10n.settingsAboutLicense)),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  static String _languageLabel(AppLocalizations l10n, String code) =>
      switch (code) {
        'uz-Cyrl' => l10n.settingsLanguageCyrl,
        'uz-Latn' => l10n.settingsLanguageLatn,
        'uz-Latin-Russian' => l10n.settingsLanguageLatinRussian,
        _ => code,
      };
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _PermissionTile extends ConsumerWidget {
  const _PermissionTile({required this.permission, required this.label});

  final AppPermission permission;
  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(permissionStateProvider(permission)).value;
    if (state == null) {
      return ListTile(title: Text(label));
    }
    final granted = state == PermissionState.granted;
    final forever = state == PermissionState.permanentlyDenied;
    return ListTile(
      title: Text(label),
      subtitle: Text(
        granted
            ? l10n.permissionGranted
            : (forever ? l10n.permissionDeniedForever : l10n.permissionDenied),
      ),
      leading: Icon(granted ? Icons.check_circle_outline : Icons.error_outline),
      trailing: granted
          ? null
          : FilledButton(
              onPressed: () async {
                final gateway = ref.read(permissionsProvider);
                if (forever) {
                  await gateway.openSettings();
                } else {
                  await gateway.request(permission);
                  ref.invalidate(permissionStateProvider(permission));
                }
              },
              child: Text(
                forever ? l10n.openSettings : l10n.micPermissionGrant,
              ),
            ),
    );
  }
}

Future<void> _editWakeName(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = AppLocalizations.of(context);
  final controller = TextEditingController(text: current);
  final name = await showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final valid = AppSettings.isValidWakeName(controller.text);
        return AlertDialog(
          title: Text(l10n.wakeNameDialogTitle),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 20,
            decoration: InputDecoration(
              hintText: l10n.wakeNameHint,
              errorText: valid ? null : l10n.wakeNameInvalid,
            ),
            onChanged: (_) => setState(() {}),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.wakeCancel),
            ),
            FilledButton(
              onPressed: valid
                  ? () => Navigator.of(context).pop(controller.text.trim())
                  : null,
              child: Text(l10n.wakeSave),
            ),
          ],
        );
      },
    ),
  );
  controller.dispose();
  if (name != null) {
    await ref
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(wakeName: name));
  }
}

/// Desktop: start at login, hidden in the tray.
class _AutostartSwitch extends ConsumerStatefulWidget {
  const _AutostartSwitch();

  @override
  ConsumerState<_AutostartSwitch> createState() => _AutostartSwitchState();
}

class _AutostartSwitchState extends ConsumerState<_AutostartSwitch> {
  bool? _on;

  @override
  void initState() {
    super.initState();
    ref.read(desktopAutostartProvider).isEnabled().then((v) {
      if (mounted) setState(() => _on = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SwitchListTile(
      title: Text(l10n.settingsAutostart),
      subtitle: Text(l10n.settingsAutostartHelp),
      value: _on ?? false,
      onChanged: _on == null
          ? null
          : (v) async {
              await ref.read(desktopAutostartProvider).setEnabled(v);
              final now = await ref.read(desktopAutostartProvider).isEnabled();
              if (mounted) setState(() => _on = now);
            },
    );
  }
}
