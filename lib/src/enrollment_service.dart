import 'dart:collection';

import 'learner.dart';
import 'operation_result.dart';
import 'validation.dart';

/// A rejected request: the status and message to return to the caller.
typedef _Rejection = ({OperationStatus status, String message});

/// Enrollment, drop and FIFO waitlist promotion for one course offering.
///
/// State is held in memory and is lost when the process exits.
///
/// Every operation is synchronous and runs to completion without an `await`,
/// so within a single Dart isolate no other code can observe or interleave
/// with a half-applied change. That is the whole concurrency model: there is
/// no locking, and the service must not be shared across isolates or
/// processes.
///
/// Each operation validates first and mutates last, so a rejected request
/// leaves state exactly as it was.
///
/// Invariants (asserted after every mutation):
///  * enrolled count never exceeds [capacity];
///  * a learner is never both enrolled and waitlisted;
///  * only registered learners are enrolled or waitlisted;
///  * a non-empty waitlist implies the course is full.
/// "No duplicates" is guaranteed structurally by using sets.
class EnrollmentService {
  /// Creates a service for one offering.
  ///
  /// Throws [ArgumentError] if [capacity] is not positive or
  /// [prerequisiteCourseId] is not a valid identifier. Configuration errors
  /// are programming/startup errors, so they throw instead of returning a
  /// result.
  EnrollmentService({
    required this.capacity,
    this.prerequisiteCourseId = defaultPrerequisiteCourseId,
  }) {
    if (capacity < 1) {
      throw ArgumentError.value(
        capacity,
        'capacity',
        'must be a positive integer',
      );
    }
    if (!isValidIdentifier(prerequisiteCourseId)) {
      throw ArgumentError.value(
        prerequisiteCourseId,
        'prerequisiteCourseId',
        'must be $identifierRuleDescription',
      );
    }
  }

  static const String defaultPrerequisiteCourseId = 'IT-BASICS';

  /// Maximum number of enrolled learners. Fixed for the service's lifetime.
  final int capacity;

  /// The single course a learner must have completed to enroll or be promoted.
  final String prerequisiteCourseId;

  final Map<String, Learner> _learnersById = {};

  // LinkedHashSet gives O(1) membership checks, rejects duplicates by
  // construction and iterates in insertion order, which is exactly the FIFO
  // order the waitlist needs. A learner who leaves and rejoins is re-inserted
  // at the back.
  final LinkedHashSet<String> _enrolledLearnerIds = LinkedHashSet();
  final LinkedHashSet<String> _waitlistedLearnerIds = LinkedHashSet();

  // --- Read-only views -----------------------------------------------------
  // Each getter returns an unmodifiable *copy*, not a live view: callers
  // cannot mutate service state, and a snapshot does not change underneath
  // them when later operations run.

  /// Registered learners keyed by ID.
  Map<String, Learner> get learners => Map.unmodifiable(_learnersById);

  /// Enrolled learner IDs in the order they were enrolled.
  List<String> get enrolledLearnerIds => List.unmodifiable(_enrolledLearnerIds);

  /// Waitlisted learner IDs in FIFO order (index 0 is promoted first).
  List<String> get waitlistedLearnerIds =>
      List.unmodifiable(_waitlistedLearnerIds);

  int get availableSeats => capacity - _enrolledLearnerIds.length;

  bool get isFull => availableSeats == 0;

  // --- Learner management --------------------------------------------------

  /// Registers a new learner, optionally with already-completed courses.
  OperationResult registerLearner(
    String learnerId, {
    Iterable<String> completedCourseIds = const [],
  }) {
    if (!isValidIdentifier(learnerId)) return _invalidLearnerId();
    // Copy once so a lazy or one-shot iterable is validated and stored
    // consistently.
    final courseIds = completedCourseIds.toList();
    if (!courseIds.every(isValidIdentifier)) return _invalidCourseId();
    if (_learnersById.containsKey(learnerId)) {
      return OperationResult(
        OperationStatus.learnerAlreadyRegistered,
        'Learner $learnerId is already registered.',
      );
    }

    _learnersById[learnerId] = Learner(
      id: learnerId,
      completedCourseIds: courseIds,
    );
    _assertInvariants();
    return OperationResult(
      OperationStatus.registered,
      'Learner $learnerId registered.',
    );
  }

