import 'package:course_waitlist/course_waitlist.dart';
import 'package:test/test.dart';

const prerequisite = EnrollmentService.defaultPrerequisiteCourseId;

/// Registers each ID as a learner who has completed the prerequisite.
void registerEligible(EnrollmentService service, List<String> learnerIds) {
  for (final id in learnerIds) {
    final result = service.registerLearner(
      id,
      completedCourseIds: [prerequisite],
    );
    expect(result.status, OperationStatus.registered);
  }
}

/// Checks the documented invariants through the public API only.
void expectInvariantsHold(EnrollmentService service) {
  final enrolled = service.enrolledLearnerIds;
  final waitlisted = service.waitlistedLearnerIds;
  final registered = service.learners.keys.toSet();

  expect(enrolled.length, lessThanOrEqualTo(service.capacity));
  expect(enrolled.toSet().length, enrolled.length, reason: 'duplicates');
  expect(waitlisted.toSet().length, waitlisted.length, reason: 'duplicates');
  expect(enrolled.toSet().intersection(waitlisted.toSet()), isEmpty);
  expect(registered.containsAll(enrolled), isTrue);
  expect(registered.containsAll(waitlisted), isTrue);
  if (waitlisted.isNotEmpty) {
    expect(service.isFull, isTrue, reason: 'waitlist while a seat is free');
  }
  expect(service.availableSeats, service.capacity - enrolled.length);
}

