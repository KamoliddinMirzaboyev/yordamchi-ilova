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
  const _Item(
    this.id,
    this.title,
    this.why,
    this.granted,
    this.ask, {
    this.special = false,
  });

  /// Opens a system screen (instead of a dialog): the next step waits until the user is back.
  final bool special;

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
    special: true,
  ),
  _Item(
    'battery',
    l.onbBattery,
    l.onbBatteryWhy,
    (ref) => ref.read(backgroundBridgeProvider).isIgnoringBattery(),
    (ref) => ref.read(backgroundBridgeProvider).requestIgnoreBattery(),
    special: true,
  ),
  _Item(
    'listener',
    l.onbListener,
    l.onbListenerWhy,
    (ref) => ref.read(messageReaderProvider).isEnabled(),
    (ref) => ref.read(messageReaderProvider).openSettings(),
    special: true,
  ),
  if (f.lockScreen)
    _Item(
      'auto',
      l.onbAuto,
      l.onbAutoWhy,
      (ref) => ref.read(systemControlsProvider).canAutomate(),
      (ref) => ref.read(systemControlsProvider).openAutomationSettings(),
      special: true,
    ),
  if (f.lockScreen)
    _Item(
      'admin',
      l.onbAdmin,
      l.onbAdminWhy,
      (ref) => ref.read(systemControlsProvider).isAdminActive(),
      (ref) => ref.read(systemControlsProvider).requestAdmin(),
      special: true,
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
  bool _away = false; // the app went to the background (a system screen opened)
  Completer<void>? _resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadFeatures());
  }

  /// A system screen can restart the app (notification access does): carry on where we were.
  Future<void> _resumeIfPending() async {
    final s = await ref.read(settingsProvider.future);
    if (s.grantPending && mounted) {
      unawaited(_grantAll());
    }
  }

  Future<void> _loadFeatures() async {
    final f = await ref.read(featuresProvider.future);
    if (mounted) {
      setState(() => _features = f);
    }
    await _refresh();
    await _resumeIfPending();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _away = true;
    } else if (state == AppLifecycleState.resumed) {
      final c = _resumed;
      if (_away && c != null && !c.isCompleted) {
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

  /// Asks for one item. A dialog returns by itself; a system screen is waited for until the
  /// user comes back (the app is paused while it is open).
  Future<void> _ask(_Item item) async {
    _away = false;
    _resumed = Completer<void>();
    await item.ask(ref);
    if (item.special) {
      // Did a screen open at all? If not, there is nothing to wait for.
      for (var i = 0; i < 15 && !_away; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      if (_away) {
        await _resumed!.future.timeout(
          const Duration(minutes: 3),
          onTimeout: () {},
        );
      }
    }
    await _refresh();
  }

  Future<void> _grantAll() async {
    if (_running) {
      return;
    }
    setState(() => _running = true);
    await ref
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(grantPending: true));
    final l10n = lookupAppLocalizations(const Locale('uz'));
    for (final item in _items(l10n, _features)) {
      if (!mounted) {
        return;
      }
      if (await item.granted(ref)) {
        continue;
      }
      await _ask(item); // one try per item; a refusal does not block the rest
    }
    await ref
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(grantPending: false));
    if (mounted) {
      setState(() => _running = false);
    }
  }

  Future<void> _finish() async {
    // With the microphone allowed, "Hey Jimi" listening starts at once (the assistant is always on).
    final mic = await _runtimeGranted(ref, AppPermission.microphone);
    await ref
        .read(settingsProvider.notifier)
        .change(
          (s) => s.copyWith(
            onboardingDone: true,
            grantPending: false,
            backgroundEnabled: mic ? true : null,
          ),
        );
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _finish,
            child: Text(allDone ? l10n.onbDone : l10n.onbSkip),
          ),
        ),
      ),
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
      // A laptop has no permission screens to walk through: the microphone is just there.
      data: (s) => !s.introDone
          ? const IntroPage()
          : (s.onboardingDone || ref.watch(hostPlatformProvider).isDesktop
                ? home
                : const OnboardingPage()),
      loading: () => const Scaffold(body: SizedBox.expand()),
      error: (_, _) => home,
    );
  }
}
