# AI Usage Record

AI assistant: Claude (Anthropic), used through Claude Code inside the project
directory. The candidate directed the work stage by stage, approved each stage
before the next began, and reviewed every report.

How to read this record:

- **Section 1** is a *summary* of an earlier design discussion whose transcript
  is no longer available. It is not a verbatim record and no prompts from it
  are reproduced.
- **Section 2 onward** records the actual prompts from the current session,
  what the AI did, what was accepted, modified or rejected, and the real
  command output used as verification.
- Prompts are reproduced as written, with list formatting flattened. There are
  two redactions, both in Prompt 1: the local file path of the assessment PDF,
  and the name of an unrelated project, shown as
  `[unrelated project name redacted]` (three occurrences). No other wording
  was changed.

---

## 1. Earlier design discussion (summary only)

A previous AI session analysed the assessment and recommended an approach. The
candidate reviewed those recommendations and carried the agreed decisions into
this session as written instructions (they appear in full inside Prompt 1
below). In summary, the decisions that came out of that discussion were:

- Pure Dart CLI with an in-memory store, since no starter project was supplied.
- Separate enrollment service, command processor and CLI entry point.
- `Map` for learner records; `LinkedHashSet` for enrolled learners and the
  FIFO waitlist; private state with unmodifiable snapshots; immutable learner
  model; typed operation results.
- Waitlist policy: re-check eligibility at promotion; skip **and remove**
  ineligible learners and report their IDs.
- Drops by waitlisted learners are rejected (waitlist cancellation out of
  scope); re-enrollment after a drop is allowed; eligibility changes do not
  cancel an existing enrollment; invalid requests never modify state.
- Synchronous, single-isolate operation; no claim that `Future.wait` proves
  thread safety.

The original prompts, AI responses and any rejected alternatives from that
discussion cannot be reproduced and are therefore not claimed here.

---

## 2. Current session

### Prompt 1 — inspection, validation of decisions, plan (no file changes)

> [path to assessment PDF redacted]
>
> Act as my senior software engineering assistant for this AI-assisted
> engineering assessment.
>
> Read the attached assessment document completely and inspect the current
> project.
>
> Current environment: Project name: course_waitlist. Project location:
> C:\course_waitlist. IDE: Android Studio. Programming language: Dart.
> Existing project: Newly created Flutter template. Target: Pure Dart CLI
> application. Storage: In-memory. Version control: Independent Git repository.
>
> The project was previously located inside an unrelated [unrelated project name redacted] repository. I
> have now moved it to an independent location. Do not access or modify the
> [unrelated project name redacted] application or its repository.
>
> A previous AI session analyzed the assessment, and I reviewed its
> recommendations. The conversation is no longer available in this project, so
> I am providing the agreed engineering decisions below.
>
> Approved architecture: Convert the empty Flutter template into a pure Dart
> CLI project, assuming no assessment starter project is supplied. Separate the
> enrollment service, command processor and CLI entry point. Use Map for
> learner records. Use LinkedHashSet for enrolled learners and FIFO waitlist
> management. Maintain private internal state and expose unmodifiable
> snapshots. Use immutable learner models and typed operation results. Avoid
> unnecessary dependencies and architectural complexity.
>
> Approved business rules: Support only one course offering with configurable
> positive capacity. Validate learner IDs and prerequisite eligibility. Enroll
> eligible learners when seats are available. Add eligible learners to the
> waitlist when capacity is full. Prevent duplicate enrollment and waitlist
> entries. Automatically promote the earliest eligible learner when an enrolled
> learner drops. Revalidate eligibility during promotion. Skip and remove
> ineligible learners during promotion and report their IDs. Reject drop
> requests from waitlisted learners because waitlist cancellation is outside
> the required scope. Allow re-enrollment after a successful drop. Eligibility
> changes must not automatically cancel an existing enrollment. Invalid
> requests must not modify application state.
>
> Engineering and security requirements: Validate all inputs. Ensure enrollment
> never exceeds capacity. Ensure learners cannot be enrolled and waitlisted
> simultaneously. Do not expose mutable internal state. Keep operations
> synchronous within a single Dart isolate. Do not claim that Future.wait
> proves thread safety. Document persistence and concurrency limitations. Do
> not introduce a frontend, authentication, external database, cloud
> infrastructure or deployment.
>
> Testing requirements: Cover every assessment acceptance criterion, including
> successful enrollment, full capacity, duplicate requests, FIFO promotion,
> prerequisite failure, eligibility changes, invalid requests, repeated drops,
> re-enrollment, state consistency and malformed CLI commands.
>
> Required deliverables: Runnable Dart source code. Focused automated tests.
> README.md. DESIGN.md. AI_USAGE.md. LIMITATIONS.md. Assessment scorecard, if
> supplied.
>
> Maintain an accurate AI usage record containing actual prompts, AI response
> summaries, accepted, modified and rejected recommendations, and genuine
> verification evidence.
>
> Do not fabricate historical prompts or verification results. Identify the
> decisions above as a summary of the previous design discussion.
>
> Git safety: Verify the current project directory, Git root and remote
> configuration. Ensure the repository is independent of [unrelated project name redacted]. Configure an
> appropriate .gitignore. Do not commit credentials, assessment PDFs or
> sensitive information. Do not commit or push changes without my approval.
>
> Implementation stages: 1. Project inspection and pure Dart conversion.
> 2. Domain models and enrollment service. 3. CLI command processor.
> 4. Automated testing. 5. Security review, static analysis and documentation.
> 6. Final Git review.
>
> For now, inspect the project and assessment document, validate these
> decisions against the requirements, identify any remaining issues and present
> the final implementation plan.
>
> Do not modify any files until I approve.

