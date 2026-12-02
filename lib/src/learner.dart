/// An immutable record of a registered learner.
///
/// Eligibility changes never mutate an instance. The enrollment service
/// replaces the stored record with a new one, so a `Learner` handed to a
/// caller is a stable snapshot that cannot be used to alter service state.
///
/// The model does not validate identifiers itself; `EnrollmentService` is the
/// validation boundary and only stores learners whose IDs passed its checks.
final class Learner {
  Learner({required this.id, Iterable<String> completedCourseIds = const []})
    : completedCourseIds = Set.unmodifiable(completedCourseIds);

  /// Unique, case-sensitive learner identifier.
  final String id;

  /// IDs of the courses this learner has completed. Unmodifiable.
  final Set<String> completedCourseIds;

  bool hasCompleted(String courseId) => completedCourseIds.contains(courseId);

  /// Returns a copy that also records completion of [courseId].
  Learner withCompletedCourse(String courseId) =>
      Learner(id: id, completedCourseIds: {...completedCourseIds, courseId});

  /// Returns a copy with the completion of [courseId] removed.
  Learner withoutCompletedCourse(String courseId) => Learner(
    id: id,
    completedCourseIds: completedCourseIds.where((c) => c != courseId),
  );

  @override
  String toString() =>
      'Learner($id, completed: {${completedCourseIds.join(', ')}})';
}
