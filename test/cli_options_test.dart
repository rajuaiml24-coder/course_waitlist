import 'package:course_waitlist/course_waitlist.dart';
import 'package:test/test.dart';

void main() {
  test('uses documented defaults when no arguments are given', () {
    final options = CliOptions.parse([]);

    expect(options.capacity, 3);
    expect(options.prerequisiteCourseId, 'IT-BASICS');
    expect(options.showHelp, isFalse);
  });

  test('accepts "--name value" and "--name=value" forms', () {
    final spaced = CliOptions.parse([
      '--capacity',
      '5',
      '--prerequisite',
      'X1',
    ]);
    final joined = CliOptions.parse(['--prerequisite=X1', '--capacity=5']);

    for (final options in [spaced, joined]) {
      expect(options.capacity, 5);
      expect(options.prerequisiteCourseId, 'X1');
    }
  });

  test('accepts the capacity bounds', () {
    expect(CliOptions.parse(['--capacity', '1']).capacity, 1);
    expect(CliOptions.parse(['--capacity', '999999']).capacity, 999999);
  });

  test('recognises help flags', () {
    expect(CliOptions.parse(['--help']).showHelp, isTrue);
    expect(CliOptions.parse(['-h']).showHelp, isTrue);
  });

  for (final arguments in [
    ['--capacity', '0'],
    ['--capacity', '-1'],
    ['--capacity', '+2'],
    ['--capacity', '2.5'],
    ['--capacity', '0x10'],
    ['--capacity', ' 2'],
    ['--capacity', 'two'],
    ['--capacity', ''],
    ['--capacity='],
    ['--capacity', '1000000'],
    ['--capacity', '99999999999999999999'],
    ['--capacity'],
    ['--capacity', '2', '--capacity', '3'],
    ['--prerequisite'],
    ['--prerequisite', ''],
    ['--prerequisite', 'bad id'],
    ['--prerequisite', 'a' * 33],
    ['--prerequisite=A', '--prerequisite=B'],
    ['--unknown'],
    ['--Capacity', '2'],
    ['capacity', '2'],
    ['2'],
  ]) {
    test('rejects $arguments', () {
      expect(() => CliOptions.parse(arguments), throwsFormatException);
    });
  }

  test('error messages do not echo the invalid value', () {
    try {
      CliOptions.parse(['--capacity', 'evil-value']);
      fail('expected a FormatException');
    } on FormatException catch (error) {
      expect(error.message, isNot(contains('evil-value')));
    }
  });
}