**AI response (summary).** Read the assessment PDF and inspected the project
read-only. Reported: Git root is `C:\course_waitlist` with no parent
repository, no commits, `origin` pointing at the candidate's own
`course_waitlist` repository; the project was an untouched Flutter web
template; Dart 3.9.2 installed; no starter project and no scorecard file
present. Confirmed the approved decisions cover all seven acceptance criteria,
and raised seven open issues with a recommendation for each, followed by a
six-stage plan.

| # | AI recommendation | Candidate decision |
|---|---|---|
| 1 | Prerequisite rule: the offering has a fixed *set* of required course IDs; eligible if the learner completed all of them | **Modified** — simplified to *one* prerequisite course ID, configurable at startup, default `IT-BASICS` |
| 2 | Add minimal `register`, `complete`, `revoke` operations so learners exist and eligibility can change | **Accepted**, with the instruction to keep them minimal |
| 3 | Enroll check order: ID format → learner exists → already enrolled/waitlisted → eligibility → capacity | **Accepted** |
| 4 | Learner IDs: `[A-Za-z0-9_-]`, 1–32 chars, case-sensitive, rejected rather than sanitised | **Accepted** |
| 5 | Do not invent a rubric for the missing scorecard; note its absence | **Modified** — no rubric or scores; add a traceability table mapping each acceptance criterion to implementation and tests |
| 6 | Record the earlier discussion as a labelled summary; verbatim prompts only from this session | **Accepted** |
| 7 | Deleting the uncommitted Flutter template files is unrecoverable; treat plan approval as approval to delete | **Accepted**, conditional on first confirming they held no custom code |
| – | No concurrency test, because the assessment only requires one "if the starter uses concurrent requests" | **Accepted** |

Files informed: none changed in this step. Decisions informed: everything in
Stages 1–2 below.

### Prompt 2 — approval with decisions; Stage 1 only

