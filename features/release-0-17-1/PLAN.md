# Release 0.17.1: a design system package is the shared UI library

Status: Complete

## Outcome + scope

`ui_base_control_outside_library` no longer reports the controls that a design system package builds for itself. Non-goals: other rules that name `lib/core/widgets/`, a setting for the library folder.

## Sources + coverage

Sources: a report from a project that keeps its controls in a design system package — read in full.
- the rule reports a design system package (report): In scope — The controls of a package whose name ends in `design_system` or `ui_kit` do not report
- the rule still reports elsewhere (report): In scope — The same controls in any other package report
Reviewer: a second reader found that a quoted name or a name with a comment was not read, and that the rule document was out of date. Both are repaired, the first with test rows.
Deliverables: None

## Repository context

Owners: `lib/src/rules/source_scanner_rule.dart` (what counts as the library), `lib/src/rules/ui_single_source_rules.dart` (rule).
Same cause: Checked the other places that name `lib/core/widgets/`; they judge the layers of an app, not where a control belongs.
Single source: `isUiLibraryFile` is the only owner of the answer.

## Decisions + authorization

Blockers: None
Handoff: Approval
Authority: The owner approved the release of this version on 24 December 2026.

## Acceptance + steps

- [x] The controls of a package whose name ends in `design_system` or `ui_kit` do not report → `test/ui_single_source_rules_test.dart::base controls and raw values outside the library and theme are reported`.
- [x] The same controls in any other package report → `test/ui_single_source_rules_test.dart::base controls and raw values outside the library and theme are reported`.

## Baseline + execution

Result: Passed
Evidence: The new rows failed on the old rule with one report for each control, and pass with the change.
Execution: One builder, separate reviewer.

## Risks + recovery

An app named as a design system would escape the rule. The name must end in the exact words, so a feature package does not. Recovery: fix forward with the next patch version.

## ux_reference

N/A — analyzer package with no visual surface.

## Verification

Result: Passed
Evidence: The full `python3 .hooks/hard-eng.py check --base origin/main` passes.
E2E: Passed — `integration_test` loads the plugin in real projects.
Real service: N/A — no changed code calls an outside service.
Retro: No repeated failure.

Delivery target: Merge
Delivery: Pending — PR checks green, merge, then the tag publishes 0.17.1.
