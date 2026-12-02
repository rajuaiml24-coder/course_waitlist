# Course Waitlist

A command-line prototype for one course offering: enrollment, dropping and FIFO
waitlist promotion with a prerequisite check. Pure Dart, in-memory state, no
runtime dependencies.

Related documents: [DESIGN.md](DESIGN.md) · [LIMITATIONS.md](LIMITATIONS.md) ·
[AI_USAGE.md](AI_USAGE.md)

## Setup

Requires the Dart SDK 3.9.2 or later (a Flutter SDK install includes it).

```
dart pub get
```

## Run

```
dart run bin/course_waitlist.dart [--capacity <n>] [--prerequisite <id>]
```

| Option | Default | Meaning |
|---|---|---|
| `--capacity <n>` | `3` | Number of seats, 1–999999 |
| `--prerequisite <id>` | `IT-BASICS` | Course a learner must have completed |
| `-h`, `--help` | | Show usage |

Type commands at the `>` prompt:

```
register <learner-id> [completed-course-id ...]
complete <learner-id> <course-id>
revoke <learner-id> <course-id>
enroll <learner-id>
drop <learner-id>
status
help
exit
```

IDs are case-sensitive, 1–32 characters: letters, digits, `_` or `-`.
Responses start with `OK [status]`, `REJECTED [status]` (the service refused
the request) or `ERROR` (the command itself was malformed).

### Scripted demonstration

Pipe the sample script in (works in Git Bash and PowerShell):

```
cat example/demo_commands.txt | dart run bin/course_waitlist.dart --capacity 2
```

In `cmd`, use `dart run bin\course_waitlist.dart --capacity 2 < example\demo_commands.txt`.
A `< file` redirect does not work under Git Bash; see LIMITATIONS.md. The full
output of this demonstration is recorded in AI_USAGE.md.

## Test

```
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

Run from the project root. Latest result: 122 tests passing, no analyzer
issues (evidence in AI_USAGE.md).

## Acceptance criteria traceability

Test groups are in `test/enrollment_service_test.dart` unless a file is named.

| # | Criterion | Implementation | Verification |
|---|---|---|---|
| 1 | Enroll when capacity remains and the prerequisite is met | `EnrollmentService.enroll` | Groups "enrollment with available capacity (AC1)", "course completion" |
| 2 | When full, join the waitlist once; no duplicate records | `enroll` (duplicate checks, `LinkedHashSet` waitlist) | Groups "enrollment at full capacity (AC2)", "duplicate enrollment requests (AC2)" |
| 3 | Drop opens a seat and promotes the earliest eligible learner | `drop`, `_promoteFromWaitlist` | Group "drop and FIFO promotion (AC3)" |
| 4 | Ineligible learner never enrolled or promoted; policy applied consistently | `enroll` prerequisite check; skip-and-remove in `_promoteFromWaitlist` | Groups "prerequisite failure (AC4)", "eligibility changes and promotion policy (AC3, AC4)" |
| 5 | Invalid requests and duplicate drops give clear results without corrupting state | Validate-then-mutate in every operation; typed `OperationStatus`; `CommandProcessor` argument checks | Groups "invalid and repeated drops (AC5)", "invalid enrollment requests (AC5)", the mixed-sequence invariant test; "malformed input" in `test/command_processor_test.dart`; `test/cli_options_test.dart`; `test/cli_process_test.dart` |
| 6 | Tests cover capacity, full capacity, duplicates, FIFO, prerequisite failure, invalid/repeated drops | — | The groups above. The concurrency clause applies only "if the starter uses concurrent requests"; no starter was supplied (see DESIGN.md) |
| 7 | AI used, with prompts, responses, accept/edit/reject decisions and verification | — | [AI_USAGE.md](AI_USAGE.md) |

## Scorecard

The assessment refers to `Course-Registration-Rubric-Score.md`. That file was
not supplied, so no scorecard or self-rating is included. The traceability
table above stands in for it.