> I have reviewed your updated implementation plan and approve it with the
> following decisions.
>
> 1. Prerequisite rule: Simplify the design to one fixed prerequisite course
> ID, configurable at application startup, with IT-BASICS as the default. We do
> not need multiple prerequisite courses or a course dependency graph.
> 2. Learner management: Approve register, complete and revoke commands to
> support learner registration and eligibility changes. Keep these operations
> minimal and limited to supporting the assessed workflow.
> 3. Validation order: Approve ID validation, learner existence, duplicate
> enrollment or waitlist checks, prerequisite eligibility and capacity
> validation, in that order.
> 4. Learner IDs: Approve case-sensitive IDs containing letters, numbers,
> underscores and hyphens, with a length of 1–32 characters. Reject invalid IDs
> rather than silently modifying them.
> 5. Concurrency: Approve synchronous single-isolate execution without
> unnecessary locking or misleading concurrency tests. Document the limitations
> clearly.
> 6. Scorecard: The referenced scorecard is currently unavailable. Do not
> invent a rubric or scoring results. Instead, maintain a traceability table
> mapping each assessment acceptance criterion to its implementation and
> automated tests.
> 7. AI usage: Record the earlier design discussion as a summary and maintain
> actual prompts, decisions and verification evidence from this session onward.
> 8. Project conversion: Approve removing unused Flutter template files after
> confirming that they contain no custom implementation. Restrict all changes
> to C:\course_waitlist.
> 9. Git and security: The repository is now independent. Update .gitignore to
> exclude assessment PDFs, credentials, environment files, AI tool
> configuration, IDE files and generated artifacts. Do not commit or push
> anything without my approval.
> 10. Quality: Prioritize correctness, maintainability, minimal dependencies,
> input validation and independent testability over additional features.
>
> Proceed with Stage 1 only: pure Dart project conversion and dependency setup.
>
> After completion, provide: Files created, modified and deleted. Dependency
> setup results. Actual verification command output. Any errors or risks
> identified. Updated project structure.
>
> Wait for my approval before proceeding to Stage 2.

**AI response (summary).** Confirmed the template files were stock Flutter
boilerplate (counter demo, its smoke test, default web shell), then:

- Deleted `web/`, `lib/main.dart`, `test/widget_test.dart`, `.metadata`, the
  Flutter `pubspec.lock` and the stale `.dart_tool/` cache.
- Rewrote `pubspec.yaml` (no runtime dependencies), `analysis_options.yaml`
  (`package:lints/recommended.yaml` plus strict casts/inference/raw types) and
  `.gitignore` (PDFs, env and credential files, `.claude/`, IDE files,
  generated artifacts).
- Ran `dart pub add --dev test lints`, which resolved `test 1.31.0` and
  `lints 6.1.0`.

**Verification (actual output, 2026-12-02).**

```
$ dart pub get
Got dependencies!
9 packages have newer versions incompatible with dependency constraints.

$ dart analyze
Analyzing course_waitlist...
No issues found!

$ grep -i -c flutter pubspec.yaml pubspec.lock analysis_options.yaml
pubspec.yaml:0
pubspec.lock:0
analysis_options.yaml:0

$ git check-ignore -v     (probe.pdf and .env were temporary probe files)
.gitignore:35:*.pdf      probe.pdf
.gitignore:24:.env       .env
.gitignore:21:.claude/   .claude/settings.local.json
.gitignore:14:.idea/     .idea
.gitignore:15:*.iml      course_waitlist.iml
.gitignore:2:.dart_tool/ .dart_tool
```

**Candidate review.** The candidate reviewed each proposed file write in the
IDE before it was applied. For `analysis_options.yaml` the applied file
differed from the proposal only by one line ending (a CRLF on a blank line);
the AI re-read the file, re-ran `dart analyze` (no issues) and left it as
saved. The "newer versions available" notice was accepted as-is by the
candidate, with the instruction not to upgrade the SDK or add dependencies.

### Prompt 3 — Stage 2: domain models and enrollment service

