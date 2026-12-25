# Run the package checks beside the tests

Status: Complete

## Outcome + scope

`Package Analysis` and `Publish Dry Run` start with the other jobs of a pull request. They no longer wait for the tests. Every check stays required, and the release tag still waits for all of them. Non-goals: fewer tests, a change to a rule, a new version.

## Sources + coverage

Sources: N/A — the owner's request for faster checks is the only source.
Deliverables: None

## Repository context

Owners: `.github/workflows/dart.yml` (jobs of a pull request and the release tag).
Same cause: N/A — no bug. `format` and `analyze` only repeat the result of `test`, so they must keep waiting for it.
Single source: `needs` of `release-tag` is the only list of the jobs that a release needs.

## Decisions + authorization

Blockers: None
Handoff: Approval
Authority: The owner asked on 25 December 2026 for faster checks in every project. The version does not change, so a merge publishes nothing.

## Acceptance + steps

- [x] `pana` and `publish-dry-run` start without waiting for another job → N/A — GitHub schedules the jobs; the run of the pull request shows the start times.
- [x] `release-tag` still needs all seven jobs → N/A — its `needs` list does not change.

## Baseline + execution

Result: Passed
Evidence: In the last four pull request runs with green checks the two jobs started 211 to 282 seconds after the push, and the last one ended after 322 to 389 seconds. All other jobs were done after 202 to 272 seconds.
Execution: Single builder.

## Risks + recovery

The two jobs now also run when a test fails, which costs about two free machine minutes. Recovery: revert the commit.

## ux_reference

N/A — workflow file with no visual surface.

## Verification

Result: Passed
Evidence: In the first run of the pull request both jobs started with the others and passed after 25 and 74 seconds. All native gates passed in that run; it stopped only on the text of this plan.
E2E: N/A — no product code changes.
Real service: N/A — no changed code calls an outside service.
Retro: No repeated failure.

Delivery target: Merge
Delivery: Pending — PR checks green, merge. No release follows, because the version stays the same.
