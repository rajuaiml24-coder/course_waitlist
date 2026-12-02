# Limitations and Follow-up Risks

## Functional scope

- **A waitlisted learner cannot leave the waitlist.** `drop` is rejected for
  them (`cannotDropWaitlisted`). They leave only by being promoted, or by being
  removed at promotion time if ineligible. A real system needs waitlist
  cancellation.
- **Losing eligibility costs the queue position** if the learner reaches the
  front while ineligible. They are reported in the drop result but not
  otherwise notified.
- **Ineligible learners further back stay queued** until they reach the front;
  the waitlist can therefore contain learners who would not currently be
  promoted.
- **Capacity is fixed at startup.** There is no resize, which would need rules
  for promoting into new seats or handling over-enrollment.
- **Learners cannot be unregistered**, and there is one offering and one
  prerequisite course by design.

## Persistence and concurrency

- **State is in memory only** and is lost on exit.
- **Single isolate, synchronous operations, no locking.** Correctness relies on
  operations not being interleaved. The service is not safe to share across
  isolates or processes, and adding asynchronous storage would require
  transactions or locking plus concurrency tests. No thread-safety claim is
  made.

## Command-line behaviour

- **Git Bash file redirect reads nothing.** Under Git Bash on Windows,
  `dart run ... < file` sees end of input immediately and exits cleanly after
  the banner. Pipe instead (`cat file | dart run ...`), or use `cmd`.
- **Closing the output pipe early prints a stack trace**, for example when
  piping into `head`. Dart raises an unhandled `FileSystemException` once the
  reader exits. No state is at risk.
- **The 1024-character line limit is applied after the line is read.** A very
  long line without a newline is still buffered in memory first.
- **Tokens are split on whitespace only**; there is no quoting, which is
  sufficient because identifiers cannot contain spaces.
- **Whitespace around a command is ignored**, including a leading byte-order
  mark that PowerShell may add to piped input.

## Verification gaps

- **Invariant assertions are off in compiled or non-debug runs.** The
  invariants themselves are enforced by control flow (DESIGN.md), so this only
  removes a secondary check.
- **The process-level tests assume `dart test` is run from the project root.**
- **Interactive terminal use** (the `>` prompt, Ctrl+Z / Ctrl+D) was not
  exercised by automated tests; piped input and end of input were.
- **Tested on Windows 11 with Dart 3.9.2 only.**
- **No scorecard**: the referenced rubric file was not supplied (README.md).