  /// Records that a learner has completed a course.
  ///
  /// This never enrolls or waitlists anyone; the learner must still request
  /// enrollment.
  OperationResult recordCourseCompletion(String learnerId, String courseId) {
    if (!isValidIdentifier(learnerId)) return _invalidLearnerId();
    if (!isValidIdentifier(courseId)) return _invalidCourseId();
    final learner = _learnersById[learnerId];
    if (learner == null) return _learnerNotFound(learnerId);
    if (learner.hasCompleted(courseId)) {
      return OperationResult(
        OperationStatus.completionAlreadyRecorded,
        'Learner $learnerId has already completed $courseId.',
      );
    }

    _learnersById[learnerId] = learner.withCompletedCourse(courseId);
    _assertInvariants();
    return OperationResult(
      OperationStatus.completionRecorded,
      'Recorded completion of $courseId for learner $learnerId.',
    );
  }

  /// Removes a recorded course completion from a learner.
  ///
  /// Policy: revoking the prerequisite does not cancel an existing enrollment
  /// and does not immediately remove the learner from the waitlist.
  /// Eligibility is re-checked only at the two decision points, enrollment
  /// and promotion.
  OperationResult revokeCourseCompletion(String learnerId, String courseId) {
    if (!isValidIdentifier(learnerId)) return _invalidLearnerId();
    if (!isValidIdentifier(courseId)) return _invalidCourseId();
    final learner = _learnersById[learnerId];
    if (learner == null) return _learnerNotFound(learnerId);
    if (!learner.hasCompleted(courseId)) {
      return OperationResult(
        OperationStatus.completionNotRecorded,
        'Learner $learnerId has no recorded completion of $courseId.',
      );
    }

    _learnersById[learnerId] = learner.withoutCompletedCourse(courseId);
    _assertInvariants();
    return OperationResult(
      OperationStatus.completionRevoked,
      'Revoked completion of $courseId for learner $learnerId.',
    );
  }

  // --- Enrollment workflow -------------------------------------------------

  /// Enrolls a learner, or adds them to the waitlist when the course is full.
  ///
  /// Checks run in a fixed order: ID format, learner exists, already enrolled
  /// or waitlisted, prerequisite, capacity. The duplicate check comes before
  /// the prerequisite check so an enrolled learner who later loses
  /// eligibility is told "already enrolled", consistent with eligibility
  /// changes not cancelling an enrollment.
  EnrollmentResult enroll(String learnerId) {
    final rejection = _rejectUnknownLearner(learnerId);
    if (rejection != null) {
      return EnrollmentResult(rejection.status, rejection.message);
    }
    if (_enrolledLearnerIds.contains(learnerId)) {
      return EnrollmentResult(
        OperationStatus.alreadyEnrolled,
        'Learner $learnerId is already enrolled.',
      );
    }
    if (_waitlistedLearnerIds.contains(learnerId)) {
      final position = _waitlistedLearnerIds.toList().indexOf(learnerId) + 1;
      return EnrollmentResult(
        OperationStatus.alreadyWaitlisted,
        'Learner $learnerId is already on the waitlist at position $position.',
        waitlistPosition: position,
      );
    }
    if (!_isEligible(learnerId)) {
      return EnrollmentResult(
        OperationStatus.prerequisiteNotMet,
        'Learner $learnerId has not completed the prerequisite '
        '$prerequisiteCourseId.',
      );
    }

    if (!isFull) {
      _enrolledLearnerIds.add(learnerId);
      _assertInvariants();
      return EnrollmentResult(
        OperationStatus.enrolled,
        'Learner $learnerId enrolled.',
      );
    }

    _waitlistedLearnerIds.add(learnerId);
    _assertInvariants();
    final position = _waitlistedLearnerIds.length;
    return EnrollmentResult(
      OperationStatus.waitlisted,
      'Course is full. Learner $learnerId added to the waitlist at position '
      '$position.',
      waitlistPosition: position,
    );
  }

