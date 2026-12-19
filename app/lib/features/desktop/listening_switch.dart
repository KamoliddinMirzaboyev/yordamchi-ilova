import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../background/background_coordinator.dart';
import '../settings/settings_controller.dart';

/// The laptop's on/off button for "Hey Jimi": the assistant listens all the time while it is
/// on, and not at all (microphone released) while it is off.
class ListeningSwitch extends ConsumerWidget {
  const ListeningSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final on = ref.watch(settingsProvider).value?.backgroundEnabled ?? false;
    return Tooltip(
      message: on ? l10n.listenOnHint : l10n.listenOffHint,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(on ? Icons.hearing : Icons.hearing_disabled, size: 20),
          const SizedBox(width: 6),
          Text(l10n.listenSwitch),
          Switch(
            key: const ValueKey('listening-switch'),
            value: on,
            onChanged: (v) =>
                ref.read(backgroundCoordinatorProvider).setEnabled(v),
          ),
        ],
      ),
    );
  }
}
