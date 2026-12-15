abstract interface class CallExecutor {
  /// Starts a phone call to [number] (ACTION_CALL).
  Future<void> call(String number);
}