  /// Drops an enrolled learner and promotes from the waitlist into the freed
  /// seat.
  ///
  /// Only enrolled learners can drop. A waitlisted learner's request is
  /// rejected with [OperationStatus.cannotDropWaitlisted] because waitlist
  /// cancellation is outside this feature's scope.
  DropResult drop(String learnerId) {
    final rejection = _rejectUnknownLearner(learnerId);
    if (rejection != null) {
      return DropResult(rejection.status, rejection.message);
    }
    if (_waitlistedLearnerIds.contains(learnerId)) {
      return DropResult(
        OperationStatus.cannotDropWaitlisted,
        'Learner $learnerId is on the waitlist, not enrolled. Leaving the '
        'waitlist is not supported.',
      );
    }
    if (!_enrolledLearnerIds.contains(learnerId)) {
      return DropResult(
        OperationStatus.notEnrolled,
        'Learner $learnerId is not enrolled.',
      );
    }

    _enrolledLearnerIds.remove(learnerId);
    final removedIneligible = <String>[];
    final promoted = _promoteFromWaitlist(removedIneligible);
    _assertInvariants();

    final message = StringBuffer('Learner $learnerId dropped.');
    if (removedIneligible.isNotEmpty) {
      message.write(
        ' Removed from the waitlist (prerequisite no longer met): '
        '${removedIneligible.join(', ')}.',
      );
    }
    if (promoted != null) {
      message.write(' Learner $promoted promoted from the waitlist.');
    }
    return DropResult(
      OperationStatus.dropped,
      message.toString(),
      promotedLearnerId: promoted,
      removedIneligibleLearnerIds: removedIneligible,
    );
  }

  // --- Internals -----------------------------------------------------------

  /// Gives the free seat to the earliest eligible waitlisted learner and
  /// returns their ID, or null if nobody could be promoted.
  ///
  /// Policy: eligibility is re-checked at promotion time. A learner who no
  /// longer meets the prerequisite is skipped AND removed from the waitlist
  /// (recorded in [removedIneligible]); they must request enrollment again
  /// once eligible and rejoin at the back.
  ///
  /// Removal is what keeps "non-empty waitlist implies full" true: if
  /// ineligible learners stayed queued while a seat sat empty, the next new
  /// request would take that seat ahead of everyone still waiting.
  String? _promoteFromWaitlist(List<String> removedIneligible) {
    while (!isFull && _waitlistedLearnerIds.isNotEmpty) {
      final candidateId = _waitlistedLearnerIds.first;
      _waitlistedLearnerIds.remove(candidateId);
      if (_isEligible(candidateId)) {
        _enrolledLearnerIds.add(candidateId);
        return candidateId;
      }
      removedIneligible.add(candidateId);
    }
    return null;
  }

  bool _isEligible(String learnerId) =>
      _learnersById[learnerId]!.hasCompleted(prerequisiteCourseId);

  /// Shared first two checks for enroll and drop: ID format, then existence.
  _Rejection? _rejectUnknownLearner(String learnerId) {
    if (!isValidIdentifier(learnerId)) {
      final invalid = _invalidLearnerId();
      return (status: invalid.status, message: invalid.message);
    }
    if (!_learnersById.containsKey(learnerId)) {
      final notFound = _learnerNotFound(learnerId);
      return (status: notFound.status, message: notFound.message);
    }
    return null;
  }

  // Invalid identifiers are deliberately not echoed back: they are untrusted
  // input of arbitrary length and may contain control characters.
  OperationResult _invalidLearnerId() => const OperationResult(
    OperationStatus.invalidLearnerId,
    'Invalid learner ID: must be $identifierRuleDescription.',
  );

  OperationResult _invalidCourseId() => const OperationResult(
    OperationStatus.invalidCourseId,
    'Invalid course ID: must be $identifierRuleDescription.',
  );

  OperationResult _learnerNotFound(String learnerId) => OperationResult(
    OperationStatus.learnerNotFound,
    'Learner $learnerId is not registered.',
  );

  /// Fails fast in tests and debug runs (asserts are off in release builds)
  /// if a mutation ever breaks a documented invariant.
  void _assertInvariants() {
    assert(_enrolledLearnerIds.length <= capacity, 'capacity exceeded');
    assert(
      _enrolledLearnerIds.intersection(_waitlistedLearnerIds).isEmpty,
      'learner both enrolled and waitlisted',
    );
    assert(
      _enrolledLearnerIds.every(_learnersById.containsKey) &&
          _waitlistedLearnerIds.every(_learnersById.containsKey),
      'unregistered learner enrolled or waitlisted',
    );
    assert(
      _waitlistedLearnerIds.isEmpty || isFull,
      'waitlist is non-empty while a seat is free',
    );
  }
}