> I have reviewed your Stage 1 report and approve proceeding to Stage 2.
>
> The dependency version warnings are acceptable. Do not upgrade the SDK or
> introduce additional dependencies unnecessarily.
>
> Proceed with implementing the domain models and enrollment service according
> to our approved design.
>
> Implementation requirements:
> 1. Create an immutable Learner model with a unique learner ID and
> prerequisite completion information.
> 2. Implement typed operation results with meaningful status codes and
> messages.
> 3. Implement the enrollment service using private in-memory data structures:
> Map for registered learners. LinkedHashSet for enrolled learners.
> LinkedHashSet for the FIFO waitlist.
> 4. Implement learner registration, prerequisite completion and revocation,
> enrollment, dropping and automatic waitlist promotion.
> 5. Use one configurable prerequisite course ID, with IT-BASICS as the
> default.
> 6. Validate all inputs before modifying application state.
> 7. Enforce the following invariants: Enrolled learner count never exceeds
> capacity. No duplicate enrollment or waitlist records. No learner exists in
> both enrolled and waitlisted collections. Only registered learners appear in
> either collection. A non-empty waitlist implies the course is full.
> 8. During promotion, revalidate eligibility, remove ineligible learners and
> promote the earliest eligible learner.
> 9. Return unmodifiable snapshots of internal collections.
> 10. Keep the service independent of terminal input/output so that its
> business logic can be tested directly.
>
> Additional quality requirements: Use clear, descriptive method and variable
> names. Avoid unnecessary abstractions and dependencies. Use comments to
> explain important engineering decisions, not obvious code. Create focused
> unit tests alongside the core implementation to verify the business logic
> immediately. We can expand the coverage in Stage 4. Run dart format, dart
> analyze and dart test. Maintain the AI usage record with actual decisions and
> verification results.
>
> After completing Stage 2, provide: Files created or modified. Explanation of
> each class and public method. Enrollment and promotion logic. Actual static
> analysis and test results. Any defects, assumptions or limitations
> identified. Acceptance criteria covered so far.
>
> Do not proceed to the CLI implementation, commit or push until I approve.

**AI response (summary).** Created:

| File | Content |
|---|---|
| `lib/src/validation.dart` | The single identifier rule (`^[A-Za-z0-9_-]{1,32}$`) shared by learner and course IDs |
| `lib/src/learner.dart` | Immutable `Learner` (ID + unmodifiable set of completed course IDs) |
| `lib/src/operation_result.dart` | `OperationStatus` enum; `OperationResult`, `EnrollmentResult`, `DropResult` |
| `lib/src/enrollment_service.dart` | `EnrollmentService`: registration, completion/revocation, enroll, drop, promotion, snapshots, invariant assertions |
| `lib/course_waitlist.dart` | Library export file |
| `test/enrollment_service_test.dart` | 59 unit tests against the service's public API |
| `AI_USAGE.md` | This record |

Design choices the AI made within the approved design (pending candidate
review):

- A learner stores a set of completed course IDs rather than a single boolean,
  so the configurable prerequisite ID is actually checked against data and
  `complete <id> <course>` has a real meaning. Eligibility is still one rule:
  "has completed the one prerequisite course".
- Snapshots are unmodifiable *copies*, not live views, so a snapshot neither
  allows mutation nor changes underneath the caller later.
- Invalid IDs are not echoed back in result messages (untrusted input of
  arbitrary length and content).
- Invariants are additionally checked with `assert` after every mutation;
  asserts are active under `dart test`.
- Invalid configuration (capacity < 1, malformed prerequisite ID) throws
  `ArgumentError` rather than returning a result.
- Revoking the prerequisite from a *waitlisted* learner leaves them queued
  until promotion time, when they are removed if still ineligible; regaining
  eligibility before then keeps their position.

**Verification (actual output, 2026-12-02).**

```
$ dart format .
Formatted test\enrollment_service_test.dart
Formatted 6 files (1 changed) in 0.55 seconds.

$ dart analyze
Analyzing course_waitlist...
No issues found!

$ dart test
00:00 +59: All tests passed!
```

All 59 tests passed on the first run. Because a first-run pass does not show
that the tests can detect faults, three faults were temporarily injected into
`enrollment_service.dart`, the suite was run against each, and the file was
restored (byte-identical, confirmed with `cmp`):

| Injected fault | Result |
|---|---|
| Promotion ignores eligibility (`if (_isEligible(...))` → `if (true)`) | `+55 -4: Some tests failed.` |
| Enroll ignores capacity (`if (!isFull)` → `if (true)`) | `+34 -25: Some tests failed.` |
| Ineligible learner is kept on the waitlist instead of removed | `+55 -4: Some tests failed.` |
| Restored original | `+59: All tests passed!` |

No defects were found in the service during this stage. Nothing was committed
or pushed.

**Candidate decision on Stage 2 output: accepted** (see the opening of
Prompt 4). The six AI design choices listed above were each explicitly
accepted. The candidate raised one challenge before proceeding: confirm that
the invariants are enforced by service logic and not by `assert`, since
assertions can be disabled. That check is recorded under Prompt 4.

### Prompt 4 — Stage 2 approval, assertion challenge, Stage 3 (CLI)

