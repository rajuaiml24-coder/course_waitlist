import 'enrollment_service.dart';
import 'operation_result.dart';

/// What the CLI should print for one input line, and whether to stop.
final class CommandResponse {
  const CommandResponse(this.output, {this.exitRequested = false});

  /// Text to display. Empty when there is nothing to print (blank input).
  final String output;

  /// True only for the `exit` command.
  final bool exitRequested;
}

/// Turns one line of text into one service call and one printable response.
///
/// It performs no I/O: it never touches stdin, stdout, files or the shell, so
/// it can be unit tested with plain strings. It holds no state of its own;
/// all state lives in the [EnrollmentService].
///
/// Input is treated as untrusted. Anything that is not a recognised command
/// with the right number of arguments is rejected here, before the service is
/// called; identifier validation is left to the service so there is a single
/// source of truth for that rule. Rejected input is never echoed back.
class CommandProcessor {
  CommandProcessor(this._service);

  /// Longest accepted input line, in UTF-16 code units. Keeps a single
  /// command (in particular `register` with many course IDs) bounded.
  static const int maxLineLength = 1024;

  static const Map<String, String> _usageByCommand = {
    'register': 'register <learner-id> [completed-course-id ...]',
    'complete': 'complete <learner-id> <course-id>',
    'revoke': 'revoke <learner-id> <course-id>',
    'enroll': 'enroll <learner-id>',
    'drop': 'drop <learner-id>',
    'status': 'status',
    'help': 'help',
    'exit': 'exit',
  };

  static const String helpText = '''
Commands:
  register <learner-id> [completed-course-id ...]
                                    Register a learner, optionally with
                                    courses they have already completed.
  complete <learner-id> <course-id> Record that a learner completed a course.
  revoke <learner-id> <course-id>   Remove a recorded course completion.
  enroll <learner-id>               Enroll, or join the waitlist if full.
  drop <learner-id>                 Drop an enrolled learner and promote the
                                    earliest eligible waitlisted learner.
  status                            Show capacity, prerequisite, seats,
                                    enrolled learners and the waitlist.
  help                              Show this help.
  exit                              Quit.

IDs are case-sensitive: 1-32 characters using letters, digits, "_" or "-".''';

  static final RegExp _whitespace = RegExp(r'\s+');

  final EnrollmentService _service;

  /// Processes one input [line]. Never throws for any input string.
  CommandResponse process(String line) {
    if (line.length > maxLineLength) {
      return _error(
        'Input line is too long (maximum $maxLineLength characters).',
      );
    }
    final trimmed = line.trim();
    if (trimmed.isEmpty) return const CommandResponse('');

    final tokens = trimmed.split(_whitespace);
    final command = tokens.first;
    final arguments = tokens.sublist(1);

    // Command names are case-sensitive, like identifiers.
    final usage = _usageByCommand[command];
    if (usage == null) {
      return _error('Unknown command. Type "help" to list commands.');
    }

    final argumentCountIsValid = switch (command) {
      'register' => arguments.isNotEmpty,
      'complete' || 'revoke' => arguments.length == 2,
      'enroll' || 'drop' => arguments.length == 1,
      _ => arguments.isEmpty, // status, help, exit
    };
    if (!argumentCountIsValid) return _error('Usage: $usage');

    return switch (command) {
      'register' => _report(
        _service.registerLearner(
          arguments.first,
          completedCourseIds: arguments.skip(1),
        ),
      ),
      'complete' => _report(
        _service.recordCourseCompletion(arguments[0], arguments[1]),
      ),
      'revoke' => _report(
        _service.revokeCourseCompletion(arguments[0], arguments[1]),
      ),
      'enroll' => _report(_service.enroll(arguments.first)),
      'drop' => _report(_service.drop(arguments.first)),
      'status' => CommandResponse(_statusText()),
      'help' => const CommandResponse(helpText),
      // Only `exit` remains: every other key of _usageByCommand is handled.
      _ => const CommandResponse('Goodbye.', exitRequested: true),
    };
  }

  /// Formats a service result as `OK [status] message` or
  /// `REJECTED [status] message`. The service's messages already state the
  /// waitlist position, promoted learner and removed learners.
  CommandResponse _report(OperationResult result) {
    final label = result.isSuccess ? 'OK' : 'REJECTED';
    return CommandResponse('$label [${result.status.name}] ${result.message}');
  }

  /// A command-level problem that never reached the service.
  CommandResponse _error(String message) => CommandResponse('ERROR $message');

  String _statusText() {
    final enrolled = _service.enrolledLearnerIds;
    final waitlisted = _service.waitlistedLearnerIds;
    final waitlistText = waitlisted.isEmpty
        ? '(none)'
        : [
            for (var i = 0; i < waitlisted.length; i++)
              '${i + 1}. ${waitlisted[i]}',
          ].join(', ');
    return [
      'Course status',
      '  Capacity:        ${_service.capacity}',
      '  Prerequisite:    ${_service.prerequisiteCourseId}',
      '  Available seats: ${_service.availableSeats}',
      '  Enrolled (${enrolled.length}):    '
          '${enrolled.isEmpty ? '(none)' : enrolled.join(', ')}',
      '  Waitlist (${waitlisted.length}):    $waitlistText',
    ].join('\n');
  }
}
