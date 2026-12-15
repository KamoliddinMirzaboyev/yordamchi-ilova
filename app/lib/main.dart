import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/assistant/assistant_page.dart';
import 'l10n/app_localizations.dart';

void main() {
  runApp(const ProviderScope(child: YordamchiApp()));
}

class YordamchiApp extends StatelessWidget {
  const YordamchiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: const Locale('uz'),
      // Not AppLocalizations.localizationsDelegates: that list carries the old
      // flutter_localizations Material delegate, which material_ui does not accept.
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      // Dark, high-contrast theme: the phone is read in a car, often in glare or at night.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1565C0),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AssistantPage(),
    );
  }
}
