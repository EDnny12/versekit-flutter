# <Task name>

Use only for nontrivial changes, following the [workflow](../engineering/workflow.md).
Remove inapplicable sections; do not duplicate an existing PRD.

- Type: FEATURE / BUGFIX / REFACTOR
- Status: PLAN / IMPLEMENT / VALIDATE / ready for REVIEW / REVIEW / validation/fixes pending / ready for human approval / human-approved
- Original requirement: <link or request>
- Diff base: <commit>; pre-existing work outside scope: <files/hunks>
- Allowed task files: <files/modules; update only with authorization>
- Next action or blocker: <what is needed to continue; update before pausing>

## Objective and scope

<Problem, expected behavior, and exclusions. For BUGFIX: reproduction and
expected/observed behavior. For REFACTOR: behavior and contracts to preserve.>

- Non-goals / out of scope: <including relevant pre-existing debt in touched
  files; preserve unless authorized or necessary for acceptance>

## Acceptance

| ID | Decidable met/not-met outcome | Planned evidence / expected result |
| --- | --- | --- |
| AC-01 | <Outcome, including relevant failures/boundaries; define a rubric for unavoidable qualitative judgment> | <Automated test/command when appropriate, otherwise observable/manual state and expected result> |

## Design and plan

- References and existing pieces to reuse: <links>
- Affected contracts/layers/files: <brief list>
- Invariants and boundary map: <risk-proportionate observable invariants; producers, consumers and semantic writers including unchanged cleanup/lifecycle jobs; serialization, failure and compatibility boundaries; relevant completion orders for concurrency/session/revision/delete; early risky vertical slices>
- Applicable risks: <errors, concurrency, privacy, compatibility>
- Skills: <name and purpose>
- Native handoff references: <accessible requirement/spec, authorized changes, final plan, baseline, skills, acceptance, gates and risks; inline inaccessible chat decisions only; shared role contract in workflow>
- Role selections: <model/effort and material-risk rationale; reassess risk, not round count>
- [ ] <Implementation step>
- [ ] <Codegen if applicable; check.sh profiles and additional tests/manual checks>
- [ ] REVIEW against acceptance and final diff

## Decisions and scope changes

<Only if changes occur: what changed, why, and a reference to its authorization.
Do not replace the original requirement to justify the implementation.>

## Evidence and closure

- Validated state: <commit revision, or uncommitted task files plus reproducible
  task-diff/file-content hashes or equivalent stable identifier; date>
- Commands and results: <exact command plus material arguments/profile/toolchain,
  exit/result, concise output summary, and every skipped/pending portion or limitation>
- Acceptance: <AC-01 → named scenario/test, trigger and assertion or justified manual observation; actual command/filter, execution/result and state → met/failed/unproven>
- IMPLEMENTER report: <changed/new files, deviations, criterion evidence, exact
  commands/results and exact tested-state identifier; pre-handoff self-review
  coverage, findings/fixes, affected checks rerun and why, blockers, and
  remaining limitations>
- REVIEWER handoff: <factual package per the [workflow](../engineering/workflow.md#review-and-human-approval); include task diff with untracked files, validation, limitations, and information only in chat>
- Scoped review manifest: <base, task files/hunks and pre-existing baseline; relevant dependencies/contracts, requirement/plan/evidence; selected aggregate gate inputs recorded separately; existence/type/content and relevant index identity, additions/deletions/rename sides>
- Checkout inventory/classification: <tracked staged/unstaged status and untracked/add/delete/rename paths plus changed-path identities (including already-dirty paths) before/after review; outside changes with unrelated/relevant/unknown rationale and resulting validation/review action; documented transient artifacts>
- Review freeze: <task and relevant dependency writers stopped; unrelated writers allowed per workflow>
- Independent REVIEW: <report/conversation reference, date, reviewer model/effort, and reviewed state>
- REVIEWER findings: <durable IDs, trigger, location, impact, evidence, expected correction, disposition and literal verdict; copy or summarize inaccessible reports sufficiently>
- REVIEWER verdict: <pending / PASS / PASS WITH NON-BLOCKING FINDINGS / BLOCKED; record in the main context>
- Result: <ready for REVIEW / ready for human approval / validation/fixes pending>
- Continuation (if needed): <same checkout/baseline, manifest/inventory/classification, accessible complete evidence/finding/verdict references, authorization, cumulative review/BLOCKED counters, prior decisions, pending phase/model/effort; source stopped and destination acknowledgment verified>
- Human approval: <pending; record only an actual decision>