/// A comparable copy of everything observable about the service's state.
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

  setUp(() {
    service = EnrollmentService(capacity: 2);
  });

  tearDown(() => expectInvariantsHold(service));

  group('configuration', () {
    test('uses IT-BASICS as the default prerequisite', () {
      expect(service.prerequisiteCourseId, 'IT-BASICS');
    });

    test('rejects a non-positive capacity', () {
      expect(() => EnrollmentService(capacity: 0), throwsArgumentError);
      expect(() => EnrollmentService(capacity: -1), throwsArgumentError);
    });

    test('rejects an invalid prerequisite course ID', () {
      expect(
        () => EnrollmentService(capacity: 1, prerequisiteCourseId: 'bad id'),
        throwsArgumentError,
      );
    });
  });

  group('learner registration', () {
    test('registers a learner with no completed courses', () {
      final result = service.registerLearner('alice');

      expect(result.status, OperationStatus.registered);
      expect(result.isSuccess, isTrue);
      expect(service.learners['alice']!.completedCourseIds, isEmpty);
    });

    test('rejects a duplicate registration and keeps the original record', () {
      service.registerLearner('alice', completedCourseIds: [prerequisite]);

      final result = service.registerLearner('alice');

      expect(result.status, OperationStatus.learnerAlreadyRegistered);
      expect(service.learners['alice']!.hasCompleted(prerequisite), isTrue);
    });

    test('treats IDs as case-sensitive', () {
      expect(service.registerLearner('alice').isSuccess, isTrue);
      expect(service.registerLearner('Alice').isSuccess, isTrue);
      expect(service.learners.keys, ['alice', 'Alice']);
    });

    for (final invalidId in [
      '',
      ' ',
      ' alice',
      'alice ',
      'alice\n',
      'al ice',
      'alice!',
      'ali/ce',
      'álice',
      'a' * 33,
    ]) {
      test('rejects invalid learner ID ${invalidId.codeUnits}', () {
        final result = service.registerLearner(invalidId);

        expect(result.status, OperationStatus.invalidLearnerId);
        expect(service.learners, isEmpty);
      });
    }

    test('accepts a 32-character ID using every allowed character class', () {
      final id = 'Ab1_-${'x' * 27}';
      expect(id.length, 32);
      expect(service.registerLearner(id).status, OperationStatus.registered);
    });

    test('rejects registration when any completed course ID is invalid', () {
      final result = service.registerLearner(
        'alice',
        completedCourseIds: [prerequisite, 'bad id'],
      );

      expect(result.status, OperationStatus.invalidCourseId);
      expect(service.learners, isEmpty);
    });
  });

  group('course completion', () {
    test('recording the prerequisite makes a learner eligible', () {
      service.registerLearner('alice');
      expect(
        service.enroll('alice').status,
        OperationStatus.prerequisiteNotMet,
      );

      final result = service.recordCourseCompletion('alice', prerequisite);

      expect(result.status, OperationStatus.completionRecorded);
      expect(service.enroll('alice').status, OperationStatus.enrolled);
    });

    test('recording a completion does not enroll the learner', () {
      service.registerLearner('alice');
      service.recordCourseCompletion('alice', prerequisite);

      expect(service.enrolledLearnerIds, isEmpty);
    });

    test('rejects recording the same completion twice', () {
      registerEligible(service, ['alice']);

      final result = service.recordCourseCompletion('alice', prerequisite);

      expect(result.status, OperationStatus.completionAlreadyRecorded);
    });

    test('rejects revoking a completion that was never recorded', () {
      service.registerLearner('alice');

      final result = service.revokeCourseCompletion('alice', prerequisite);

      expect(result.status, OperationStatus.completionNotRecorded);
    });

    test('rejects unknown learners and invalid IDs without changes', () {
      registerEligible(service, ['alice']);
      final before = stateOf(service);

      expect(
        service.recordCourseCompletion('ghost', prerequisite).status,
        OperationStatus.learnerNotFound,
      );
      expect(
        service.revokeCourseCompletion('ghost', prerequisite).status,
        OperationStatus.learnerNotFound,
      );
      expect(
        service.recordCourseCompletion('bad id', prerequisite).status,
        OperationStatus.invalidLearnerId,
      );
      expect(
        service.recordCourseCompletion('alice', 'bad id').status,
        OperationStatus.invalidCourseId,
      );
      expect(
        service.revokeCourseCompletion('alice', '').status,
        OperationStatus.invalidCourseId,
      );
      expect(stateOf(service), before);
    });

    test('completing a different course does not satisfy the prerequisite', () {
      service.registerLearner('alice', completedCourseIds: ['OTHER-101']);

      expect(
        service.enroll('alice').status,
        OperationStatus.prerequisiteNotMet,
      );
    });

    test('honours a custom prerequisite course ID', () {
      service = EnrollmentService(capacity: 1, prerequisiteCourseId: 'MATH-1');
      service.registerLearner('alice', completedCourseIds: ['IT-BASICS']);
      service.registerLearner('bob', completedCourseIds: ['MATH-1']);

      expect(
        service.enroll('alice').status,
        OperationStatus.prerequisiteNotMet,
      );
      expect(service.enroll('bob').status, OperationStatus.enrolled);
    });
  });

  group('enrollment with available capacity (AC1)', () {
    test('enrolls an eligible learner', () {
      registerEligible(service, ['alice']);

      final result = service.enroll('alice');

      expect(result.status, OperationStatus.enrolled);
      expect(result.isSuccess, isTrue);
      expect(result.waitlistPosition, isNull);
      expect(service.enrolledLearnerIds, ['alice']);
      expect(service.waitlistedLearnerIds, isEmpty);
      expect(service.availableSeats, 1);
    });

    test('fills the course exactly to capacity', () {
      registerEligible(service, ['alice', 'bob']);

      service.enroll('alice');
      service.enroll('bob');

      expect(service.enrolledLearnerIds, ['alice', 'bob']);
      expect(service.isFull, isTrue);
      expect(service.availableSeats, 0);
    });
  });

  group('enrollment at full capacity (AC2)', () {
    setUp(() {
      registerEligible(service, ['alice', 'bob', 'carol', 'dave']);
      service.enroll('alice');
      service.enroll('bob');
    });

    test('waitlists eligible learners in request order', () {
      final carol = service.enroll('carol');
      final dave = service.enroll('dave');

      expect(carol.status, OperationStatus.waitlisted);
      expect(carol.isSuccess, isTrue);
      expect(carol.waitlistPosition, 1);
      expect(dave.waitlistPosition, 2);
      expect(service.enrolledLearnerIds, ['alice', 'bob']);
      expect(service.waitlistedLearnerIds, ['carol', 'dave']);
    });

    test('does not waitlist an ineligible learner', () {
      service.registerLearner('erin');

      final result = service.enroll('erin');

      expect(result.status, OperationStatus.prerequisiteNotMet);
      expect(service.waitlistedLearnerIds, isEmpty);
    });
  });

  group('duplicate enrollment requests (AC2)', () {
    setUp(() {
      registerEligible(service, ['alice', 'bob', 'carol', 'dave']);
      service.enroll('alice');
      service.enroll('bob');
      service.enroll('carol');
      service.enroll('dave');
    });

    test('an enrolled learner is not enrolled or waitlisted again', () {
      final before = stateOf(service);

      final result = service.enroll('alice');

      expect(result.status, OperationStatus.alreadyEnrolled);
      expect(result.isSuccess, isFalse);
      expect(stateOf(service), before);
    });

    test('a waitlisted learner keeps one entry and their position', () {
      final before = stateOf(service);

      final result = service.enroll('dave');

      expect(result.status, OperationStatus.alreadyWaitlisted);
      expect(result.waitlistPosition, 2);
      expect(stateOf(service), before);
    });

    test('duplicate check runs before the prerequisite check', () {
      service.revokeCourseCompletion('alice', prerequisite);
      service.revokeCourseCompletion('carol', prerequisite);

      expect(service.enroll('alice').status, OperationStatus.alreadyEnrolled);
      expect(service.enroll('carol').status, OperationStatus.alreadyWaitlisted);
    });
  });

  group('prerequisite failure (AC4)', () {
    test('an ineligible learner is not enrolled even with free seats', () {
      service.registerLearner('alice');
      final before = stateOf(service);

      final result = service.enroll('alice');

      expect(result.status, OperationStatus.prerequisiteNotMet);
      expect(result.isSuccess, isFalse);
      expect(result.message, contains(prerequisite));
      expect(stateOf(service), before);
    });
  });

  group('drop and FIFO promotion (AC3)', () {
    setUp(() {
      registerEligible(service, ['alice', 'bob', 'carol', 'dave']);
      service.enroll('alice');
      service.enroll('bob');
    });

    test('dropping with an empty waitlist just frees the seat', () {
      final result = service.drop('alice');

      expect(result.status, OperationStatus.dropped);
      expect(result.promotedLearnerId, isNull);
      expect(result.removedIneligibleLearnerIds, isEmpty);
      expect(service.enrolledLearnerIds, ['bob']);
      expect(service.availableSeats, 1);
    });

    test('promotes the earliest waitlisted learner', () {
      service.enroll('carol');
      service.enroll('dave');

      final result = service.drop('alice');

      expect(result.status, OperationStatus.dropped);
      expect(result.promotedLearnerId, 'carol');
      expect(service.enrolledLearnerIds, ['bob', 'carol']);
      expect(service.waitlistedLearnerIds, ['dave']);
      expect(service.isFull, isTrue);
    });

    test('successive drops promote in FIFO order', () {
      service.enroll('carol');
      service.enroll('dave');

      expect(service.drop('bob').promotedLearnerId, 'carol');
      expect(service.drop('alice').promotedLearnerId, 'dave');
      expect(service.enrolledLearnerIds, ['carol', 'dave']);
      expect(service.waitlistedLearnerIds, isEmpty);
    });
  });

  group('eligibility changes and promotion policy (AC3, AC4)', () {
    setUp(() {
      registerEligible(service, ['alice', 'bob', 'carol', 'dave', 'erin']);
      service.enroll('alice');
      service.enroll('bob');
    });

    test('skips and removes an ineligible learner at the front', () {
      service.enroll('carol');
      service.enroll('dave');
      service.revokeCourseCompletion('carol', prerequisite);

      final result = service.drop('alice');

      expect(result.promotedLearnerId, 'dave');
      expect(result.removedIneligibleLearnerIds, ['carol']);
      expect(result.message, contains('carol'));
      expect(service.enrolledLearnerIds, ['bob', 'dave']);
      expect(service.waitlistedLearnerIds, isEmpty);
    });

    test('removes several ineligible learners before promoting', () {
      service.enroll('carol');
      service.enroll('dave');
      service.enroll('erin');
      service.revokeCourseCompletion('carol', prerequisite);
      service.revokeCourseCompletion('dave', prerequisite);

      final result = service.drop('alice');

      expect(result.promotedLearnerId, 'erin');
      expect(result.removedIneligibleLearnerIds, ['carol', 'dave']);
      expect(service.waitlistedLearnerIds, isEmpty);
    });

    test('leaves the seat open when nobody waiting is eligible', () {
      service.enroll('carol');
      service.enroll('dave');
      service.revokeCourseCompletion('carol', prerequisite);
      service.revokeCourseCompletion('dave', prerequisite);

      final result = service.drop('alice');

      expect(result.status, OperationStatus.dropped);
      expect(result.promotedLearnerId, isNull);
      expect(result.removedIneligibleLearnerIds, ['carol', 'dave']);
      expect(service.enrolledLearnerIds, ['bob']);
      expect(service.waitlistedLearnerIds, isEmpty);
      expect(service.availableSeats, 1);
    });

    test('does not remove ineligible learners behind the promoted one', () {
      service.enroll('carol');
      service.enroll('dave');
      service.revokeCourseCompletion('dave', prerequisite);

      final result = service.drop('alice');

      expect(result.promotedLearnerId, 'carol');
      expect(result.removedIneligibleLearnerIds, isEmpty);
      expect(service.waitlistedLearnerIds, ['dave']);
    });

    test('a removed learner rejoins at the back once eligible again', () {
      service.enroll('carol');
      service.enroll('dave');
      service.enroll('erin');
      service.revokeCourseCompletion('carol', prerequisite);
      service.drop('alice'); // carol removed, dave promoted, erin waiting

      expect(
        service.enroll('carol').status,
        OperationStatus.prerequisiteNotMet,
      );
      service.recordCourseCompletion('carol', prerequisite);
      final result = service.enroll('carol');

      expect(result.status, OperationStatus.waitlisted);
      expect(service.waitlistedLearnerIds, ['erin', 'carol']);
    });

    test('eligibility regained before promotion keeps the queue position', () {
      service.enroll('carol');
      service.enroll('dave');
      service.revokeCourseCompletion('carol', prerequisite);
      service.recordCourseCompletion('carol', prerequisite);

      expect(service.drop('alice').promotedLearnerId, 'carol');
    });

    test('revoking the prerequisite does not cancel an enrollment', () {
      final result = service.revokeCourseCompletion('alice', prerequisite);

      expect(result.status, OperationStatus.completionRevoked);
      expect(service.enrolledLearnerIds, ['alice', 'bob']);
    });

    test(
      'revoking the prerequisite does not immediately leave the waitlist',
      () {
        service.enroll('carol');

        service.revokeCourseCompletion('carol', prerequisite);

        expect(service.waitlistedLearnerIds, ['carol']);
      },
    );

    test('an enrolled learner who lost eligibility can still drop', () {
      service.enroll('carol');
      service.revokeCourseCompletion('alice', prerequisite);

      final result = service.drop('alice');

      expect(result.status, OperationStatus.dropped);
      expect(result.promotedLearnerId, 'carol');
    });
  });

  group('invalid and repeated drops (AC5)', () {
    setUp(() {
      registerEligible(service, ['alice', 'bob', 'carol', 'dave']);
      service.enroll('alice');
      service.enroll('bob');
      service.enroll('carol');
    });

    test('a repeated drop is rejected and promotes nobody', () {
      service.enroll('dave');
      expect(service.drop('alice').promotedLearnerId, 'carol');
      final before = stateOf(service);

      final result = service.drop('alice');

      expect(result.status, OperationStatus.notEnrolled);
      expect(result.isSuccess, isFalse);
      expect(result.promotedLearnerId, isNull);
      expect(stateOf(service), before);
      expect(service.waitlistedLearnerIds, ['dave']);
    });

    test('rejects a drop from a registered learner who never enrolled', () {
      final before = stateOf(service);

      final result = service.drop('dave');

      expect(result.status, OperationStatus.notEnrolled);
      expect(stateOf(service), before);
    });

    test('rejects a drop from a waitlisted learner', () {
      final before = stateOf(service);

      final result = service.drop('carol');

      expect(result.status, OperationStatus.cannotDropWaitlisted);
      expect(stateOf(service), before);
    });

    test('rejects a drop for an unknown learner', () {
      final before = stateOf(service);

      final result = service.drop('ghost');

      expect(result.status, OperationStatus.learnerNotFound);
      expect(stateOf(service), before);
    });

    test('rejects a drop with an invalid ID', () {
      final before = stateOf(service);

      final result = service.drop('not valid!');

      expect(result.status, OperationStatus.invalidLearnerId);
      expect(stateOf(service), before);
    });
  });

  group('invalid enrollment requests (AC5)', () {
    test('rejects an unknown learner', () {
      final result = service.enroll('ghost');

      expect(result.status, OperationStatus.learnerNotFound);
      expect(service.enrolledLearnerIds, isEmpty);
    });

    test('rejects an invalid ID without echoing it back', () {
      final result = service.enroll('<script>\n');

      expect(result.status, OperationStatus.invalidLearnerId);
      expect(result.message, isNot(contains('<script>')));
      expect(service.enrolledLearnerIds, isEmpty);
    });
  });

  group('re-enrollment after a drop', () {
    test('a dropped learner can enroll again when a seat is free', () {
      registerEligible(service, ['alice']);
      service.enroll('alice');
      service.drop('alice');

      expect(service.enroll('alice').status, OperationStatus.enrolled);
      expect(service.enrolledLearnerIds, ['alice']);
    });

    test('a dropped learner joins the back of the waitlist when full', () {
      registerEligible(service, ['alice', 'bob', 'carol', 'dave']);
      service.enroll('alice');
      service.enroll('bob');
      service.enroll('carol');
      service.enroll('dave');
      service.drop('alice'); // carol promoted, dave waiting

      final result = service.enroll('alice');

      expect(result.status, OperationStatus.waitlisted);
      expect(result.waitlistPosition, 2);
      expect(service.waitlistedLearnerIds, ['dave', 'alice']);
    });
  });

  group('snapshots do not expose internal state', () {
    setUp(() {
      registerEligible(service, ['alice', 'bob', 'carol']);
      service.enroll('alice');
      service.enroll('bob');
      service.enroll('carol');
    });

    test('returned collections cannot be modified', () {
      expect(() => service.enrolledLearnerIds.add('x'), throwsUnsupportedError);
      expect(() => service.enrolledLearnerIds.clear(), throwsUnsupportedError);
      expect(
        () => service.waitlistedLearnerIds.remove('carol'),
        throwsUnsupportedError,
      );
      expect(() => service.learners.remove('alice'), throwsUnsupportedError);
      expect(
        () => service.learners['alice']!.completedCourseIds.clear(),
        throwsUnsupportedError,
      );
      expect(service.enrolledLearnerIds, ['alice', 'bob']);
      expect(service.waitlistedLearnerIds, ['carol']);
    });

    test('a snapshot does not change when the service changes later', () {
      final enrolledBefore = service.enrolledLearnerIds;
      final waitlistedBefore = service.waitlistedLearnerIds;
      final aliceBefore = service.learners['alice']!;

      service.drop('alice');
      service.revokeCourseCompletion('alice', prerequisite);

      expect(enrolledBefore, ['alice', 'bob']);
      expect(waitlistedBefore, ['carol']);
      expect(aliceBefore.hasCompleted(prerequisite), isTrue);
    });

    test('a drop result cannot be used to alter the removed-learner list', () {
      final result = service.drop('alice');

      expect(
        () => result.removedIneligibleLearnerIds.add('x'),
        throwsUnsupportedError,
      );
    });

    test('mutating the list passed to registerLearner has no effect', () {
      final courses = [prerequisite];
      service.registerLearner('dave', completedCourseIds: courses);

      courses.clear();

      expect(service.learners['dave']!.hasCompleted(prerequisite), isTrue);
    });
  });

  test('invariants hold across a long mixed sequence of requests', () {
    service = EnrollmentService(capacity: 3);
    final ids = [for (var i = 0; i < 8; i++) 'learner-$i'];
    registerEligible(service, ids);

    // Deterministic mix of valid, duplicate and invalid requests.
    for (var step = 0; step < 200; step++) {
      final id = ids[(step * 7 + step ~/ 3) % ids.length];
      switch (step % 5) {
        case 0 || 1:
          service.enroll(id);
        case 2:
          service.drop(id);
        case 3:
          service.revokeCourseCompletion(id, prerequisite);
        case 4:
          service.recordCourseCompletion(id, prerequisite);
      }
      expectInvariantsHold(service);
    }
  });
}