> I have reviewed the Stage 2 implementation report and approve the domain
> model, service architecture and documented business rules.
>
> I accept the following engineering decisions: Completed courses stored as an
> immutable set. Waitlisted learners retain their position if eligibility is
> restored before promotion. Ineligible learners are removed during promotion.
> Removed learners must submit a new enrollment request and join at the back of
> the waitlist. Invalid identifiers are not echoed in output messages.
> Consistent validation rules for learner and course IDs.
>
> The fault-injection testing is useful evidence. Preserve the actual results
> in AI_USAGE.md.
>
> Before proceeding, confirm that all business invariants are enforced by the
> actual service logic and do not depend on Dart assertions, because assertions
> may be disabled in production execution.
>
> Proceed with Stage 3 only: CLI command processor and application entry point.
>
> CLI requirements:
> 1. Implement the following commands: register <learner-id>
> [completed-course-ids]; complete <learner-id> <course-id>; revoke
> <learner-id> <course-id>; enroll <learner-id>; drop <learner-id>; status;
> help; exit.
> 2. Support startup arguments for capacity and prerequisite course ID, with
> sensible documented defaults.
> 3. Display clear, readable operation results, including enrollment status,
> waitlist position, promoted learner and removed ineligible learners.
> 4. The status command must display course capacity, prerequisite, available
> seats, enrolled learners and FIFO waitlist order.
> 5. Keep the command processor independent of stdin and stdout so it can be
> unit tested.
> 6. Validate command names, argument counts, identifiers and startup
> arguments.
> 7. Handle empty input, malformed commands and end-of-input gracefully without
> crashing or corrupting application state.
> 8. Do not introduce shell command execution, external databases,
> authentication, frontend or additional runtime dependencies.
> 9. Add focused automated tests for the CLI command processor.
> 10. Run dart format, dart analyze and dart test.
> 11. Execute a complete CLI demonstration covering successful enrollment, full
> capacity, duplicate requests, prerequisite rejection, eligibility changes and
> FIFO promotion.
>
> Update AI_USAGE.md with actual prompts, decisions and verification results.
>
> After completion, provide the files changed, command syntax, sample execution
> output, actual test results and any remaining risks.
>
> Do not proceed to Stage 4, commit or push without my approval.

#### 4a. Do the invariants depend on assertions? (candidate's challenge)

**AI answer: no.** Each invariant is enforced by control flow that runs in
every build mode; `_assertInvariants()` is only a secondary tripwire.

| Invariant | Enforced by |
|---|---|
| Enrolled ≤ capacity | The only two places that add to the enrolled set are guarded by `!isFull`: the `if (!isFull)` branch in `enroll`, and the `while (!isFull && ...)` loop in promotion |
| No duplicates | Both collections are sets, and `enroll` returns early if the learner is in either |
| Never both enrolled and waitlisted | `enroll` rejects a learner already in either set; promotion removes the learner from the waitlist before adding them to enrolled |
| Only registered learners | `enroll` and `drop` reject unknown IDs first; there is no operation that unregisters a learner |
| Non-empty waitlist ⇒ full | The waitlist is only appended to when `isFull`; the only operation that frees a seat (`drop`) immediately runs promotion until the course is full or the waitlist is empty |

**Verification (actual output).** The body of `_assertInvariants()` was
temporarily replaced with an immediate `return`, the suite was run, a fault was
then added on top, and the file was restored (byte-identical via `cmp`). The
tests check invariants through the public API (`expectInvariantsHold`, run
after every test and after each of 200 steps in the mixed-sequence test), so
they do not rely on assertions either.

| Configuration | Result |
|---|---|
| Assertions disabled, correct logic | `+59: All tests passed!` |
| Assertions disabled + enroll ignores capacity | `+35 -24: Some tests failed.` |
| Restored original | `+59: All tests passed!` |

#### 4b. Stage 3 implementation

**AI response (summary).** Created:

| File | Content |
|---|---|
| `lib/src/command_processor.dart` | `CommandProcessor.process(line)` → `CommandResponse(output, exitRequested)`; no I/O |
| `lib/src/cli_options.dart` | `CliOptions.parse(args)`: `--capacity` (default 3, 1–999999), `--prerequisite` (default `IT-BASICS`), `--help` |
| `bin/course_waitlist.dart` | Entry point; the only code that touches stdin/stdout |
| `example/demo_commands.txt` | Command script used for the demonstration |
| `test/command_processor_test.dart` | 32 tests |
| `test/cli_options_test.dart` | 27 tests |

