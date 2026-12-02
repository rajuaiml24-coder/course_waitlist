import 'enrollment_service.dart';
import 'validation.dart';

/// Validated startup configuration for the command-line application.
///
/// Parsing is done by hand rather than with a package to keep the project
/// free of runtime dependencies; there are only two options.
final class CliOptions {
  const CliOptions({
    this.capacity = defaultCapacity,
    this.prerequisiteCourseId = EnrollmentService.defaultPrerequisiteCourseId,
    this.showHelp = false,
  });

  static const int defaultCapacity = 3;
  static const int maxCapacity = 999999;

  static const String usageText =
      '''
Usage: dart run bin/course_waitlist.dart [options]

Options:
  --capacity <n>        Number of seats, 1-$maxCapacity (default: $defaultCapacity).
  --prerequisite <id>   Course ID learners must have completed
                        (default: ${EnrollmentService.defaultPrerequisiteCourseId}).
  -h, --help            Show this message.

Options may also be written as --capacity=<n> and --prerequisite=<id>.''';

  // Digits only: rejects signs, hex ("0x10"), decimals and whitespace that
  // int.parse would otherwise accept or mis-handle, and bounds the length.
  static final RegExp _capacityPattern = RegExp(r'^[0-9]{1,6}$');

  final int capacity;
  final String prerequisiteCourseId;
  final bool showHelp;

  /// Parses command-line [arguments].
  ///
  /// Throws [FormatException] with a user-readable message for an unknown
  /// option, a missing or invalid value, or an option given twice. Invalid
  /// values are not echoed back.
  static CliOptions parse(List<String> arguments) {
    int? capacity;
    String? prerequisiteCourseId;
    var showHelp = false;

    for (var index = 0; index < arguments.length; index++) {
      final argument = arguments[index];
      if (argument == '-h' || argument == '--help') {
        showHelp = true;
        continue;
      }

      final separator = argument.indexOf('=');
      final name = separator < 0 ? argument : argument.substring(0, separator);
      if (name != '--capacity' && name != '--prerequisite') {
        throw const FormatException('Unknown option.');
      }

      final String value;
      if (separator >= 0) {
        value = argument.substring(separator + 1);
      } else {
        index++;
        if (index >= arguments.length) {
          throw FormatException('Missing value for $name.');
        }
        value = arguments[index];
      }

      if (name == '--capacity') {
        if (capacity != null) {
          throw const FormatException('--capacity given more than once.');
        }
        final parsed = _capacityPattern.hasMatch(value)
            ? int.parse(value)
            : null;
        if (parsed == null || parsed < 1) {
          throw const FormatException(
            '--capacity must be a whole number from 1 to $maxCapacity.',
          );
        }
        capacity = parsed;
      } else {
        if (prerequisiteCourseId != null) {
          throw const FormatException('--prerequisite given more than once.');
        }
        if (!isValidIdentifier(value)) {
          throw const FormatException(
            '--prerequisite must be $identifierRuleDescription.',
          );
        }
        prerequisiteCourseId = value;
      }
    }

    return CliOptions(
      capacity: capacity ?? defaultCapacity,
      prerequisiteCourseId:
          prerequisiteCourseId ?? EnrollmentService.defaultPrerequisiteCourseId,
      showHelp: showHelp,
    );
  }
}
