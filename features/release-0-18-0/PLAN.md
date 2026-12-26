# Release 0.18.0: judge only the asked files, and run the Riverpod rules

Status: Complete

## Outcome + scope

The command judges only the files it is asked for, keeps the work of the analyzer for its next run, and also runs the rules of `riverpod_lint` when they are asked for by name. Non-goals: new rules of this package, a change to the analyzer plugin.

## Sources + coverage

Sources: a measurement of the command on real apps — read in full.
- one changed file costs a run over all files (measurement): In scope — With the key `files` only the named files are judged
- every run starts from nothing (measurement): In scope — With the key `store` the next run reads the kept work
- a project that uses `riverpod_lint` gets no answer from the command (measurement): In scope — The released program runs a rule of `riverpod_lint` by its name
Reviewer: a second reader read the change twice; the points of the first round are repaired and the second round found nothing.
Deliverables: None

## Repository context

Owners: `lib/src/command/request.dart` (keys), `lib/src/command/judge.dart` (which files are judged), `bin/kept_analysis.dart` (kept work), `tool/flutter_skill_lints_command.dart` (the released program).
Same cause: N/A — new keys and new rules, no bug is fixed; without the keys the answer is the same as before.
Single source: `commandRules` is the only list of the rules in the released program.

## Decisions + authorization

Blockers: None
Handoff: Approval
Authority: The owner approved the release of this version on 26 December 2026.

## Acceptance + steps

- [x] With the key `files` only the named files are judged → `test/command_asked_files_test.dart::judges only the asked files`.
- [x] With the key `store` the next run reads the kept work → `test/command_start_files_test.dart::the kept analysis reads a package and writes its work into the folder`.
- [x] The released program runs a rule of `riverpod_lint` by its name → `test/command_other_plugin_test.dart::the program of a release runs the rules of riverpod_lint`.

## Baseline + execution

Result: Passed
Evidence: The new tests failed before the change and pass with it.
Execution: One builder, separate reviewer.

## Risks + recovery

The kept work is read by inner parts of the analyzer, so the released program is compiled with the versions of the lock file. Recovery: fix forward with the next patch version.

## ux_reference

N/A — analyzer package with no visual surface.

## Verification

Result: Passed
Evidence: The full `python3 .hooks/hard-eng.py check --base origin/main` passes.
E2E: Passed — `integration_test` loads the plugin in real projects.
Real service: N/A — no changed code calls an outside service.
Retro: No repeated failure.

Delivery target: Merge
Delivery: Pending — PR checks green, merge, then the tag publishes 0.18.0.
