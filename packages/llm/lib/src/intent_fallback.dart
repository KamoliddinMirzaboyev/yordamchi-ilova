import 'package:nlu/nlu.dart';

/// Suggests an [Intent] for text the rule parser could not understand.
/// The result is only a suggestion: contact matching and confirmation stay local.
abstract interface class IntentFallback {
  Future<Intent?> suggest(String text);
}
