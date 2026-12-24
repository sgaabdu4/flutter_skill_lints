# Update the locked packages and remove the finished plans

Status: Complete

## Outcome + scope

The lock file holds the current analyzer, plugin and test packages, and `features/` no longer holds plans of finished work. Non-goals: a new package version, new rules, wider or narrower version ranges in `pubspec.yaml`.

## Sources + coverage

Sources: N/A — the owner's request is the only source.
Deliverables: None

## Repository context

Owners: `pubspec.lock` (locked versions), `features/` (plans). `.pubignore` already keeps `features/` out of the published package.
Same cause: N/A — no fault is fixed.
Single source: N/A — each locked version lives once in `pubspec.lock`.

## Decisions + authorization

Blockers: None
Handoff: Approval
Authority: The owner asked for the Flutter tool repositories to work, to be current and to hold no old files. A merge publishes nothing; only a version tag does.

## Acceptance + steps

- [x] `pubspec.lock` holds analyzer 14.8.0, analysis_server_plugin 0.3.27, analyzer_plugin 0.14.21, analyzer_testing 0.4.6 and test 1.34.0 → N/A — a locked version has no behavior of its own; the whole test suite proves the rules still give the same results.
- [x] The 53 finished plan folders are gone and no script, test or document names one → N/A — a removed file has no behavior to test.

## Baseline + execution

Result: Passed
Evidence: Before the change, `dart test` on main 37b612c passed 3606 tests.
Execution: Single builder, separate reviewer: one commit removes the plans, one updates the lock file.

## Risks + recovery

A newer analyzer can change what a rule reports. The suite and the real analyzer-server smoke test show that. Recovery: revert the commit; nothing is published by the merge.

## ux_reference

N/A — analyzer package with no visual surface.

## Verification

Result: Passed
Evidence: The full `python3 .hooks/hard-eng.py check --base origin/main` passes: 3606 tests, 92.62% line coverage, no analyzer, security or dead-code finding. Two tests first failed because analyzer 14.8 reports a part file that names an unnamed library; their test file now names the library by URI, and no rule changed.
E2E: Passed — `dart test integration_test` with Flutter 3.50.4 loads the plugin in real projects through the analysis server; all 3 tests pass.
Real service: N/A — no changed code calls an outside service.
Retro: Dependabot opens one pull request for each package and each one fails for want of a plan → no change here; the move to the new checks covers it.

Delivery target: Merge
Delivery: Pending — PR checks green, then merge.
