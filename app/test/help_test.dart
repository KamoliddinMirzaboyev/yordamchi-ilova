import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size;
import 'package:yordamchi/app.dart';
import 'package:yordamchi/core/app_features.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/help/help_page.dart';

void main() {
  testWidgets('the help page lists every kind of command', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 6000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [featuresProvider.overrideWith((ref) => AppFeatures.full)],
        child: const YordamchiApp(home: HelpPage()),
      ),
    );
    await tester.pumpAndSettle();
    for (final t in [
      "Qo'ng'iroq",
      'SMS yuborish',
      "Xabarlarni o'qish",
      'Ilovalar va kamera',
      'Telefon boshqaruvi',
      'Vaqt va sana',
      'Maxfiylik',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.textContaining('Telefonni qulfla'), findsOneWidget);
  });

  testWidgets('the Play build does not advertise locking the phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 6000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featuresProvider.overrideWith(
            (ref) => const AppFeatures(autoSms: false, lockScreen: false),
          ),
        ],
        child: const YordamchiApp(home: HelpPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Telefonni qulfla'), findsNothing);
  });
}
