import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

/// "What can it do and what do I say?": examples for every command, in plain words.
class HelpPage extends ConsumerWidget {
  const HelpPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final features = ref.watch(featuresProvider).value;
    final sections = <(IconData, String, String)>[
      (Icons.touch_app_outlined, l10n.helpHowTitle, l10n.helpHowBody),
      (Icons.call_outlined, l10n.helpCallTitle, l10n.helpCallBody),
      (Icons.sms_outlined, l10n.helpSmsTitle, l10n.helpSmsBody),
      (Icons.mark_chat_unread_outlined, l10n.helpReadTitle, l10n.helpReadBody),
      (Icons.apps_outlined, l10n.helpAppsTitle, l10n.helpAppsBody),
      (
        Icons.wb_sunny_outlined,
        l10n.helpInfoOnlineTitle,
        l10n.helpInfoOnlineBody,
      ),
      (Icons.alarm_outlined, l10n.helpAlarmTitle, l10n.helpAlarmBody),
      (Icons.smart_display_outlined, l10n.helpMediaTitle, l10n.helpMediaBody),
      (Icons.flashlight_on_outlined, l10n.helpPhoneTitle, l10n.helpPhoneBody),
      (Icons.schedule_outlined, l10n.helpInfoTitle, l10n.helpInfoBody),
      (Icons.people_outline, l10n.helpNicknamesTitle, l10n.helpNicknamesBody),
      (Icons.tips_and_updates_outlined, l10n.helpTipsTitle, l10n.helpTipsBody),
      (Icons.lock_outline, l10n.helpPrivacyTitle, l10n.helpPrivacyBody),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.helpTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.helpIntro, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (final (icon, title, body) in sections)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          icon,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      // The Google Play build cannot lock the phone.
                      features != null && !features.lockScreen
                          ? body
                                .split('\n')
                                .where((l) => !l.contains('qulfla'))
                                .join('\n')
                          : body,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
