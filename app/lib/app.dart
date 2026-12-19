import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/desktop/overlay_window.dart';
import 'core/providers.dart';
import 'features/assistant/assistant_page.dart';
import 'features/desktop/siri_card.dart';
import 'l10n/app_localizations.dart';

/// Not AppLocalizations.localizationsDelegates: that list carries the old
/// flutter_localizations Material delegate, which material_ui does not accept.
final appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  // Plural: Material + Widgets + Cupertino (the framework warns if Cupertino is missing).
  ...GlobalMaterialLocalizations.delegates,
];

/// Brand colours, shared with the launcher icon (indigo -> teal).
abstract final class Brand {
  static const indigo = Color(0xFF2B2F8F);
  static const teal = Color(0xFF0FB5AE);
  static const tealLight = Color(0xFF5EEAD4);
  static const background = Color(0xFF0A0E1F);
  static const surface = Color(0xFF131933);
  static const outline = Color(0xFF263056);
  static const alert = Color(0xFFFF6B6B);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigo, teal],
  );
}

final appTheme = _buildTheme();

ThemeData _buildTheme() {
  // Dark and high-contrast: the phone is read in a car, often in glare or at night.
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Brand.teal,
        brightness: Brightness.dark,
      ).copyWith(
        primary: Brand.tealLight,
        onPrimary: const Color(0xFF00201E),
        secondary: const Color(0xFF8C93FF),
        surface: Brand.background,
        surfaceContainerHighest: Brand.surface,
        outlineVariant: Brand.outline,
        error: Brand.alert,
        errorContainer: const Color(0xFF4A1F2A),
        onErrorContainer: const Color(0xFFFFDAD9),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      color: Brand.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Brand.outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        side: const BorderSide(color: Brand.outline),
      ),
    ),
    dividerTheme: const DividerThemeData(color: Brand.outline),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? const Color(0xFF00201E) : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Brand.tealLight : null,
      ),
    ),
  );
}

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
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: home,
      builder: (context, child) =>
          _CardSwitch(child: child ?? const SizedBox()),
    );
  }
}

/// On a laptop the window becomes the small assistant card while it is over other windows.
class _CardSwitch extends ConsumerWidget {
  const _CardSwitch({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(hostPlatformProvider).isDesktop) {
      return child;
    }
    final overlay = ref.watch(desktopOverlayProvider);
    return ValueListenableBuilder<OverlayCard?>(
      valueListenable: overlay.card,
      child: child,
      builder: (context, card, child) => card == null
          ? child!
          : SiriCard(card: overlay.card, level: overlay.level),
    );
  }
}
