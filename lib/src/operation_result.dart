/// Outcome code of a service operation.
///
/// Every rejection has its own code so callers (and tests) can tell exactly
/// why a request was refused without parsing the message text.
enum OperationStatus {
  // Successful outcomes.
  registered(isSuccess: true),
  completionRecorded(isSuccess: true),
  completionRevoked(isSuccess: true),
  enrolled(isSuccess: true),
  waitlisted(isSuccess: true),
  dropped(isSuccess: true),

  // Rejections. None of these modify service state.
  invalidLearnerId(isSuccess: false),
  invalidCourseId(isSuccess: false),
  learnerAlreadyRegistered(isSuccess: false),
  learnerNotFound(isSuccess: false),
  completionAlreadyRecorded(isSuccess: false),
  completionNotRecorded(isSuccess: false),
  alreadyEnrolled(isSuccess: false),
  alreadyWaitlisted(isSuccess: false),
  prerequisiteNotMet(isSuccess: false),
  notEnrolled(isSuccess: false),
  cannotDropWaitlisted(isSuccess: false);

  const OperationStatus({required this.isSuccess});

  /// Whether the operation was carried out. When false, state is unchanged.
  final bool isSuccess;
}

/// Result of a service operation: a status code plus a readable message.
class OperationResult {
  const OperationResult(this.status, this.message);

  final OperationStatus status;
  final String message;

  bool get isSuccess => status.isSuccess;

  @override
  String toString() => '${status.name}: $message';
}

/// Result of an enrollment request.
final class EnrollmentResult extends OperationResult {
  const EnrollmentResult(super.status, super.message, {this.waitlistPosition});

  /// 1-based queue position when the status is [OperationStatus.waitlisted]
  /// or [OperationStatus.alreadyWaitlisted]; otherwise null.
  final int? waitlistPosition;
}

/// Result of a drop request, including what promotion did with the freed seat.
final class DropResult extends OperationResult {
  DropResult(
    super.status,
    super.message, {
    this.promotedLearnerId,
    List<String> removedIneligibleLearnerIds = const [],
  }) : removedIneligibleLearnerIds = List.unmodifiable(
         removedIneligibleLearnerIds,
       );

  /// The waitlisted learner who received the freed seat, or null when nobody
  /// was promoted (empty waitlist, no eligible learner, or a rejected drop).
  final String? promotedLearnerId;

  /// Learners removed from the waitlist during promotion because they no
  /// longer met the prerequisite, in the order they were skipped.
  final List<String> removedIneligibleLearnerIds;
}
