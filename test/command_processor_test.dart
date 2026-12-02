import 'package:course_waitlist/course_waitlist.dart';
import 'package:test/test.dart';

/// Everything observable about the service, for before/after comparisons.
Map<String, Object> stateOf(EnrollmentService service) => {
  'enrolled': service.enrolledLearnerIds,
  'waitlisted': service.waitlistedLearnerIds,
  'learners': {
    for (final learner in service.learners.values)
      learner.id: learner.completedCourseIds.toList(),
  },
};

void main() {
  late EnrollmentService service;
  late CommandProcessor processor;

  String run(String line) => processor.process(line).output;

  setUp(() {
    service = EnrollmentService(capacity: 2);
    processor = CommandProcessor(service);
  });

  group('register, complete and revoke', () {
    test('register without courses creates an ineligible learner', () {
      expect(
        run('register alice'),
        'OK [registered] Learner alice registered.',
      );
      expect(service.learners['alice']!.completedCourseIds, isEmpty);
    });

    test('register accepts completed course IDs', () {
      run('register alice IT-BASICS OTHER-1');

      expect(service.learners['alice']!.completedCourseIds, {
        'IT-BASICS',
        'OTHER-1',
      });
    });

    test('complete and revoke change eligibility', () {
      run('register alice');

      expect(
        run('complete alice IT-BASICS'),
        startsWith('OK [completionRecorded]'),
      );
      expect(service.learners['alice']!.hasCompleted('IT-BASICS'), isTrue);
      expect(
        run('revoke alice IT-BASICS'),
        startsWith('OK [completionRevoked]'),
      );
      expect(service.learners['alice']!.hasCompleted('IT-BASICS'), isFalse);
    });

    test('reports service rejections with their status code', () {
      run('register alice');

      expect(
        run('register alice'),
        startsWith('REJECTED [learnerAlreadyRegistered]'),
      );
      expect(
        run('revoke alice IT-BASICS'),
        startsWith('REJECTED [completionNotRecorded]'),
      );
      expect(
        run('complete ghost IT-BASICS'),
        startsWith('REJECTED [learnerNotFound]'),
      );
    });
  });

  group('enroll and drop', () {
    setUp(() {
      for (final id in ['alice', 'bob', 'carol', 'dave']) {
        run('register $id IT-BASICS');
      }
    });

    test('reports enrollment, then waitlist positions when full', () {
      expect(run('enroll alice'), 'OK [enrolled] Learner alice enrolled.');
      run('enroll bob');
      expect(
        run('enroll carol'),
        allOf(startsWith('OK [waitlisted]'), contains('position 1')),
      );
      expect(run('enroll dave'), contains('position 2'));
    });

    test('reports duplicate requests without changing state', () {
      run('enroll alice');
      run('enroll bob');
      run('enroll carol');
      final before = stateOf(service);

      expect(run('enroll alice'), startsWith('REJECTED [alreadyEnrolled]'));
      expect(
        run('enroll carol'),
        allOf(
          startsWith('REJECTED [alreadyWaitlisted]'),
          contains('position 1'),
        ),
      );
      expect(stateOf(service), before);
    });

    test('reports a prerequisite rejection', () {
      run('register erin');

      expect(
        run('enroll erin'),
        allOf(
          startsWith('REJECTED [prerequisiteNotMet]'),
          contains('IT-BASICS'),
        ),
      );
    });

    test('drop reports the promoted and the removed learners', () {
      run('enroll alice');
      run('enroll bob');
      run('enroll carol');
      run('enroll dave');
      run('revoke carol IT-BASICS');

      final output = run('drop alice');

      expect(output, startsWith('OK [dropped] Learner alice dropped.'));
      expect(output, contains('Removed from the waitlist'));
      expect(output, contains('carol'));
      expect(output, contains('Learner dave promoted'));
      expect(service.enrolledLearnerIds, ['bob', 'dave']);
    });

    test('reports repeated and waitlisted drops as rejections', () {
      run('enroll alice');
      run('enroll bob');
      run('enroll carol');
      run('drop alice');

      expect(run('drop alice'), startsWith('REJECTED [notEnrolled]'));
      run('enroll alice');
      expect(run('drop alice'), startsWith('REJECTED [cannotDropWaitlisted]'));
    });
  });

  group('status', () {
    test('shows an empty course', () {
      expect(
        run('status'),
        'Course status\n'
        '  Capacity:        2\n'
        '  Prerequisite:    IT-BASICS\n'
        '  Available seats: 2\n'
        '  Enrolled (0):    (none)\n'
        '  Waitlist (0):    (none)',
      );
    });

    test('shows enrolled learners and the waitlist in FIFO order', () {
      for (final id in ['alice', 'bob', 'carol', 'dave']) {
        run('register $id IT-BASICS');
        run('enroll $id');
      }

      expect(
        run('status'),
        'Course status\n'
        '  Capacity:        2\n'
        '  Prerequisite:    IT-BASICS\n'
        '  Available seats: 0\n'
        '  Enrolled (2):    alice, bob\n'
        '  Waitlist (2):    1. carol, 2. dave',
      );
    });

    test('shows the configured capacity and prerequisite', () {
      processor = CommandProcessor(
        EnrollmentService(capacity: 7, prerequisiteCourseId: 'MATH-1'),
      );

      expect(run('status'), contains('Capacity:        7'));
      expect(run('status'), contains('Prerequisite:    MATH-1'));
    });
  });

  group('help and exit', () {
    test('help lists every command', () {
      final output = run('help');

      for (final command in [
        'register',
        'complete',
        'revoke',
        'enroll',
        'drop',
        'status',
        'help',
        'exit',
      ]) {
        expect(output, contains(command));
      }
    });

    test('exit requests termination; other commands do not', () {
      expect(processor.process('exit').exitRequested, isTrue);
      expect(processor.process('status').exitRequested, isFalse);
      expect(processor.process('nonsense').exitRequested, isFalse);
      expect(processor.process('exit now').exitRequested, isFalse);
    });
  });

  group('malformed input', () {
    setUp(() {
      run('register alice IT-BASICS');
      run('enroll alice');
    });

    test('blank input produces no output', () {
      for (final line in ['', ' ', '\t', '   \t  ']) {
        expect(run(line), isEmpty);
      }
    });

    test('tolerates extra whitespace between and around tokens', () {
      run('  register \t bob   IT-BASICS  ');

      expect(run('\tenroll   bob '), 'OK [enrolled] Learner bob enrolled.');
    });

    test('rejects unknown commands without echoing them', () {
      for (final line in [
        'delete alice',
        'ENROLL alice',
        'Enroll alice',
        '; rm -rf /',
        '\x1b[2J',
      ]) {
        final output = run(line);
        expect(output, 'ERROR Unknown command. Type "help" to list commands.');
      }
    });

    for (final (line, usage) in [
      ('register', 'register <learner-id> [completed-course-id ...]'),
      ('complete', 'complete <learner-id> <course-id>'),
      ('complete alice', 'complete <learner-id> <course-id>'),
      ('complete alice A B', 'complete <learner-id> <course-id>'),
      ('revoke alice', 'revoke <learner-id> <course-id>'),
      ('enroll', 'enroll <learner-id>'),
      ('enroll alice bob', 'enroll <learner-id>'),
      ('drop', 'drop <learner-id>'),
      ('drop alice bob', 'drop <learner-id>'),
      ('status now', 'status'),
      ('help me', 'help'),
      ('exit now', 'exit'),
    ]) {
      test('wrong argument count for "$line" shows usage', () {
        expect(run(line), 'ERROR Usage: $usage');
      });
    }

    test('rejects invalid identifiers without echoing them', () {
      expect(run('enroll bad!id'), startsWith('REJECTED [invalidLearnerId]'));
      expect(run('drop bad!id'), startsWith('REJECTED [invalidLearnerId]'));
      expect(
        run('register ${'a' * 33}'),
        startsWith('REJECTED [invalidLearnerId]'),
      );
      expect(
        run('register bob bad/course'),
        startsWith('REJECTED [invalidCourseId]'),
      );
      expect(
        run('complete alice bad/course'),
        startsWith('REJECTED [invalidCourseId]'),
      );
      expect(run('enroll bad!id'), isNot(contains('bad!id')));
    });

    test('rejects an over-long line', () {
      final line = 'register bob ${'C ' * 600}';
      expect(line.length, greaterThan(CommandProcessor.maxLineLength));

      expect(run(line), startsWith('ERROR Input line is too long'));
      expect(service.learners.containsKey('bob'), isFalse);
    });

    test('no malformed input changes service state', () {
      final before = stateOf(service);

      for (final line in [
        '',
        'bogus',
        'enroll',
        'enroll alice extra',
        'drop',
        'drop bad!id',
        'drop ghost',
        'register',
        'register bad!id',
        'register bob bad/course',
        'complete alice',
        'revoke ghost IT-BASICS',
        'x' * 5000,
        'enroll \u0000',
        'enroll álice',
      ]) {
        processor.process(line);
      }

      expect(stateOf(service), before);
    });
  });
}