Modified: `lib/course_waitlist.dart` (two more exports).

Design choices the AI made (pending candidate review):

- Command names are case-sensitive and lower-case, like identifiers.
- Unknown commands, invalid IDs and invalid option values are never echoed
  back in messages.
- Input lines longer than 1024 characters are rejected.
- Output format: `OK [status] message`, `REJECTED [status] message` for
  service rejections, `ERROR message` for command-level problems.
- Startup arguments are parsed by hand (two options) instead of adding the
  `args` package as a runtime dependency.
- Capacity must match `^[0-9]{1,6}$`, which rejects signs, hex, decimals and
  whitespace that `int.parse` would accept.
- Invalid startup arguments print an error plus usage to stderr and exit with
  code 64.
- With piped input the program echoes each command (control characters
  masked) so output reads as a transcript; with a terminal it shows a prompt.
- stdin is decoded as UTF-8 with malformed bytes tolerated, so bad bytes are
  rejected as an invalid command or ID instead of throwing.

**Defects found by running the demonstration (not by the unit tests).**

1. *Crash on unreadable stdin — fixed.* Running with the null device as input
   (`< /dev/null`) crashed:

   ```
   Unhandled exception:
   StdinException: Error getting terminal line mode, OS Error: The handle is invalid.
   #1      Stdin.readLineSync (dart:io/stdio.dart:75:10)
   #2      main (file:///C:/course_waitlist/bin/course_waitlist.dart:49:24)
   exit=255
   ```

   Fix: `_readLine()` in `bin/course_waitlist.dart` catches `StdinException`
   and treats it as end of input. After the fix the same command prints the
   banner and exits with code 0.

2. *Git Bash file redirect reads nothing — environment behaviour, documented
   rather than fixed.* `dart run ... < example/demo_commands.txt` under Git
   Bash printed only the banner and exited 0. A separate probe script showed
   Dart reporting end of input immediately for a Git Bash file redirect, even
   with raw `readByteSync`, while the same redirect under `cmd` and pipes under
   Git Bash and PowerShell all work. The application handles it as a normal
   end of input. Follow-up: README must show the piped form.

3. *Stack trace when the output pipe is closed early — not fixed.* Piping the
   program's output into `head -8` produced an unhandled
   `FileSystemException: writeFrom failed ... The pipe is being closed` after
   `head` exited. In-memory state is discarded at exit anyway, so nothing is
   corrupted. Recorded as a limitation for LIMITATIONS.md.

**Verification (actual output, 2026-12-02), after the fix.**

```
$ dart format --output=none --set-exit-if-changed .
Formatted 11 files (0 changed) in 0.63 seconds.

$ dart analyze
No issues found!

$ dart test
00:00 +118: All tests passed!

test/cli_options_test.dart:        +27: All tests passed!
test/command_processor_test.dart:  +32: All tests passed!
test/enrollment_service_test.dart: +59: All tests passed!
```

CLI demonstration (capacity 2; full transcript):

