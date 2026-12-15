import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nlu/nlu.dart' as nlu;

import '../../core/permissions.dart';
import '../../l10n/app_localizations.dart';
import '../aliases/aliases_page.dart';
import '../settings/settings_controller.dart';
import '../settings/settings_page.dart';
import 'assistant_controller.dart';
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StatusLine(state: state),
              const SizedBox(height: 12),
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
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.state});

  final AssistantState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = switch (state.phase) {
      AssistantPhase.loadingModel => l10n.statusLoadingModel,
      AssistantPhase.modelError => '',
      AssistantPhase.ready => l10n.statusReady,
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

class _MicButton extends StatelessWidget {
  const _MicButton({required this.state, required this.onPressed});

  final AssistantState state;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final listening = state.phase == AssistantPhase.listening;
    final enabled = state.phase == AssistantPhase.ready || listening;
    return Semantics(
      button: true,
      enabled: enabled,
      label: listening ? l10n.micStop : l10n.micStart,
      hint: l10n.micButtonHint,
      child: SizedBox(
        width: 180,
        height: 180,
        child: FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            backgroundColor: listening ? scheme.error : scheme.primary,
            foregroundColor: listening ? scheme.onError : scheme.onPrimary,
          ),
          child: Icon(
            listening ? Icons.stop_rounded : Icons.mic_rounded,
            size: 88,
          ),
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
              text.isEmpty ? l10n.transcriptEmpty : text,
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
    final title = switch (i.type) {
      nlu.IntentType.call => l10n.intentCall,
      nlu.IntentType.sendMessage => l10n.intentSendMessage,
      nlu.IntentType.readMessages => l10n.intentReadMessages,
      nlu.IntentType.cancel => l10n.intentCancel,
      nlu.IntentType.confirmYes => l10n.intentConfirmYes,
      nlu.IntentType.confirmNo => l10n.intentConfirmNo,
      nlu.IntentType.unknown => l10n.intentUnknown,
    };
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
