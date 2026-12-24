# Release 0.17.0: loading, tab and motion rules, and a standalone command

Status: Complete

## Outcome + scope

Apps keep data on screen during a reload, tabs keep their state, and images and motion use the current Flutter forms: 13 new rules report the opposite. A compiled command runs the rules without a plugin host, for a build. Non-goals: quick fixes for the new rules, a stay-alive mode, the standard Dart lints in the command.

## Sources + coverage

Sources: issues 144, 145 and 146 of this repository — read in full.
- async_value_switch_over_when hint and loader rule (144): In scope — A loader before the value case reports, and a value test in any usual form passes
- tab_host_swaps_child, indexed_stack_no_ticker_mode, tab_family_not_cached (145): In scope — A tab host that swaps its child, an `IndexedStack` that leaves hidden tabs running and an uncached tab family report
- rationale comment of riverpod_feature_notifier_keepalive (145): In scope — A comment no longer excuses an auto-dispose feature notifier
- image, page, Hero and fold header rules (146): In scope — Images with no decode size, unanimated pushed pages, repeated Hero tags and icon-only fold headers report
- Android transition, switcher key, motion token and reduced motion rules (146): In scope — Zoom on Android, unkeyed switcher children, literal motion values and moving transitions with no reduced motion check report
Reviewer: a second reader compared the three issues with the code in three rounds. It named wrong hints, false alarms and quiet passes, and each one is repaired with a test. `.when(` stays with the rule that already bans it, and `useLogicalCacheSize` alone does not count, because Flutter ignores it without a cache size.
Deliverables: None

## Repository context

Owners: `lib/src/rules/` (rules), `lib/src/command/` (command), `bin/flutter_skill_lints.dart` (program), `.github/workflows/publish.yml` (release).
Same cause: Two fix hints named a loading case before the value case; both are repaired.
Single source: The version lives in `pubspec.yaml`; tests compare `version.dart`, and CI compares `CHANGELOG.md`.

## Decisions + authorization

Blockers: None
Handoff: Approval
Authority: The owner approved the release of this version on 24 December 2026.

## Acceptance + steps

- [x] A loader before the value case reports, and a value test in any usual form passes → `test/async_loader_rules_test.dart::reportsLoadingArmBeforeDataArm`.
- [x] A tab host that swaps its child, an `IndexedStack` that leaves hidden tabs running and an uncached tab family report → `test/tab_rules_test.dart::reportsBodyIndexedFromList`.
- [x] A comment no longer excuses an auto-dispose feature notifier → `test/source_scanner_rules_test/source_scanner_rules_part_03.dart::test_reportsCommentedEphemeralNotifier`.
- [x] Images with no decode size, unanimated pushed pages, repeated Hero tags and icon-only fold headers report → `test/smooth_widget_source_rules_test.dart::reports a network image with no decode size`.
- [x] Zoom on Android, unkeyed switcher children, literal motion values and moving transitions with no reduced motion check report → `test/motion_source_rules_test.dart::reports zoom mapped to Android`.
- [x] The command refuses input that would hide findings, such as an unresolved package → `test/command_refusal_test.dart::refuses a nested package that was never resolved`.
- [x] The command finds what the plugin reports → `integration_test/command_plugin_parity_test.dart::the command finds what the plugin reports through dart analyze`.
- [x] The options files of a project cannot switch a rule off → `test/command_report_test.dart::gives the same bytes whatever the analysis options files say`.
- [x] A release holds one compiled program for each platform → N/A — the release workflow builds and starts each program before it publishes.

## Baseline + execution

Result: Passed
Evidence: Before the change, `dart test` on main c33347e passed 3606 tests. The rows of the new rules and the refusal tests failed before their code existed.
Execution: Separate builders for the rules and the command, separate reviewer.

## Risks + recovery

A new error rule can report correct code. The reviewer ran the rules on about 60 public packages and each false alarm found is now a passing row. A published version cannot be reused. Recovery: fix forward with the next patch version.

## ux_reference

N/A — analyzer package with no visual surface.

## Verification

Result: Passed
Evidence: The full `python3 .hooks/hard-eng.py check --base origin/main` passes.
E2E: Passed — `integration_test` loads the plugin in real projects with Flutter 3.50.4, and the compiled command gives the same bytes in two runs on this package and on the Flutter examples.
Real service: N/A — no changed code calls an outside service.
Retro: The first command used private analyzer libraries, which the dead-code check refuses → it now uses the public API only.

Delivery target: Merge
Delivery: Pending — PR checks green, merge, then the tag publishes 0.17.0.