```
$ cat example/demo_commands.txt | dart run bin/course_waitlist.dart --capacity 2
Course waitlist: capacity 2, prerequisite IT-BASICS. Type "help" for commands.
> status
Course status
  Capacity:        2
  Prerequisite:    IT-BASICS
  Available seats: 2
  Enrolled (0):    (none)
  Waitlist (0):    (none)
> register alice IT-BASICS
OK [registered] Learner alice registered.
> register bob IT-BASICS
OK [registered] Learner bob registered.
> register carol IT-BASICS
OK [registered] Learner carol registered.
> register dave IT-BASICS
OK [registered] Learner dave registered.
> register erin
OK [registered] Learner erin registered.
> enroll alice
OK [enrolled] Learner alice enrolled.
> enroll bob
OK [enrolled] Learner bob enrolled.
> enroll carol
OK [waitlisted] Course is full. Learner carol added to the waitlist at position 1.
> enroll dave
OK [waitlisted] Course is full. Learner dave added to the waitlist at position 2.
> enroll alice
REJECTED [alreadyEnrolled] Learner alice is already enrolled.
> enroll carol
REJECTED [alreadyWaitlisted] Learner carol is already on the waitlist at position 1.
> enroll erin
REJECTED [prerequisiteNotMet] Learner erin has not completed the prerequisite IT-BASICS.
> complete erin IT-BASICS
OK [completionRecorded] Recorded completion of IT-BASICS for learner erin.
> enroll erin
OK [waitlisted] Course is full. Learner erin added to the waitlist at position 3.
> revoke carol IT-BASICS
OK [completionRevoked] Revoked completion of IT-BASICS for learner carol.
> status
Course status
  Capacity:        2
  Prerequisite:    IT-BASICS
  Available seats: 0
  Enrolled (2):    alice, bob
  Waitlist (3):    1. carol, 2. dave, 3. erin
> drop alice
OK [dropped] Learner alice dropped. Removed from the waitlist (prerequisite no longer met): carol. Learner dave promoted from the waitlist.
> status
Course status
  Capacity:        2
  Prerequisite:    IT-BASICS
  Available seats: 0
  Enrolled (2):    bob, dave
  Waitlist (1):    1. erin
> drop alice
REJECTED [notEnrolled] Learner alice is not enrolled.
> drop erin
REJECTED [cannotDropWaitlisted] Learner erin is on the waitlist, not enrolled. Leaving the waitlist is not supported.
> enroll alice
OK [waitlisted] Course is full. Learner alice added to the waitlist at position 2.
> cancel alice
ERROR Unknown command. Type "help" to list commands.
> enroll
ERROR Usage: enroll <learner-id>
> enroll bad!id
REJECTED [invalidLearnerId] Invalid learner ID: must be 1-32 characters using only letters, digits, "_" or "-".
> enroll ghost
REJECTED [learnerNotFound] Learner ghost is not registered.
> status
Course status
  Capacity:        2
  Prerequisite:    IT-BASICS
  Available seats: 0
  Enrolled (2):    bob, dave
  Waitlist (2):    1. erin, 2. alice
exit=0
```

Other entry-point checks run by hand:

| Check | Observed |
|---|---|
| Input ends without `exit` (demo above) | Clean exit, code 0 |
| Null device as stdin (after fix) | Banner, then exit code 0 |
| `exit` followed by further lines | Prints `Goodbye.`, later lines not processed, code 0 |
| `--capacity 0` | `Error: --capacity must be a whole number from 1 to 999999.` plus usage, code 64 |
| `--bogus` | `Error: Unknown option.`, code 64 |
| `--prerequisite=MATH-1 --capacity=1` then `status` | Status shows capacity 1, prerequisite MATH-1 |
| Line containing an ESC control character | Echoed with `?` in place of ESC; rejected as `invalidLearnerId` |
| Line of invalid UTF-8 bytes (`0xFF 0xFE`) | `ERROR Unknown command`, no crash |
| Same script via `cmd` redirect and PowerShell pipe | Both process commands normally |

The entry point itself (`bin/course_waitlist.dart`) has no automated test yet;
the checks above were manual. Nothing was committed or pushed.

**Candidate decision on Stage 3 output: accepted** ("Stage 3 approved").
On the AI's two open items the candidate decided:

| AI suggestion | Candidate decision |
|---|---|
| Add a small end-to-end test that starts the program as a process | **Accepted**, scoped to "minimal": CLI execution, end of input, invalid startup arguments |
| Output-pipe stack trace and Git Bash redirect: document, or handle in code if preferred | **Document only** — "accept the remaining shell and output-pipe limitations; document them instead of expanding scope" |

### Prompt 5 — combined Stages 4 and 5: integration test, documentation, review

