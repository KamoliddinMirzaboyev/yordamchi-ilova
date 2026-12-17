import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_features.dart';
import '../../core/permissions.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../help/intro_page.dart';
import '../settings/settings_controller.dart';

/// One thing the app needs: how to see if it is granted and how to ask for it.
class _Item {
  const _Item(this.id, this.title, this.why, this.granted, this.ask);

  final String id;
  final String title;
  final String why;
  final Future<bool> Function(WidgetRef ref) granted;

  /// Shows the system dialog or screen. The system screens return when the user comes back.
  final Future<void> Function(WidgetRef ref) ask;
}

Future<bool> _runtimeGranted(WidgetRef ref, AppPermission p) async =>
    await ref.read(permissionsProvider).status(p) == PermissionState.granted;

Future<void> _runtimeAsk(WidgetRef ref, AppPermission p) async {
  final gateway = ref.read(permissionsProvider);
  final result = await gateway.request(p);
  if (result == PermissionState.permanentlyDenied) {
    await gateway.openSettings();
  }
}

List<_Item> _items(AppLocalizations l, AppFeatures f) => [
  _Item(
    'mic',
    l.onbMic,
    l.onbMicWhy,
    (ref) => _runtimeGranted(ref, AppPermission.microphone),
    (ref) => _runtimeAsk(ref, AppPermission.microphone),
  ),
  _Item(
    'contacts',
    l.onbContacts,
    l.onbContactsWhy,
    (ref) => _runtimeGranted(ref, AppPermission.contacts),
    (ref) => _runtimeAsk(ref, AppPermission.contacts),
  ),
  _Item(
    'phone',
    l.onbPhone,
    l.onbPhoneWhy,
    (ref) => _runtimeGranted(ref, AppPermission.phone),
    (ref) => _runtimeAsk(ref, AppPermission.phone),
  ),
  if (f.autoSms)
    _Item(
      'sms',
      l.onbSms,
      l.onbSmsWhy,
      (ref) => _runtimeGranted(ref, AppPermission.sms),
      (ref) => _runtimeAsk(ref, AppPermission.sms),
    ),
  _Item(
    'notifications',
    l.onbNotifications,
    l.onbNotificationsWhy,
    (ref) => _runtimeGranted(ref, AppPermission.notifications),
    (ref) => _runtimeAsk(ref, AppPermission.notifications),
  ),
  _Item(
    'overlay',
    l.onbOverlay,
    l.onbOverlayWhy,
    (ref) => ref.read(backgroundBridgeProvider).canShowOverlay(),
    (ref) => ref.read(backgroundBridgeProvider).openOverlaySettings(),
  ),
  _Item(
    'battery',
    l.onbBattery,
    l.onbBatteryWhy,
    (ref) => ref.read(backgroundBridgeProvider).isIgnoringBattery(),
    (ref) => ref.read(backgroundBridgeProvider).requestIgnoreBattery(),
  ),
  _Item(
    'listener',
    l.onbListener,
    l.onbListenerWhy,
    (ref) => ref.read(messageReaderProvider).isEnabled(),
    (ref) => ref.read(messageReaderProvider).openSettings(),
  ),
  if (f.lockScreen)
    _Item(
      'admin',
      l.onbAdmin,
      l.onbAdminWhy,
      (ref) => ref.read(systemControlsProvider).isAdminActive(),
      (ref) => ref.read(systemControlsProvider).requestAdmin(),
    ),
];

/// First-run screen (also reachable from Settings): asks for everything the assistant can use,
/// one after another. Runtime permissions show the system dialog; the special ones open their
/// system screen and the next step starts when the user comes back.
class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key, this.onFinished});

  /// Called when the user presses "Tayyor" or "Keyinroq" (the launch gate then shows the app).
  final VoidCallback? onFinished;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage>
    with WidgetsBindingObserver {
  final Map<String, bool> _granted = {};
  AppFeatures _features = AppFeatures.full;
  bool _running = false;
  Completer<void>? _resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadFeatures());
  }

  Future<void> _loadFeatures() async {
    final f = await ref.read(featuresProvider.future);
    if (mounted) {
      setState(() => _features = f);
    }
    await _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final c = _resumed;
      if (c != null && !c.isCompleted) {
        c.complete();
      }
      unawaited(_refresh());
    }
  }

  Future<void> _refresh() async {
    final l10n = lookupAppLocalizations(const Locale('uz'));
    for (final item in _items(l10n, _features)) {
      final ok = await item.granted(ref);
      if (!mounted) {
        return;
      }
      setState(() => _granted[item.id] = ok);
    }
  }

  /// Asks for one item; for the system screens waits until the user is back in the app.
  Future<void> _ask(_Item item) async {
    _resumed = Completer<void>();
    await item.ask(ref);
    await Future.any([
      _resumed!.future,
      Future<void>.delayed(const Duration(milliseconds: 600)),
    ]);
    await _refresh();
  }

  Future<void> _grantAll() async {
    if (_running) {
      return;
    }
    setState(() => _running = true);
    final l10n = lookupAppLocalizations(const Locale('uz'));
    for (final item in _items(l10n, _features)) {
      if (!mounted) {
        return;
      }
      if (await item.granted(ref)) {
        continue;
      }
      _resumed = Completer<void>();
      await item.ask(ref);
      // A system dialog returns at once; a system screen returns when the user leaves it.
      await Future.any([
        _resumed!.future,
        Future<void>.delayed(const Duration(milliseconds: 800)),
      ]);
      await _refresh();
    }
    if (mounted) {
      setState(() => _running = false);
    }
  }

  Future<void> _finish() async {
    await ref
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(onboardingDone: true));
    widget.onFinished?.call();
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = _items(l10n, _features);
    final allDone = items.every((i) => _granted[i.id] ?? false);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.onbTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.onbIntro, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _running ? null : _grantAll,
            icon: const Icon(Icons.verified_user_outlined),
            label: Text(l10n.onbGrantAll),
          ),
          const SizedBox(height: 8),
          for (final item in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                (_granted[item.id] ?? false)
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: (_granted[item.id] ?? false) ? Colors.greenAccent : null,
              ),
              title: Text(item.title),
              subtitle: Text(item.why),
              trailing: (_granted[item.id] ?? false)
                  ? Text(l10n.onbGranted)
                  : TextButton(
                      onPressed: () => _ask(item),
                      child: Text(l10n.onbGive),
                    ),
            ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: _finish,
            child: Text(allDone ? l10n.onbDone : l10n.onbSkip),
          ),
        ],
      ),
    );
  }
}

/// Shows [OnboardingPage] once, on the first launch; the assistant afterwards.
class LaunchGate extends ConsumerWidget {
  const LaunchGate({super.key, required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return settings.when(
      data: (s) => !s.introDone
          ? const IntroPage()
          : (s.onboardingDone ? home : const OnboardingPage()),
      loading: () => const Scaffold(body: SizedBox.expand()),
      error: (_, _) => home,
    );
  }
}
