# Design Specification

## Scope and service boundary

One course offering: enroll, drop and FIFO waitlist promotion. No starter
project was supplied, so this is the assessment's fallback: a small service
with an in-memory store and a command-line front end.

```
bin/course_waitlist.dart      stdin/stdout loop, startup arguments   (I/O only)
        │ one line of text
lib/src/command_processor.dart   parse command, check argument count (no I/O)
        │ typed method call
lib/src/enrollment_service.dart  all rules and all state             (no I/O)
```

`EnrollmentService` is the service boundary. It knows nothing about text or
terminals and can be used directly from code or tests. Supporting files:
`learner.dart` (model), `operation_result.dart` (results), `validation.dart`
(identifier rule), `cli_options.dart` (startup arguments).

## Data design

| Data | Structure | Why |
|---|---|---|
| Registered learners | `Map<String, Learner>` | Lookup by ID |
| Enrolled learners | `LinkedHashSet<String>` | No duplicates by construction; O(1) membership |
| Waitlist | `LinkedHashSet<String>` | Same, plus insertion-order iteration = FIFO |

`Learner` is immutable: an ID and an unmodifiable set of completed course IDs.
An eligibility change replaces the stored record with a new instance.

All state is private. Getters return unmodifiable **copies**, so callers can
neither mutate state nor see a snapshot change later.

## API

| Method | Result |
|---|---|
| `EnrollmentService({capacity, prerequisiteCourseId = 'IT-BASICS'})` | Throws `ArgumentError` on invalid configuration |
| `registerLearner(id, {completedCourseIds})` | `OperationResult` |
| `recordCourseCompletion(learnerId, courseId)` / `revokeCourseCompletion(...)` | `OperationResult` |
| `enroll(learnerId)` | `EnrollmentResult` (adds `waitlistPosition`) |
| `drop(learnerId)` | `DropResult` (adds `promotedLearnerId`, `removedIneligibleLearnerIds`) |
| `learners`, `enrolledLearnerIds`, `waitlistedLearnerIds`, `availableSeats`, `isFull` | Read-only snapshots |

Every result carries an `OperationStatus` code and a message. Each rejection
has its own code, so callers never parse message text. Expected failures are
returned, not thrown.

## Rules and assumptions

**Prerequisite.** The offering has exactly one prerequisite course ID, fixed at
startup. A learner is eligible if their completed courses include it.

**Enroll**, in this order; the first failing check is returned and nothing
changes:

1. ID format → `invalidLearnerId`
2. Learner registered → `learnerNotFound`
3. Already enrolled / waitlisted → `alreadyEnrolled` / `alreadyWaitlisted`
4. Prerequisite → `prerequisiteNotMet`
5. Seat free → `enrolled`; otherwise appended to the waitlist → `waitlisted`

**Drop.** Only an enrolled learner can drop. Unknown, never-enrolled, already
dropped (`notEnrolled`) and waitlisted (`cannotDropWaitlisted`) requests are
rejected. A successful drop immediately runs promotion.

**Waitlist promotion policy: skip and remove.** Eligibility is re-checked at
promotion time. Starting from the front of the waitlist:

- an eligible learner is enrolled and promotion stops;
- an ineligible learner is **removed from the waitlist** and reported in the
  drop result; the next learner is tried;
- if nobody is eligible, the seat stays open and the waitlist is empty.

A removed learner must become eligible and request enrollment again, joining at
the back. Learners *behind* the promoted one are not examined.

**Eligibility changes.** Eligibility is checked at two points only: enrollment
and promotion. Revoking the prerequisite does not cancel an existing
enrollment and does not immediately remove a waitlisted learner; if that
learner regains the prerequisite before reaching the front, they keep their
position.

**Other assumptions.** A learner who drops may enroll again (at the back of the
waitlist if the course is full). IDs are case-sensitive and are rejected, never
trimmed or normalised. Capacity is fixed for the life of the process.

## Invariants

1. Enrolled count ≤ capacity.
2. No duplicate enrollment or waitlist entries.
3. No learner is both enrolled and waitlisted.
4. Only registered learners are enrolled or waitlisted.
5. A non-empty waitlist implies the course is full.

These are enforced by control flow, not by assertions: additions to the
enrolled set are guarded by `!isFull`; `enroll` rejects learners already in
either set; the waitlist only grows when the course is full; and the only
operation that frees a seat (`drop`) runs promotion until the course is full
or the waitlist is empty. Skip-and-remove is what makes invariant 5 hold: if
ineligible learners stayed queued beside an empty seat, the next new request
would take that seat ahead of people still waiting.

`assert` checks after each mutation are a secondary tripwire for tests. The
tests verify the invariants through the public API after every test, and still
pass with the assertions disabled (evidence in AI_USAGE.md).

## Concurrency

Every service operation is synchronous and contains no `await`. Dart runs one
isolate's code on a single thread, so an operation cannot be interleaved with
another and no locking is needed. The CLI processes one line at a time.

This is a property of the single-isolate design, not a thread-safety
guarantee. The service must not be shared across isolates or processes, and
making its operations asynchronous (for example to add a database) would
require a transaction or locking strategy. There is no concurrency test
because there is no concurrent access to test; the assessment asks for one
only when a starter uses concurrent requests.

## Persistence

None. State lives in memory and is lost when the process exits, as permitted
by the assessment's fallback.

## Security review

| Area | Finding |
|---|---|
| Input validation | Identifiers must match `^[A-Za-z0-9_-]{1,32}$`; command names and argument counts are checked; capacity must match `^[0-9]{1,6}$` and be ≥ 1 |
| Output | Rejected commands, IDs and option values are never echoed in messages. The piped-input echo masks control characters, so input cannot emit terminal escape sequences |
| Malformed bytes | stdin is decoded as UTF-8 with malformed sequences replaced, then rejected by validation |
| Resource use | Lines over 1024 characters are rejected before parsing (see LIMITATIONS.md for what this does not cover) |
| Attack surface | No shell execution, file writes, network access, authentication data or dynamic code loading |
| Dependencies | No runtime dependencies; `test` and `lints` are development-only |
| State exposure | Internal collections are private; snapshots are unmodifiable copies |
| Secrets | None in code, tests, documents or prompts; `.gitignore` excludes PDFs, env and key files, and AI/IDE configuration |

## Tradeoffs

- **Skip-and-remove vs. retain.** Removal keeps the queue honest and invariant
  5 simple, at the cost that a learner who loses eligibility also loses their
  place.
- **Result objects vs. exceptions.** Rejections are normal outcomes here, so
  they are values with status codes; only invalid configuration throws.
- **Hand-written argument parsing.** Two options did not justify adding a
  runtime dependency.
- **Snapshot copies.** Copying on each read is O(n), which is irrelevant at
  this scale and removes any aliasing risk.