> Stage 3 approved. Combine Stages 4 and 5 into one final activity.
>
> - Add a minimal process-level integration test covering CLI execution, EOF
> and invalid startup arguments.
> - Accept the remaining shell and output-pipe limitations; document them
> instead of expanding scope.
> - Complete README.md, DESIGN.md, AI_USAGE.md and LIMITATIONS.md.
> - Map all seven assessment acceptance criteria to implementation and
> verification evidence.
> - Document the missing scorecard without inventing one.
> - Perform a focused security review and run format, analyze and tests.
> - Verify Git exclusions and submission files.
>
> Minimize token utilization. Reuse existing context. Avoid unnecessary
> scanning, refactoring, repeated fault injection, additional features and
> verbose documentation.
>
> Report only files changed, final test results, acceptance criteria status and
> outstanding blockers.
>
> Do not commit or push. Wait for my final approval.

**AI response (summary).**

| File | Change |
|---|---|
| `test/cli_process_test.dart` | New: 4 tests that start `bin/course_waitlist.dart` as a child process (piped commands ending at end of input, empty input, `exit` stops processing, three invalid startup arguments → exit code 64) |
| `README.md` | Rewritten: setup, run, test commands, acceptance-criteria traceability table, scorecard note |
| `DESIGN.md` | New: boundary, data and API design, rules, invariants, concurrency, persistence, security review, tradeoffs |
| `LIMITATIONS.md` | New |
| `AI_USAGE.md` | This section |

No source file under `lib/` or `bin/` was changed in this step, and no fault
injection was repeated.

**Security review (focused).** Findings are tabulated in DESIGN.md. Checks
actually run: a search of `lib/` and `bin/` for process execution, FFI,
network and file APIs found none; a search of the project for credentials,
personal names, e-mail addresses and user-profile paths found none. No code
change was required.

**Verification (actual output, 2026-12-02).**

```
$ dart format --output=none --set-exit-if-changed .
Formatted 12 files (0 changed) in 0.66 seconds.

$ dart analyze
Analyzing course_waitlist...
No issues found!

$ dart test
00:03 +122: All tests passed!

test/cli_options_test.dart:        +27
test/cli_process_test.dart:        +4
test/command_processor_test.dart:  +32
test/enrollment_service_test.dart: +59
```

Git check: 21 untracked submission files, no commits, nothing staged. Ignored
and present on disk: `.claude/`, `.dart_tool/`, `.idea/`,
`course_waitlist.iml`. No PDF exists in the project directory.

---

## 3. What the AI contributed and what the candidate controlled

- **AI:** project inspection, the implementation plan, all source code, tests
  and documents in this repository, the fault-injection and
  assertion-independence checks, and the diagnosis of the three CLI defects.
- **Candidate:** the architecture and business rules carried in from the
  earlier discussion; simplifying the prerequisite to a single course;
  replacing the missing scorecard with a traceability table; challenging
  whether invariants depended on assertions; deciding which defects to fix and
  which to document; staged approval gates; review of each file write and each
  stage report; and all commit and push decisions.
## 4. Independent Candidate Verification

Date: 2 December 2026

I independently executed the following commands in the Android Studio PowerShell terminal without using the AI coding assistant:

```text
PS C:\course_waitlist> dart analyze
Analyzing course_waitlist...
No issues found!

PS C:\course_waitlist> dart test
00:02 +122: All tests passed!
```

I also manually executed the CLI application with a capacity of two and verified:

- Successful enrollment of student1 and student2.
- Waitlist creation for student3 when capacity was full.
- Rejection of student4 due to an unmet prerequisite.
- Automatic promotion of student3 after dropping student1.
- Correct final enrollment count and empty waitlist.

I independently verified the Git remote and reviewed the list of 21 submission files.

The observed application behavior matched the expected business rules.

---

## 4. Post-review note (2026-12-02)

Added after the checks recorded above, at the candidate's instruction:

- The candidate confirms that they independently verified the implementation,
  then committed it and pushed it to `origin/main` themselves (commit
  `ae2daa0`, "Implement course enrollment and FIFO waitlist service"). The AI
  did not perform the commit or the push. Statements earlier in this record
  that nothing was committed were accurate when written.
- A read-only confidentiality scan of the tracked files and commit history
  was then run by the AI. It found no credentials, personal data, local paths
  or assessment document content in any file. Its one content finding was the
  unrelated project name in Prompt 1, which is now redacted as described at
  the top of this record. It also noted that the commit author metadata
  contains the candidate's e-mail address; the candidate chose to keep that
  Git identity unchanged. This note and the redaction are the only changes
  made after that commit.
