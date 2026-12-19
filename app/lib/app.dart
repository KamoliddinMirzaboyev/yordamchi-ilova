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
  // "Midnight and gold": a graphite-navy night with a warm gold accent. Serious, calm in a car at
  // night, and gold stays readable in glare.
  static const navy = Color(0xFF22314F);
  static const navyLight = Color(0xFF3A4E7A);
  static const gold = Color(0xFFD9A02B);
  static const goldLight = Color(0xFFF2C86B);
  static const background = Color(0xFF080C14);
  static const surface = Color(0xFF111826);
  static const outline = Color(0xFF222C40);
  static const alert = Color(0xFFFF6B6B);
  static const onGold = Color(0xFF1A1305);

  /// Idle: deep blue steel. Listening: gold (see the microphone button).
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navyLight, navy],
  );
  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldLight, gold],
  );
}

final appTheme = _buildTheme();

ThemeData _buildTheme() {
  // Dark and high-contrast: the phone is read in a car, often in glare or at night.
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Brand.gold,
        brightness: Brightness.dark,
      ).copyWith(
        primary: Brand.goldLight,
        onPrimary: Brand.onGold,
        secondary: const Color(0xFF9DB2E0),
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
        (s) => s.contains(WidgetState.selected) ? Brand.onGold : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Brand.goldLight : null,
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
