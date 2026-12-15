import 'package:material_ui/material_ui.dart';

import 'features/assistant/assistant_page.dart';
import 'l10n/app_localizations.dart';

/// Not AppLocalizations.localizationsDelegates: that list carries the old
/// flutter_localizations Material delegate, which material_ui does not accept.
final appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  // Plural: Material + Widgets + Cupertino (the framework warns if Cupertino is missing).
  ...GlobalMaterialLocalizations.delegates,
];

final appTheme = ThemeData(
  // Dark, high-contrast theme: the phone is read in a car, often in glare or at night.
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF1565C0),
    brightness: Brightness.dark,
  ),
  useMaterial3: true,
);

class YordamchiApp extends StatelessWidget {
  const YordamchiApp({super.key, this.home = const AssistantPage()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: const Locale('uz'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: appTheme,
      home: home,
    );
  }
}
