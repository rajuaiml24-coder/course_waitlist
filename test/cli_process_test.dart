import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Runs the real entry point as a child process, feeding [input] to stdin and
/// then closing it (end of input). Must be run from the package root, which
/// is what `dart test` does.
Future<({int exitCode, String stdout, String stderr})> runCli(
  List<String> arguments,
  String input,
) async {
  final process = await Process.start(Platform.resolvedExecutable, [
    'bin/course_waitlist.dart',
    ...arguments,
  ]);
  final stdoutText = process.stdout.transform(utf8.decoder).join();
  final stderrText = process.stderr.transform(utf8.decoder).join();
  process.stdin.write(input);
  await process.stdin.close();
  return (
    exitCode: await process.exitCode,
    stdout: await stdoutText,
    stderr: await stderrText,
  );
}

void main() {
  test('processes piped commands and exits cleanly at end of input', () async {
    final result = await runCli(
      ['--capacity', '1'],
      'register alice IT-BASICS\n'
      'register bob IT-BASICS\n'
      'enroll alice\n'
      'enroll bob\n'
      'drop alice\n'
      'not-a-command\n'
      'status\n', // no `exit`: input simply ends
    );

    expect(result.exitCode, 0);
    expect(result.stderr, isEmpty);
    expect(result.stdout, contains('OK [enrolled] Learner alice enrolled.'));
    expect(result.stdout, contains('waitlist at position 1'));
    expect(result.stdout, contains('Learner bob promoted from the waitlist.'));
    expect(result.stdout, contains('ERROR Unknown command.'));
    expect(result.stdout, contains('Enrolled (1):    bob'));
  });

  test('exits cleanly when input is empty', () async {
    final result = await runCli([], '');

    expect(result.exitCode, 0);
    expect(result.stderr, isEmpty);
  });

  test('exit stops processing later lines', () async {
    final result = await runCli([], 'exit\nregister alice\n');

    expect(result.exitCode, 0);
    expect(result.stdout, contains('Goodbye.'));
    expect(result.stdout, isNot(contains('registered')));
  });

  test('invalid startup arguments exit with code 64 and usage', () async {
    for (final arguments in [
      ['--capacity', '0'],
      ['--prerequisite', 'bad id'],
      ['--unknown'],
    ]) {
      final result = await runCli(arguments, 'status\n');

      expect(result.exitCode, 64, reason: '$arguments');
      expect(result.stderr, contains('Error:'));
      expect(result.stderr, contains('Usage:'));
      expect(result.stdout, isEmpty);
    }
  });
}
