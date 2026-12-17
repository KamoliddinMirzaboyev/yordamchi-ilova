import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'features/assistant/assistant_controller.dart';
import 'features/assistant/assistant_page.dart';
import 'features/background/background_coordinator.dart';
import 'features/onboarding/onboarding_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The container lives as long as the Flutter engine. On Android the engine is kept alive by
  // the foreground service, so the model and the voice pipeline keep working after the screen
  // is closed; the UI is only a view on this state.
  final container = ProviderContainer();
  container.read(backgroundCoordinatorProvider);
  container.read(
    assistantControllerProvider,
  ); // starts loading the ASR model right away
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const YordamchiApp(home: LaunchGate(home: AssistantPage())),
    ),
  );
}
