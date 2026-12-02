import 'dart:convert';
import 'dart:io';

import 'package:course_waitlist/course_waitlist.dart';

/// Conventional exit code for a command-line usage error (BSD sysexits).
const int _usageErrorExitCode = 64;

final RegExp _controlCharacters = RegExp(r'[\x00-\x1F\x7F]');

/// Reads the next input line, or returns null when there is no more input.
String? _readLine() {
  try {
    // allowMalformed: invalid UTF-8 bytes become replacement characters and
    // are then rejected as an invalid command or ID, instead of throwing.
    return stdin.readLineSync(encoding: const Utf8Codec(allowMalformed: true));
  } on StdinException {
    // Thrown when stdin cannot be read at all, e.g. it is the null device
    // (`< NUL`). Found during the Stage 3 demonstration, where it crashed
    // the program; an unreadable stdin is treated as end of input.
    return null;
  }
}

/// Entry point: the only place that touches stdin/stdout.
///
/// Reads one command per line until `exit` or end of input. All logic lives
/// in [CommandProcessor] and [EnrollmentService].
void main(List<String> arguments) {
  final CliOptions options;
  try {
    options = CliOptions.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln('Error: ${error.message}');
    stderr.writeln(CliOptions.usageText);
    exitCode = _usageErrorExitCode;
    return;
  }
  if (options.showHelp) {
    stdout.writeln(CliOptions.usageText);
    return;
  }

  final service = EnrollmentService(
    capacity: options.capacity,
    prerequisiteCourseId: options.prerequisiteCourseId,
  );
  final processor = CommandProcessor(service);

  // With a terminal attached, show a prompt. With piped or redirected input,
  // echo each command instead so the output reads as a transcript.
  final isInteractive = stdin.hasTerminal;

  stdout.writeln(
    'Course waitlist: capacity ${service.capacity}, prerequisite '
    '${service.prerequisiteCourseId}. Type "help" for commands.',
  );

  while (true) {
    if (isInteractive) stdout.write('> ');
    final line = _readLine();
    if (line == null) break; // End of input (Ctrl+Z / Ctrl+D or end of file).

    if (!isInteractive && line.trim().isNotEmpty) {
      // Control characters are masked so piped input cannot write terminal
      // escape sequences through the echo.
      stdout.writeln('> ${line.replaceAll(_controlCharacters, '?')}');
    }

    final response = processor.process(line);
    if (response.output.isNotEmpty) stdout.writeln(response.output);
    if (response.exitRequested) break;
  }
}
