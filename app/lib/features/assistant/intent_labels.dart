import 'package:nlu/nlu.dart' as nlu;

import '../../l10n/app_localizations.dart';

/// Human-readable (Uzbek) name of a parsed command.
String intentTitle(AppLocalizations l10n, nlu.IntentType type) =>
    switch (type) {
      nlu.IntentType.call => l10n.intentCall,
      nlu.IntentType.sendMessage => l10n.intentSendMessage,
      nlu.IntentType.readMessages => l10n.intentReadMessages,
      nlu.IntentType.cancel => l10n.intentCancel,
      nlu.IntentType.confirmYes => l10n.intentConfirmYes,
      nlu.IntentType.confirmNo => l10n.intentConfirmNo,
      nlu.IntentType.unknown => l10n.intentUnknown,
    };
