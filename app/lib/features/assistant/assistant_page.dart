import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nlu/nlu.dart' as nlu;

import '../../app.dart' show Brand;
import '../../core/permissions.dart';
import '../../core/providers.dart' show hostPlatformProvider;
import '../../core/settings_store.dart' show defaultWakeName;
import '../../l10n/app_localizations.dart';
import '../aliases/aliases_page.dart';
import '../desktop/listening_switch.dart';
import '../background/background_coordinator.dart';
import '../settings/settings_controller.dart';
import '../help/help_page.dart';
import '../settings/settings_page.dart';
import 'assistant_controller.dart';
import 'intent_labels.dart';
import 'assistant_state.dart';

class AssistantPage extends ConsumerWidget {
  const AssistantPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(assistantControllerProvider);
    final controller = ref.read(assistantControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          if (ref.watch(hostPlatformProvider).isDesktop)
            const ListeningSwitch(),
          IconButton(
            tooltip: l10n.helpOpen,
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const HelpPage())),
          ),
          IconButton(
            tooltip: l10n.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            ),
          ),
          IconButton(
            tooltip: l10n.aliasesTooltip,
            icon: const Icon(Icons.record_voice_over_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AliasesPage()),
            ),
          ),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF131C30), Brand.background],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12 + kToolbarHeight, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _LocationRefresher(),
                _StatusLine(state: state),
                const SizedBox(height: 8),
                const _PowerSwitch(),
                const SizedBox(height: 8),
                if (state.permission != null &&
                    state.permission != PermissionState.granted)
                  _PermissionCard(
                    permanentlyDenied:
                        state.permission == PermissionState.permanentlyDenied,
                    onGrant: controller.toggle,
                    onOpenSettings: controller.openSettings,
                  ),
                if (state.phase == AssistantPhase.modelError)
                  _ErrorCard(
                    message: l10n.modelLoadError(state.error ?? ''),
                    actionLabel: l10n.retry,
                    onAction: controller.loadModel,
                  )
                else if (state.error != null)
                  _ErrorCard(message: l10n.recordingError(state.error!)),
                Expanded(
                  child: ListView(
                    children: [
                      _TranscriptCard(text: state.transcript),
                      if (state.callPrompt != null) ...[
                        const SizedBox(height: 12),
                        _Pop(
                          key: ValueKey(
                            '${state.callPrompt!.kind}'
                            '${state.callPrompt!.messageText}',
                          ),
                          child: _CallCard(prompt: state.callPrompt!),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _IntentCard(
                        intent: state.intent,
                        latencyMs: state.latencyMs,
                        showDebug:
                            ref.watch(settingsProvider).value?.showDebugInfo ??
                            true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: _MicButton(state: state, onPressed: controller.toggle),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// On screen: asks for the location once and keeps the saved position fresh.
class _LocationRefresher extends ConsumerStatefulWidget {
  const _LocationRefresher();

  @override
  ConsumerState<_LocationRefresher> createState() => _LocationRefresherState();
}

class _LocationRefresherState extends ConsumerState<_LocationRefresher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(assistantControllerProvider.notifier)
            .refreshLocation(ask: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// The assistant's on/off switch: while it is off nothing listens (and the notification is gone).
class _PowerSwitch extends ConsumerWidget {
  const _PowerSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final on = ref.watch(settingsProvider).value?.backgroundEnabled ?? false;
    return Card(
      margin: EdgeInsets.zero,
      child: SwitchListTile(
        secondary: Icon(
          Icons.power_settings_new,
          color: on ? Colors.greenAccent : null,
        ),
        title: Text(on ? l10n.powerOn : l10n.powerOff),
        subtitle: Text(on ? l10n.powerHint : l10n.powerOffHint),
        value: on,
        onChanged: (v) async {
          final ok = await ref
              .read(backgroundCoordinatorProvider)
              .setEnabled(v);
          if (!ok && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.settingsBackgroundNeedsMic)),
            );
          }
        },
      ),
    );
  }
}

class _StatusLine extends ConsumerWidget {
  const _StatusLine({required this.state});

  final AssistantState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = ref.watch(settingsProvider).value?.wakeName ?? defaultWakeName;
    final text = switch (state.phase) {
      AssistantPhase.loadingModel => l10n.statusLoadingModel,
      AssistantPhase.modelError => '',
      AssistantPhase.ready => l10n.statusReady,
      AssistantPhase.armed => l10n.statusArmed(name),
      AssistantPhase.listening => l10n.statusListening,
      AssistantPhase.processing => l10n.statusProcessing,
    };
    return Row(
      children: [
        if (state.phase == AssistantPhase.loadingModel ||
            state.phase == AssistantPhase.processing)
          const Padding(
            padding: EdgeInsets.only(right: 12),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}

class _MicButton extends StatefulWidget {
  const _MicButton({required this.state, required this.onPressed});

  final AssistantState state;
  final VoidCallback onPressed;

  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  bool get _listening => widget.state.phase == AssistantPhase.listening;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(_MicButton old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_listening && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!_listening && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final listening = _listening;
    final enabled =
        widget.state.phase == AssistantPhase.ready ||
        widget.state.phase == AssistantPhase.armed ||
        listening;
    final gradient = listening ? Brand.goldGradient : Brand.gradient;
    final glow = listening ? Brand.gold : Brand.navyLight;
    return Semantics(
      button: true,
      enabled: enabled,
      label: listening ? l10n.micStop : l10n.micStart,
      hint: l10n.micButtonHint,
      child: SizedBox(
        width: 240,
        height: 240,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Expanding rings while listening.
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => Stack(
                alignment: Alignment.center,
                children: [
                  for (final phase in const [0.0, 0.5])
                    _Ring(
                      progress: (_pulse.value + phase) % 1,
                      color: glow,
                      visible: listening,
                    ),
                ],
              ),
            ),
            Opacity(
              opacity: enabled ? 1 : 0.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: gradient,
                  boxShadow: [
                    BoxShadow(
                      color: glow.withValues(alpha: 0.45),
                      blurRadius: 36,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: enabled ? widget.onPressed : null,
                    child: SizedBox(
                      width: 168,
                      height: 168,
                      child: Icon(
                        listening ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 84,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({
    required this.progress,
    required this.color,
    required this.visible,
  });

  final double progress;
  final Color color;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return const SizedBox.shrink();
    }
    final size = 168 + 72 * progress;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: 0.55 * (1 - progress)),
          width: 3,
        ),
      ),
    );
  }
}

/// A card that rises, fades and settles in when it appears (a new key plays it again).
class _Pop extends StatelessWidget {
  const _Pop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 24),
          child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
        ),
      ),
    );
  }
}

class _TranscriptCard extends StatelessWidget {
  const _TranscriptCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.transcriptTitle, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Text(
              text.isEmpty ? l10n.transcriptEmpty : displayText(text),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: text.isEmpty ? theme.colorScheme.onSurfaceVariant : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntentCard extends StatelessWidget {
  const _IntentCard({
    required this.intent,
    required this.latencyMs,
    required this.showDebug,
  });

  final nlu.Intent? intent;
  final int? latencyMs;
  final bool showDebug;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final i = intent;
    if (i == null) return const SizedBox.shrink();
    final title = intentTitle(l10n, i.type);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.intentTitle, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Text(title, style: theme.textTheme.headlineSmall),
            if (i.contactQuery != null)
              Text('${l10n.contactLabel}: ${i.contactQuery}'),
            if (i.messageText != null)
              Text('${l10n.messageLabel}: ${i.messageText}'),
            if (showDebug)
              Text('${l10n.confidenceLabel}: ${(i.confidence * 100).round()}%'),
            if (showDebug && latencyMs != null)
              Text(l10n.latencyLabel(latencyMs!)),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.permanentlyDenied,
    required this.onGrant,
    required this.onOpenSettings,
  });

  final bool permanentlyDenied;
  final VoidCallback onGrant;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.micPermissionTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              permanentlyDenied
                  ? l10n.micPermissionDeniedForever
                  : l10n.micPermissionBody,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: permanentlyDenied ? onOpenSettings : onGrant,
              child: Text(
                permanentlyDenied ? l10n.openSettings : l10n.micPermissionGrant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (actionLabel != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}

/// The question or result of a "call ..." command, with buttons as a fallback to voice.
class _CallCard extends ConsumerWidget {
  const _CallCard({required this.prompt});

  final CallPrompt prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(assistantControllerProvider.notifier);
    final text = callPromptText(l10n, prompt);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: Theme.of(context).textTheme.titleMedium),
            if (prompt.kind == CallPromptKind.confirm ||
                prompt.kind == CallPromptKind.smsConfirm) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  FilledButton(
                    onPressed: controller.confirmCall,
                    child: Text(l10n.callYes),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton(
                    onPressed: controller.dismissCall,
                    child: Text(l10n.callNo),
                  ),
                ],
              ),
            ],
            if (prompt.kind == CallPromptKind.choose ||
                prompt.kind == CallPromptKind.smsChoose)
              for (final (i, c) in prompt.candidates.indexed)
                ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(radius: 14, child: Text('${i + 1}')),
                  title: Text(c.contact.displayName),
                  subtitle: Text(c.contact.phoneNumber ?? ''),
                  onTap: () => controller.chooseCandidate(c),
                ),
          ],
        ),
      ),
    );
  }
}
