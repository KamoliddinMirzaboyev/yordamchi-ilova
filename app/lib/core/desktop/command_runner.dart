import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// What a finished command printed.
class CommandResult {
  const CommandResult(this.exitCode, [this.stdout = '', this.stderr = '']);

  /// A command that could not be started at all (not installed).
  static const missing = CommandResult(-1);

  final int exitCode;
  final String stdout;
  final String stderr;

  bool get ok => exitCode == 0;
}

/// Runs system programs. Desktop controls go through this, so tests can check the exact
/// commands without touching the machine (no Wi-Fi is switched off while testing).
abstract interface class CommandRunner {
  /// Runs [executable] and waits for it. Never throws: a missing program gives
  /// [CommandResult.missing], a hung one is stopped after [timeout].
  Future<CommandResult> run(
    String executable,
    List<String> arguments, {
    Duration timeout = const Duration(seconds: 15),
  });

  /// Starts a program that keeps running on its own (an app, a browser). False if it could not start.
  Future<bool> launch(String executable, List<String> arguments);
}

class ProcessCommandRunner implements CommandRunner {
  const ProcessCommandRunner();

  @override
  Future<CommandResult> run(
    String executable,
    List<String> arguments, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final Process process;
    try {
      process = await Process.start(executable, arguments);
    } on ProcessException {
      return CommandResult.missing;
    }
    final out = process.stdout.transform(utf8.decoder).join();
    final err = process.stderr.transform(utf8.decoder).join();
    try {
      final code = await process.exitCode.timeout(timeout);
      return CommandResult(code, await out, await err);
    } on TimeoutException {
      process.kill();
      return const CommandResult(-2, '', 'timeout');
    }
  }

  @override
  Future<bool> launch(String executable, List<String> arguments) async {
    try {
      await Process.start(
        executable,
        arguments,
        mode: ProcessStartMode.detached,
      );
      return true;
    } on ProcessException {
      return false;
    }
  }
}
