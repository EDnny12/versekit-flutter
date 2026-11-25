# Engineering workflow — Native agent harness

Requirement/spec → PLAN → IMPLEMENT → VALIDATE → REVIEW → final human approval.
In Codex, the main context is the ORCHESTRATOR, which delegates planning to a dedicated PLANNER custom agent ([`.codex/agents/planner.toml`](../../.codex/agents/planner.toml)) when nontrivial planning is warranted. In Antigravity and Claude, the main context performs ORCHESTRATOR + PLANNER. It owns scope, selected
skills and validation gates, handoffs, and state verification, and coordinates
blocking decisions and final human approval. For an authorized
change request, it dispatches native
subagents sequentially: in Codex, an optional PLANNER (when planning is nontrivial),
then one IMPLEMENTER, and after validation, one independent REVIEWER; in Antigravity
and Claude, one IMPLEMENTER and one independent REVIEWER. This is native
subagent routing only: it adds no CI, framework, product, or architecture change.

## Native routing and roles

Codex reads project defaults from [`.codex/config.toml`](../../.codex/config.toml).
The named roles are [planner](../../.codex/agents/planner.toml),
[worker](../../.codex/agents/worker.toml), [worker_complex](../../.codex/agents/worker_complex.toml),
and [reviewer](../../.codex/agents/reviewer.toml). The table below and
[`CLAUDE.md`](../../CLAUDE.md) carry the Antigravity and Claude defaults.
The runtime or UI can override the main
context's model, and its effort where the environment has one; neither text
nor a configuration file can switch either. Record the requested selection and
report the actual selection only when it is known; never claim a live switch
occurred. Surface any active main model or effort that differs from the
project default rather than claiming the configuration changed it. If a
requested role model or effort is unavailable, report that fact instead of
claiming the dispatch used it. Explicit native spawn values override global
agent defaults; custom-agent fields then apply as described below.

The supported environment configurations are:

| Environment | ORCHESTRATOR | PLANNER | IMPLEMENTER | REVIEWER |
| --- | --- | --- | --- | --- |
| **Codex** (Standard mode by default) | GPT-6.2 Sol at `medium` | GPT-6.2 Sol via optional `planner`, default `low`, also allows `medium`, `high`, or `xhigh` | GPT-6 Luna via `worker` for bounded tasks or GPT-6.1 Terra via `worker_complex` for complex tasks, both allow `medium`, `high`, `xhigh`, or `max` | GPT-6.2 Sol via a fresh REVIEWER, at `medium` for bounded low-risk work, `high` for business logic, material dependencies or edge cases, or `xhigh` for critical security, concurrency or exceptional risk |
| **Antigravity** (Google/Gemini native tools) | Gemini 3.1 Pro Preview `high` | *(shares main context)* | Gemini 3.8 Flash `high` (`Model: "flash"`) | Gemini 3.1 Pro Preview `high` (`Model: "pro"`) |
| **Claude** (Anthropic `CLAUDE.md`) | Claude Opus 5 `high` | *(shares main context)* | Claude Sonnet `high` | Claude Opus 5 `high` |

For Claude, `model` (`sonnet` / `opus`) carries the dispatched model; `high`
states intended depth rather than a parameter passed to the dispatch, and the
ORCHESTRATOR's own model is a developer selection (`/model`), not a table
default.

Codex provides exactly two IMPLEMENTER choices, both official standalone custom
agents discovered by name and defined in `.codex/agents/`. Dispatch exactly one
writer for a task. Classify by the overall complexity and risk of the work, not
file count or requested effort: `worker` is for simple, bounded changes; use
`worker_complex` when the change spans layers, has material edge cases or
dependencies, or carries architectural, concurrency, security, or critical risk.
For each correction dispatch, select by the remaining work's complexity and risk.
This routing supersedes the former counter-based rule for future dispatches;
historical decisions and counters remain intact.

The ORCHESTRATOR, PLANNER, and REVIEWER use GPT-6.2 Sol. The `worker` role
uses GPT-6 Luna and `worker_complex` uses GPT-6.1 Terra.
The root configuration disables Fast mode with `[features].fast_mode = false`
and sets `service_tier = "default"` for Standard routing. Active session settings and
managed policy can override the project default. Report a blocked phase if the
required role contract is unavailable. This applies to the first dispatch,
corrections, and continuation chats. See the [configuration reference](https://developers.openai.com/codex/config-reference/)
and [subagent configuration](https://learn.chatgpt.com/docs/agent-configuration/subagents).

Calibrate effort within the selected worker: use `medium`
for well-specified complex work with bounded interfaces, `high` for cross-layer
interactions or substantial edge-case analysis, `xhigh` for critical
architecture, concurrency, security, or exceptional risk, and `max` only for
exceptionally demanding reasoning where the extra depth justifies latency and
token cost. Do not choose based on file count or round number alone. For simple
work, use `medium` by default; choose `high`, `xhigh`, or `max` only when the
reasoning need warrants it while scope remains bounded. No role file hardcodes
the effort, preserving the project's global `medium` default.
Select the worker and effort before initial dispatch. If the worker role or effort of
an active IMPLEMENTER must change, stop that writer and its pending commands,
then make a fresh dispatch; runtime controls may not expose a newly added custom
agent immediately, so report unavailability instead of silently falling back.

### Role Authorities and Handoffs

- **ORCHESTRATOR**: Main context (in Antigravity and Claude, also performs PLANNER). In Codex, runs GPT-6.2 Sol at `medium` as harness policy (the Orchestrator does not attempt to self-scale its own effort; runtime/UI overrides can still alter the live effective value). Coordinates the flow, classifies task complexity, delegates to planner when warranted or directly to workers, verifies validation gates and state, and presents results for final human approval after independent REVIEW.
- **PLANNER**: Optional subagent dispatch in Codex. Produces and self-reviews the complete implementation plan, identifies risks and dependencies, and specifies validation criteria without modifying any workspace or repository file or Git state, even if inherited permissions are broader. The ORCHESTRATOR dispatches PLANNER only when the task warrants nontrivial planning — changes spanning multiple layers, architectural decisions, ambiguity, concurrency, security, or critical problems. Simple, clearly bounded tasks do not require spawning PLANNER: the ORCHESTRATOR formulates the objective, acceptance criteria, and validation directly, performs a proportionate whole-plan self-check against the same completeness concerns, then passes the plan straight to the IMPLEMENTER. In Antigravity and Claude, planning always shares the main context. In Codex, when spawned, it is the dedicated official custom agent ([`.codex/agents/planner.toml`](../../.codex/agents/planner.toml)) using GPT-6.2 Sol and `sandbox_mode = "read-only"`; Codex reapplies the parent's live sandbox and approval controls, so the no-mutation instruction remains mandatory even if its effective permissions are broader. Spawn it with a calibrated `reasoning_effort`, using `low` by default:
  - `low`: default for ordinary nontrivial planning with clear requirements
  - `medium`: bounded but constraint-heavy or multi-step planning
  - `high`: multiple layers, architectural decisions, or material ambiguity
  - `xhigh`: critical architecture, concurrency, security, or exceptional risk

  Before handoff, PLANNER checks the whole plan against the requirement, authorized
  changes, and relevant repository contracts: scope and requirement coverage;
  design/interfaces/invariants and dependency order; risks, edge cases and
  failure behavior; objective criteria and sufficient evidence; and implementer
  actionability. It corrects real in-scope defects and repeats the check until
  none is known, flags unverifiable facts or unresolved blockers, and returns a
  concise summary of coverage, corrections, and limitations. This plan
  self-review is not independent product/code REVIEW and does not replace either
  the IMPLEMENTER's pre-handoff self-review or the fresh REVIEWER phase.
- **IMPLEMENTER**: One child writes only the authorized task scope, validates it, performs the required comprehensive pre-handoff self-review, and reports facts to the main context. In Codex, choose exactly one custom agent by overall task complexity and risk: `worker` uses GPT-6 Luna for bounded changes and `worker_complex` uses GPT-6.1 Terra for complex work. Both accept `medium`, `high`, `xhigh`, or `max`. Select each correction by remaining complexity and risk. Both definitions omit `model_reasoning_effort`, so the selected effort remains effective. Runtime availability depends on the model catalog and custom-agent discovery; never claim a live switch or a specific speedup that was not verified. A higher effort does not resolve missing requirements or plan decisions; return those to PLAN or the ORCHESTRATOR. If the worker role or effort of an active IMPLEMENTER must change, stop that writer and its pending commands before dispatching a fresh writer. Only one implementation writer is active per flow. Its self-review is part of IMPLEMENT and is not an independent review verdict.
- **REVIEWER**: A fresh child independently reviews the frozen submitted state and returns a verdict without edits. In Codex, use GPT-6.2 Sol in every round and continuation chat. Prefer the custom `reviewer`. If the native tool omits that agent type, dispatch a fresh `default` agent with explicit `model="gpt-6.2-sol"`, the selected effort, and the same read-only contract from [reviewer.toml](../../.codex/agents/reviewer.toml). Select `medium` for clear, bounded, low-risk documentation or small tasks, `high` for business logic, material dependencies or edge cases, and `xhigh` for critical security, concurrency or exceptional risk. Record the effort and risk rationale; reassess when material risk changes, not merely because the round count increases. All tiers require the same comprehensive coverage and verdict standards. There is no REVIEWER model escalation. This routing does not expand the authorized scope.

#### Codex Configuration Precedence and Custom Planner Rationale

- **Custom Planner subagent vs. `plan_mode_reasoning_effort`**: Codex provides a native `plan_mode_reasoning_effort` configuration setting (supporting up to `xhigh`) for interactive plan mode. However, a custom Planner subagent (`.codex/agents/planner.toml`) is more suitable for the dynamic routing required by this harness: it allows per-task dynamic scaling of reasoning effort (`low`, `medium`, `high`, `xhigh`) based on assessed complexity, configures a `read-only` sandbox mode (subject to effective runtime verification), and cleanly separates orchestration from planning.
- **Planner completeness**: The Planner checks that each in-scope requirement maps to a sequenced implementation step and acceptance evidence, and that each step is actionable by a different implementer. This project-specific check makes traceability and handoff readiness explicit; it is consistent with OpenAI guidance to state task context, constraints, steps, and verification in [prompting](https://learn.chatgpt.com/docs/prompting) and [subagent configuration](https://learn.chatgpt.com/docs/agent-configuration/subagents), without presenting the project's thresholds as OpenAI requirements.
- **OpenAI model and effort precedence**: This resolution applies only to `model` and `model_reasoning_effort`. Before custom-agent values apply, Codex resolves each field from the explicit spawn value, then the `[agents]` default, then the parent value. If an explicit spawn or `[agents]` selects a model and neither supplies an effort, Codex uses that model's default effort. A custom agent file's set `model` or `model_reasoning_effort` then wins for that field; a custom file that sets only `model` preserves the previously resolved effort. All four named role files set only the model of these two fields, so each role uses its configured model at the calibrated spawn effort.
- **Context isolation with `fork_turns="none"`**: Passing `fork_turns="none"` in `collaboration.spawn_agent` is an internal harness policy to ensure context cleanliness and independence; it is a deliberate project rule rather than an official OpenAI public recommendation.

In PLAN, select and record each role's effort and rationale. Models adapt their
reasoning within the selected effort. Do not escalate every role automatically.
Revisit each affected role's effort when new complexity, unresolved reasoning
failures, or review findings justify it (in Codex, both the simple and complex
IMPLEMENTER can scale to `max`, when warranted by task complexity);
increased effort does not replace missing requirements or fixing environment or
tool failures. Choose the Codex IMPLEMENTER and its effort before first dispatch:
simple tasks use `worker` (`medium`, `high`, `xhigh`, or `max`); complex tasks
use `worker_complex` (`medium`, `high`, `xhigh`, or `max`). Route by overall complexity
and risk rather than file count, effort or review count for every dispatch.
Simple work defaults
to `medium`;
complex work uses `medium` for bounded, well-specified complexity, `high` for
cross-layer or edge-case analysis, and `xhigh` for critical risk. If a change is
needed after that IMPLEMENTER is active, stop the writer and its pending
commands before dispatching a fresh IMPLEMENTER with the newly selected role or effort.

### Native Subagent Dispatch per Environment

For every role, pass the controls that environment provides — model, plus
effort where that parameter exists — and never create a full-history fork; in
Claude a fresh context is structural, not a passed value.

- **In Codex**:
  ```text
  # Optional: dispatched only when task warrants nontrivial planning
  collaboration.spawn_agent(
    agent_type="planner", task_name="planner", message="ROLE: PLANNER ...",
    model="gpt-6.2-sol", reasoning_effort="low", fork_turns="none")

  # Simple, bounded task or correction.
  # Dispatch this OR the eligible complex-worker example below.
  collaboration.spawn_agent(
    agent_type="worker", task_name="implementer_round_1",
    message="ROLE: IMPLEMENTER ...",
    model="gpt-6-luna", reasoning_effort="medium", fork_turns="none")

  # Complex task or correction: one writer only.
  collaboration.spawn_agent(
    agent_type="worker_complex", task_name="implementer_round_1",
    message="ROLE: IMPLEMENTER ...",
    model="gpt-6.1-terra", reasoning_effort="medium", fork_turns="none")

  # Example: material harness dependencies justify high; bounded low-risk work
  # uses medium, and critical security/concurrency or exceptional risk uses xhigh.
  # If the tool omits the reviewer type, use agent_type="default" with the
  # same explicit GPT-6.2 Sol model, effort, fresh context, and read-only handoff below.
  collaboration.spawn_agent(
    agent_type="reviewer", task_name="reviewer_round_1",
    message="ROLE: REVIEWER; read-only; contracts: .codex/agents/reviewer.toml and docs/engineering/workflow.md#review-and-human-approval; task: <accessible spec, manifest and evidence references>; inaccessible chat decisions: <if any> ...",
    model="gpt-6.2-sol", reasoning_effort="high", fork_turns="none")
  ```
  Use a unique `task_name` for every fresh or replacement round (for example,
  `planner_round_2`, `implementer_round_2`, or `reviewer_round_2`).
  Select exactly one IMPLEMENTER custom agent based on overall complexity and
  risk, then select a permitted `reasoning_effort` before the initial dispatch:
  `worker` allows `medium`, `high`, `xhigh`, or `max`; `worker_complex` allows
  `medium`, `high`, `xhigh`, or `max`. If the selected worker role or effort must change
  after dispatch, stop the current writer and its pending commands first.
  Apply the same complexity and risk selection to every correction dispatch.

- **In Antigravity**:
  ```text
  invoke_subagent(Subagents: [{
    TypeName: "self", Role: "IMPLEMENTER",
    Prompt: "ROLE: IMPLEMENTER ...", Model: "flash"}])

  invoke_subagent(Subagents: [{
    TypeName: "self", Role: "REVIEWER",
    Prompt: "ROLE: REVIEWER; read-only; contract: docs/engineering/workflow.md#review-and-human-approval; task: <accessible spec, manifest and evidence references>; inaccessible chat decisions: <if any> ...",
    Model: "pro"}])
  ```

- **In Claude**:
  ```text
  Agent(
    description="implementer", prompt="ROLE: IMPLEMENTER ...",
    subagent_type="general-purpose", model="sonnet")

  Agent(
    description="reviewer", prompt="ROLE: REVIEWER; read-only; contract: docs/engineering/workflow.md#review-and-human-approval; task: <accessible spec, manifest and evidence references>; inaccessible chat decisions: <if any> ...",
    subagent_type="general-purpose", model="opus")
  ```
  `Agent` has no `reasoning_effort` parameter; `model` (`sonnet` / `opus` /
  `haiku` / `fable`) is the only per-dispatch control. Every call starts a
  child with no memory of prior runs, so a fresh context is structural, the
  Claude equivalent of Codex's `fork_turns="none"`. `SendMessage(to: "<agent
  name or id>", message: ...)` resumes an existing child with its full
  context — the equivalent of `collaboration.followup_task` in Codex or
  `send_message` in Antigravity — and likewise cannot change its model.
  `subagent_type` selects an agent definition; `general-purpose` is the
  portable choice with full tools. An agent type without file-writing tools
  is a better REVIEWER choice where available, since it makes the read-only
  rule structural rather than procedural.

Except for the official Codex custom agent definitions
(`planner`, `worker`, `worker_complex`, and `reviewer`),
the per-dispatch identifier (`task_name` in Codex, `TypeName`/`Role` in
Antigravity, `description` in Claude) is only a label: do not create ad-hoc role
configurations, app tasks, CLI subprocesses, SDK/framework orchestration,
or other invented routing in any environment. The only app-task exception is
the explicitly user-authorized capacity continuation described below, through
an available native new-chat tool. If a required native control,
model, or effort tier is unavailable, stop the affected delegation and report it
unavailable; never silently fall back to direct main implementation, to
self-review in place of the independent REVIEWER, or to a different model or
effort.

Only one implementation writer is active. During IMPLEMENT, the main context
owns only non-overlapping task-spec/evidence entries and does not edit the
IMPLEMENTER's allowed files. Freeze task writers and writers of relevant dependencies while REVIEWER is active; unrelated writers may continue under the scoped state protocol below.
A child given an explicit `ROLE` never recursively orchestrates or spawns
subagents. Informational requests stop without dispatching subagents.
PLAN-only requests in Codex dispatch PLANNER (when planning is nontrivial) and return the plan without
dispatching an IMPLEMENTER or REVIEWER; in Antigravity and Claude, PLAN-only
requests complete planning in the main context and stop without dispatching
subagents.

A followup task or message (`collaboration.followup_task` in Codex, `send_message`
in Antigravity, `SendMessage` in Claude) cannot change an existing child's effort
or model. For an ordinary in-scope fix that keeps the selected worker role, effort and model,
continue the same IMPLEMENTER. If reconsideration needs a different worker role or effort
(Codex) or a different model (any environment), stop the current writer and its
pending commands before dispatching one fresh IMPLEMENTER with the controls that
environment actually provides — explicit model, plus effort where that parameter
exists — plus a factual handoff; preserve the one-writer rule and the existing
cumulative review counters and prior routing decisions; select each correction
by remaining complexity and risk.
Every fresh REVIEWER likewise receives its selected model
explicitly, and its effort where the environment has one.

The shared detailed role contract lives in this workflow. Send compact factual
handoffs using accessible references to the original requirement/spec, authorized
scope changes, final plan, allowed files/hunks, pre-existing baseline, selected
skills, acceptance criteria, gates, risks, and scoped state manifest. Include
inline text only for inaccessible requirements or settled decisions held in chat;
verify that referenced evidence is accessible to the receiving role. Do not copy
broad documents or implementation reasoning/transcripts into REVIEWER context.
Children may inspect relevant surrounding code and repository rules.

IMPLEMENTER returns references to changed/new/deleted/renamed files and task
hunks, deviations, criterion evidence, exact commands/results and tested state,
self-review coverage/findings/fixes, affected reruns, and remaining limitations.
Evidence names the revision for committed work and a reproducible task diff or
content identity for uncommitted work, together with the scoped manifest below.
For each gate include command, material arguments/profile/toolchain, result,
concise output summary, and all skipped/pending portions. The main verifies the
report against the checkout; unsupported claims or missing, ambiguous, skipped,
or failed validation do not count as passing. Reuse an eligible IMPLEMENTER for
in-scope corrections with unchanged role, model and effort; always use a fresh REVIEWER.

### Scoped state and concurrent work

The review manifest defines the task's integrity boundary, not its allowed edit
scope. Record task-owned files/hunks and the pre-existing baseline in touched
files, relevant dependencies and contracts, and requirement/plan/evidence
references. Record inputs to selected validation gates separately where their
coverage is broader than review dependencies. Include dependencies outside allowed
edit files when acceptance or validation depends on them; inclusion grants no
edit authority. Use file existence, type and content identity and relevant index
identity to detect working-tree and staged-only changes. Represent additions,
deletions and both sides of renames explicitly, including relevant untracked
files. A reproducible diff/file hash or equivalent stable identifier is enough;
do not hash every checkout file as an automatic invalidation boundary.

At PLAN, validation audit, immediately before and after REVIEW, and before
accepting a verdict, compare the manifest and a lightweight checkout inventory
of tracked status, staged/unstaged changes, untracked paths, additions, deletions
and renames. Record content/diff identities for changed paths (including already
dirty and untracked paths) and relevant index identities, so a later edit to an
already-dirty path cannot hide behind unchanged status. Do not read secrets or
real user data for this inventory; if a protected path could be relevant and
cannot be safely verified, investigate or report pending. The inventory discovers
changed/new paths, including dependencies absent from the original manifest; it
does not require hashing every checkout file.
Classify changes outside the manifest using relevant contracts, imports,
consumers, schemas, generators, configuration, tests and gate inputs:

- Proven unrelated changes preserve the verdict and unchanged valid evidence;
  record their paths and the relevance rationale without reverting them.
- Changes relevant to reviewed contracts or acceptance extend/update the
  manifest, invalidate the verdict, and require affected gate revalidation and a fresh independent REVIEW of the new state.
- Unknown relevance requires targeted investigation. If it remains unresolved,
  report **validation/fixes pending**; a REVIEWER returns `BLOCKED` for incomplete
  coverage. Never silently ignore unknown paths or claim an unchanged state.

Record documented expected transient gate artifacts and classify unexpected
changes by the same rules. If selected gates inspect the whole checkout, include
their actual inputs in relevance classification even when outside the edit scope.
The gate implementation is unchanged: a broad gate may need rerunning after an
otherwise unrelated edit that affects its inputs. Aggregate gate coverage alone
does not make every input a review dependency: rerun the affected gate and audit
its new evidence without automatically requiring fresh independent REVIEW when
reviewed contracts and acceptance remain unchanged. A failed/pending required
gate prevents final approval. If the rerun reveals a relevant defect or changes
acceptance evidence/limitations materially, obtain fresh REVIEW. Evidence is
reusable only when relevant inputs and execution conditions remain valid.

For new concurrent tasks, prefer a suitable isolated worktree when available.
Preserve the current dirty checkout and its baseline; do not automatically move
or copy ongoing work into a worktree. The available Codex `create_worktree` tool
starts from a Git ref and does not copy uncommitted state. Worktrees reduce
collisions but do not replace dependency classification or review integrity.
These procedural comparisons do not guarantee race-free isolation; if concurrent
changes prevent a verifiable boundary, stop affected writers and report pending.

## Task input and size

Read the relevant [README sections](../../README.md#development-guidelines) and
the original requirement. Keep existing PRDs in place and link to them.
For changes spanning contracts/layers, privacy, persistence, concurrency, or
scope that is difficult to track, use the [template](../specs/_template.md) at
`docs/specs/<task-name>.md`. Reuse an existing document if it already contains
the necessary technical contract and plan; an additional spec covers only the
missing details without copying the PRD. If the request restricts allowed files,
keep the contract and evidence in the conversation.
A small fix only needs an objective, acceptance criteria, and validation in chat.
Keep status, checklist, decisions, blockers, and next action in that same document
(or chat for small tasks). Update them at milestones and before pausing or handing
off work; no separate progress file is needed.
Keep harness documentation in English and existing PRDs in their original language.

| Type | Input and analysis | Plan and implementation | Validation and review |
| --- | --- | --- | --- |
| FEATURE | Requirement/PRD; behavior, boundaries, and reusable components. | Define acceptance and contracts; implement through affected layers. | Demonstrate criteria, failure handling, and access control; review omissions and scope. |
| BUGFIX | Expected/observed behavior and reproduction; locate the cause. | Fix the cause with the smallest appropriate change; add a regression test when there is behavior to protect. | Confirm the reproduction fails before and passes after when feasible; review side effects. |
| REFACTOR | Technical objective; behavior and contracts to preserve. | Identify dependencies and characterize behavior where tests are missing; restructure within scope. | Verify equivalence, existing contracts/data, and absence of new functionality. |

## PLAN

1. Identify branch, base commit, and existing tracked/untracked changes using
   `git status --short`, `git diff`, and `git diff --cached`. Do not stash, reset,
   or commit someone else's work. Establish the scoped manifest and checkout
   inventory described above. A Git base alone cannot distinguish existing
   uncommitted changes: record which files/hunks belong to the task.
2. Map the requirement to the current flow, layers, contracts, and components.
   Define acceptance criteria that are objectively decidable as met or not met
   and traceable to evidence. Map each criterion to an automated test or command
   when appropriate, or, when automation is infeasible, to an explicit
   observable/manual state and expected result. For unavoidable qualitative
   judgment, define the rubric and evidence instead of relying on an undefined
   subjective qualifier. Document non-goals and out-of-scope boundaries,
   including relevant pre-existing debt in touched files; preserve that debt
   unless its change is authorized or necessary to satisfy acceptance. Map
   risk-proportionate observable invariants to producers, consumers and semantic
   writers, including unchanged cleanup and lifecycle jobs. Identify actual
   serialization, failure and compatibility boundaries and relevant completion
   orders for concurrent, session, revision and delete flows. Prefer early vertical
   slices across risky boundaries to blanket exhaustive matrices.
3. Record relevant skills, expected files/modules, steps, and validation profiles.
   Include targeted tests and necessary manual checks.
4. Resolve only blocking decisions with the user and choose the planning path:
   - **Nontrivial planning**: For tasks spanning multiple layers, architectural decisions,
     ambiguous scope, or critical risk, dispatch the Codex PLANNER with calibrated
     `reasoning_effort` (`low`, `medium`, `high`, `xhigh`), or produce the formal plan in the
     main context in Antigravity and Claude. Record the complete plan and acceptance
     criteria; unless the request is PLAN-only, proceed to IMPLEMENT when no genuine
     blocking decision remains.
   - **Straightforward / bounded tasks**: For a clear, already-authorized fix or tweak,
     record a concise main-context contract (objective, acceptance criteria, scope, and
     validation) and dispatch IMPLEMENTER without an extra approval pause.
   Before dispatching an IMPLEMENTER from a nontrivial plan, the ORCHESTRATOR checks
   that it includes, where relevant, affected files/components and ownership,
   settled design and data/interface contracts, material edge cases, dependency
   order, acceptance evidence, decisions reserved for the ORCHESTRATOR or user,
   and the PLANNER's stated whole-plan self-review coverage, corrections, and
   limitations. Return an incomplete plan to PLAN; resolve a material design
   decision before implementation. Apply the same proportionate completeness
   check to concise main-context plans. Routine coding choices consistent with
   the settled plan do not need another approval.
5. If asked only for PLAN, deliver the plan and stop before editing or dispatching
   an IMPLEMENTER. Otherwise, after the applicable path above, dispatch IMPLEMENTER
   automatically using the native routing contract. Final human approval follows
   independent REVIEW.

Keep original requirements distinguishable from authorized changes. A note
written after implementation must not silently replace the original requirement.

## Skill selection

Select by change and risk, not keyword matching. Read only applicable skills;
record their names and purpose without copying their instructions.

| Change | Existing references |
| --- | --- |
| Flutter business logic/data/state | [Architecture](../../.agents/skills/flutter-apply-architecture-best-practices/SKILL.md), [analysis](../../.agents/skills/dart-run-static-analysis/SKILL.md), [unit tests](../../.agents/skills/dart-add-unit-test/SKILL.md). |
| Mobile UI | If `.agents/skills/flutter-ui-ux/SKILL.md` exists, use it; also select installed [responsive layout](../../.agents/skills/flutter-build-responsive-layout/SKILL.md), [layout fixes](../../.agents/skills/flutter-fix-layout-issues/SKILL.md), and [widget tests](../../.agents/skills/flutter-add-widget-test/SKILL.md) as relevant. Use [liquid glass](../../.agents/skills/liquid-glass-widgets/SKILL.md) when implementing those components. |
| UX and interface copy | If `.agents/skills/principles-ux-ui/SKILL.md` exists, use it as relevant; use [UX writing](../../.agents/skills/ux-writing/SKILL.md) for interface copy. |
| Flutter routing, localization, JSON, or HTTP | Select the corresponding installed [routing](../../.agents/skills/flutter-setup-declarative-routing/SKILL.md), [localization](../../.agents/skills/flutter-setup-localization/SKILL.md), [JSON serialization](../../.agents/skills/flutter-implement-json-serialization/SKILL.md), or [HTTP](../../.agents/skills/flutter-use-http-package/SKILL.md) skill. |
| Prompt design | Use [prompt engineering](../../.agents/skills/ai-prompt-engineering-best-practices/SKILL.md); follow the app's existing contracts and tests. |

Reuse `flutter_test` and the project's fakes; skill examples do not require
installing Mockito, another runner, or an MCP.
Do not add subagents merely because a skill suggests it; use only assigned roles
absent a bounded, authorized need.

## IMPLEMENT

- IMPLEMENTER works only in the authorized scope while it is the sole active
  writer. It returns the factual report required by [Native routing and roles](#native-routing-and-roles).
- The IMPLEMENTER may resolve local coding choices that fit the settled plan,
  contracts, and project conventions. Stop affected work and report to the main
  context if the plan is incorrect or incomplete, conflicts with requirements or
  repository state, or implementation exposes a new architectural, public
  contract, persistence, privacy, security, dependency, or scope decision. Also
  report required validation failures whose cause is unexplained. The main
  context owns those decisions: return the affected part to PLAN before dependent
  work, or issue a corrected handoff; replace the writer when its model, effort,
  or task boundary must change.
- Follow the scope and [existing conventions](../../README.md#development-guidelines).
  Reuse components, contracts, failures, and use cases; avoid unrelated changes.
- Add tests that protect behavior, not tests that merely repeat the implementation.
  Run targeted tests during development.
- When models/providers or ARB files change, use the
  [documented codegen](../../README.md#getting-started):
  `dart run build_runner build` or `flutter gen-l10n`, respectively. Review
  generated files alongside their sources; do not edit generated files manually.
- Record deviations and decisions. If product requirements, quotas, consent, or
  privacy change, return to PLAN for the affected part.
- When resuming, read the requirement, decisions, and latest status first;
  compare them with Git before continuing.
- After completing all current implementation and validation responsibilities,
  and immediately before handing completion to the ORCHESTRATOR, perform a
  comprehensive reviewer-style self-review of everything changed and done.
  Compare the original requirement and authorized changes, final plan, complete
  final diff including new files, relevant surrounding code and contracts,
  acceptance criteria, validation evidence, authorized scope, and workflow
  consistency. Trace each invariant across relevant callers, consumers and
  semantic writers, including unchanged surfaces, and their transitive effects.
  Review like an owner, prioritizing correctness, security,
  behavior regressions, and missing tests; do not create correction work for
  style-only observations unless they conceal a real issue. Correct every real
  in-scope defect found and rerun affected checks. Broaden checks only when the
  new correction, a failure, or an unresolved concern justifies it. Repeat the
  review as needed until no known in-scope issue remains, without a numeric
  correction cap. If missing authority, a genuine blocker, or a stalled external
  gate prevents meaningful progress, report it honestly; do not busy-loop an
  unchanged failure or claim completion.
  Return the review coverage, findings and fixes, rerun commands and results,
  and remaining limitations in the factual handoff. Do not expose private
  chain-of-thought; report conclusions, evidence, checks, and concise rationale
  only.

## VALIDATE

From the repository root, select explicit profiles; profiles can be combined:

```sh
./scripts/check.sh docs
./scripts/check.sh flutter
./scripts/check.sh functions rules hosting
./scripts/check.sh --base <task-base-commit> flutter functions
./scripts/check.sh all
```

The default base is `HEAD`: tracked checks compare net working tree changes
against that base; they do not separately validate the index (staged version).
For already committed work, specify a base before the task. Flutter formatting
also includes new, non-ignored Dart files. The script checks the entire current
checkout; it does not filter out the user's existing changes by authorship.

| Profile | Commands / when it applies |
| --- | --- |
| Every profile | `git diff --check` against the base and `bash -n scripts/check.sh`. Git excludes untracked files from that diff: review them explicitly during REVIEW. |
| `docs` | Common checks only; manually review documentation links, commands, and consistency. |
| `flutter` | Non-writing format check of changed/new Dart files, `flutter analyze --no-pub`, `flutter test --no-pub`. For Flutter code/tests or Dart dependencies/configuration. |
| `functions` | Lint and `npm --prefix functions test`; the test command already compiles TypeScript. For backend code and its tests/dependencies. |
| `rules` | `npm --prefix functions run test:rules`, using the explicit test project already configured. For rules, authorization, transactions, quotas, or persistence; complements `functions` for relevant backend changes. |
| `hosting` | `node --test test/hosting/*.mjs`. For Hosting, headers, or profile contracts. Host web tests under Functions also require `functions`. |
| `all` | All profiles above; excludes native validation, codegen, and complete functional acceptance. |

Functions/rules profiles require Node 24, matching the
[manifest](../../functions/package.json) and [`.node-version`](../../.node-version).
The file declares the version; it does not switch the active Node runtime. Use a
compatible installed environment. If dependencies/tools are missing, report the
blocker and refer to the [existing setup](../../README.md#getting-started); the
script does not install them. Rules tests need mutually compatible Firebase CLI
and Java versions; the script does not use `npx @latest`.
Existing suites may generate build artifacts, caches, and logs, but the script
does not format sources, regenerate code, or deploy.

Do not use the production-connected app, seed helpers, real AI APIs, or user
accounts to substitute for blocked tests. Tests that write data use emulators
and synthetic fixtures. Do not read `.env`, signing credentials, or secret values.

For native changes, add applicable validations already documented for
[smartwatch](../smartwatch-architecture.md#validación-local),
[Wallet](../wallet-passes-setup.md), or [Host Mode](../host-mode-deployment.md).
`flutter test` does not replace a physical-device smoke test required by acceptance.
For UI changes, check affected states/languages/platforms and capture evidence
when useful. Do not routinely run native builds for documentation changes.

Record the validation evidence defined in the native handoff contract above,
including date, scoped manifest, checkout inventory/classification and exact validated state. The ORCHESTRATOR must audit the
reported command, result, scope, and state identifier against the checkout.
For each criterion, record the named test/file/scenario, trigger and assertion,
actual command and filter, execution result and tested state; when automation is
infeasible, give a justified manual observation and expected state. Totals, hashes,
nonexistent or filtered-out/skipped tests, and fakes that omit the needed boundary
cannot demonstrate that contract. The ORCHESTRATOR audits test existence and
actual execution as well as whether the evidence exercises the boundary.
This read-only comparison of diffs or file hashes, evidence, and current state
is mandatory and is not a duplicate test run. After that audit, do not
automatically rerun a required gate already demonstrated passing on the exact
unchanged state.

Rerun the affected gate when its scoped state/input identity does not match or relevant
files changed; evidence is missing, ambiguous, or unverifiable; a gate was
skipped or used the wrong command, profile, toolchain, or scope; the prior
result failed; or a review finding, unresolved concern, flaky or nondeterministic
behavior, or risk-specific plan requires fresh or independent evidence. When
only part of validation is affected, rerun only those checks; broaden or run the
full suite only when dependencies or risk justify it, and record why the rerun
was required. Document pre-existing failures without fixing them outside scope
or presenting them as passed. Do not disable checks or tests to obtain a passing
result.

## REVIEW and human approval

The main context marks the task **ready for REVIEW** only after it verifies the
IMPLEMENTER report, including the required pre-handoff self-review evidence, and
required validation. The self-review does not replace, weaken, or count as this
fresh independent REVIEWER phase. The main then freezes the submitted state and
automatically spawns a fresh REVIEWER using the native routing contract. It does
not forward implementation reasoning or transcripts. Give REVIEWER the same
checkout and the following factual handoff:

- Original requirement/spec.
- Authorized scope changes.
- Final plan.
- Final task diff, including untracked files and distinguishing pre-existing changes.
- Validation results.
- Limitations or pending validations.

Use the compact reference-based handoff contract above, including inaccessible
chat requirements/decisions inline. Identify base, baseline, task files/hunks,
manifest, inventory/classification, tested state and evidence. Before and after
review and before accepting the verdict, compare the scoped state and discover
outside changes with the inventory. Apply the relevance rules above: unrelated
changes preserve review; relevant changes invalidate it and require affected
validation plus fresh REVIEW; unresolved relevance remains pending. Preserve
others' changes. The review freeze covers task files and relevant dependencies,
while writers of proven unrelated work may continue.

Instruct REVIEWER explicitly to work read-only: it must not edit files, the spec,
or caches. If it needs checks that generate files or caches, it requests them
from IMPLEMENTER through the main context. The native API cannot assign a separate
sandbox, so the inherited shared permissions are a procedural restriction only;
they do not provide hard read-only enforcement or secret isolation. Claude's
`Agent` tool offers `isolation: "worktree"`, but a worktree is created from a
commit and would not contain the uncommitted working-tree state this harness
reviews, so the read-only rule stays procedural in every environment.

Review the entire authorized review surface before issuing a verdict: compare
the original requirement and authorized changes against the final plan,
acceptance criteria, final diff, and relevant surrounding contracts. Examine
every task file and new file, including staged and unstaged changes, while
distinguishing pre-existing work, and evaluate every acceptance criterion. Edit
scope is not review scope: trace relevant callers, consumers, semantic writers
and transitive effects in unchanged files as well. Every fresh round reviews the
whole task and its relevant contracts, not only the latest delta or old findings.
Do not stop after the first blocker; consolidate all findings the REVIEWER can
substantiate in that review. If repository state, evidence, or permissions
prevent complete coverage, identify the coverage gaps and return `BLOCKED`
instead of inventing assurance. This completeness requirement does not require
rerunning every test; use the supplied evidence and request only checks needed
to resolve a material gap through the read-only protocol above.

Evaluate only the original requirement, authorized changes, final plan,
acceptance criteria, and relevant surrounding contracts. Do not invent
requirements, demand out-of-scope cleanup or refactors, or block on subjective
style preferences unless they demonstrate a concrete contract violation,
regression, risk, or maintainability defect that materially affects the
authorized work. A pre-existing issue outside scope may be reported only when
directly relevant and clearly labeled; it is not a blocker unless the task
worsens it or acceptance depends on it. Within that scope, assess omitted
requirements, bugs/regressions, architecture boundaries, skill usage, error
handling, concurrency, security/sensitive data, missing tests, unnecessary
code, and scope violations. Passing tests do not prove all of these properties.

Map each criterion to code and evidence. Preserve a durable compact report with
finding IDs, trigger, location, impact, evidence, expected correction, disposition
and literal verdict. Copy or sufficiently summarize inaccessible chat or temporary
reports before continuation; a hash alone is not a report.
Return prioritized, concrete findings;
for each blocker include location, triggering condition, impact, evidence, and
expected correction. State what remains unproven and which state was reviewed.
Finish with exactly one verdict:

| Verdict | Condition |
| --- | --- |
| `PASS` | Acceptance demonstrated, required gates passed, and no findings. |
| `PASS WITH NON-BLOCKING FINDINGS` | Same acceptance and gate conditions; only improvements that do not prevent fulfilling the contract remain. |
| `BLOCKED` | Blocking findings, unproven requirements, failed/pending required gates, or an unverifiable submitted state. |

The main context records the report and remaining issues without altering the
REVIEWER's verdict. Repeat in-scope correction → affected validation → fresh
independent REVIEW automatically, without a numeric correction cap, until
`PASS` or `PASS WITH NON-BLOCKING FINDINGS`. Either passing verdict ends the
correction loop and proceeds to final human approval; non-blocking improvements
do not trigger automatic fixes. Scope and acceptance remain unchanged unless the
user authorizes a change. Missing decisions or authority, unavailable required
tools/models, or a stalled external gate require an honest **validation/fixes
pending** report with the cause and next action. Do not retry an unchanged
external failure in a busy loop or fabricate a passing verdict.

Maintain cumulative counters in the task spec or chat: completed independent
reviews (with reviewer model and verdict) and completed independent `BLOCKED`
reviews for history and evaluation, not model routing.
The initial independent review counts. A completed `BLOCKED` report, including
one with coverage/evidence gaps, increments the blocked count; spawn failures,
interrupted reviews without a verdict, self-review, and validation attempts do
not. An invalidated verdict remains in the historical counter but cannot approve
the current state. A correction round is the in-scope fix/evidence work after a
`BLOCKED` report followed by validation and a new independent review; round names
are labels, not counters.

After each `BLOCKED` report, the ORCHESTRATOR classifies the issue as defect,
plan/contract, evidence, or external; where useful also distinguish original
residual, variant, regression, omission, or interpretation. Record the cause and
invariant, related paths and writers, why it escaped if evidenced (otherwise
unknown), and the changed verification strategy. A recurring invariant returns
the affected part to PLAN before dependent work and requires a changed strategy;
a mechanical evidence correction alone does not mandate a planner. Select the
correction worker by remaining complexity and risk, regardless of counters.
For an in-scope fix/evidence request that keeps the selected worker role, model and effort,
resume the IMPLEMENTER (`collaboration.followup_task` in Codex, `send_message` in
Antigravity, or `SendMessage` in Claude); otherwise use a fresh replacement
handoff. In Codex, use GPT-6.2 Sol at risk-calibrated
`medium`, `high`, or `xhigh` for every independent review.
Rerun affected gates, freeze the new state, and start a fresh independent REVIEWER.
Any subsequent change affecting reviewed work invalidates the previous verdict.

### Continuation when native agent capacity is exhausted

When a native agent limit prevents a required fresh IMPLEMENTER or REVIEWER,
first stop/close completed children using available native lifecycle controls.
Do not replace independent REVIEW with self-review, increase agent limits, launch
CLI subprocess orchestration, or bypass account limits. If capacity still blocks
the required phase, continue in another chat only when the user has explicitly
authorized capacity continuation (the request to continue in another chat on
reaching the limit is sufficient). That authorization covers this continuation,
not arbitrary new tasks or broader work. Without it, preserve the handoff and
report the blocked phase.

Before creating the continuation, stop all source writers and pending commands,
freeze task and relevant dependency writers, and record a durable factual handoff in the task's existing
spec or chat. Include the original requirement and authorization, authorized
scope/allowed files, settled plan and criteria, base commit, exact local checkout
and branch, pre-existing dirty baseline, task diff, scoped manifest and lightweight checkout inventory/classification
(including relevant index state, untracked files, additions/deletions and rename
sides), accessible validation commands/results and limitations, complete
finding/verdict references, cumulative review counters,
prior routing decisions, pending phase, selected role/model/effort, and the
concrete next action. Do not read secrets or user data to build this ledger.

Use an available native new-chat tool, with a fresh factual prompt rather than a
history fork. In the Codex app, call `mcp__codex_app__list_projects` to resolve the
matching project, then `mcp__codex_app__create_thread` with target type `project`,
that `projectId`, environment type `local`, and the handoff prompt. Use the same
local checkout, preserving uncommitted work; do not create a new worktree or reset
Git state. Request the project ORCHESTRATOR model/effort only where the native
tool supports them, and verify actual availability. A returned `clientThreadId`
is not a ready `threadId`; wait for native setup confirmation before treating the
destination as ready. Record source/destination IDs. The source relinquishes all
coordination and execution before the destination resumes; its only remaining
activity is read-only confirmation of transfer. Never dispatch duplicate work.
The destination acknowledges the handoff in its chat, verifies checkout, baseline,
scoped identities, inventory/classification and counters before dispatch, and resumes the pending phase without
resetting counters or repeating valid unchanged-state checks. Verify the ready
thread ID and acknowledgment through available native read/status tools; creation
alone is not confirmed continuation.

Native thread concurrency limits and account/model usage limits are different.
A new chat does not guarantee fresh capacity or a quota reset. If creation is
unavailable, fails, or destination acknowledgment/capacity cannot be confirmed,
preserve the durable handoff and report **validation/fixes pending** with the
blocked phase and next action; do not repeatedly create chats or claim the task
continued or passed. Other environments use an available authorized native
new-chat mechanism under the same contract, or report its absence.

After a verdict, the main context may record the unchanged REVIEWER report/verdict
or an actual human decision in the task spec or chat as clerical closure evidence.
That bookkeeping does not invalidate review. Apply the scoped protocol to any
other change; relevant changes to requirements, plan, implementation, validation
evidence or limitations invalidate review; revalidate and obtain a new
independent review for the changed state. Aggregate gate-only input changes
follow the gate rerun exception in the scoped protocol.

Deliver **ready for human approval** only when every criterion has evidence,
required gates pass, generated files match their sources, scope is respected,
and REVIEWER issued `PASS` or `PASS WITH NON-BLOCKING FINDINGS` for that state.
Human approval always follows REVIEW and considers remaining findings. If something
is missing, report **validation/fixes pending** with the cause and concrete next step.
Follow the [README's PR rules](../../README.md#pull-request-rules) for the summary.
Code approval does not automatically authorize deployment, production data changes,
real notifications, secrets/signing, publishing, or merging. Do not perform these
actions without explicit human authorization covering them; do not ask again when
that authorization already exists.

## Design references

The optional [harness evaluation reference](harness-evaluation.md) describes
conditional walkthroughs and metrics; it is not a routine benchmark or efficacy claim.

These sources inform the design. Native routing, sequential roles, and the role
effort policy are project decisions; no effort is an official blanket requirement
or a guarantee of equivalent results or savings.

- [OpenAI: Harness engineering, February 11, 2026](https://openai.com/index/harness-engineering/): a short entry point and versioned knowledge.
- [OpenAI: Rethinking skills and prompts for GPT-6 Astra, September 11, 2026](https://developers.openai.com/blog/rethinking-skills-and-prompts-for-gpt-6-astra): keep instructions concise and contextual, with clear decision boundaries and completion criteria.
- [Anthropic: Harness design, March 24, 2026](https://www.anthropic.com/engineering/harness-design-long-running-apps): evaluates three agents for long-running work; this project uses a separate context with a factual handoff.
- [OpenAI: Running Codex safely, May 8, 2026](https://openai.com/index/running-codex-safely/): routine actions within boundaries and authorization for higher-risk operations.
- [OpenAI: Reasoning effort](https://developers.openai.com/api/docs/guides/reasoning#reasoning-effort): effort selection and adaptive reasoning behavior.
- [OpenAI: Subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents): AGENTS-guided native delegation, explicit model and effort, compact context summaries, higher aggregate token use for multiagent work, and inherited sandbox/live overrides.
- [OpenAI: Codex CLI reference](https://learn.chatgpt.com/docs/cli/reference): native new/fork conversation controls; the capacity continuation contract above is project policy and does not guarantee a quota reset.
- [OpenAI: Git worktrees](https://learn.chatgpt.com/docs/environments/git-worktrees): isolated checkouts; the current dirty-state preservation policy is a project decision.
- [OpenAI: Code changes review](https://learn.chatgpt.com/docs/security/plugin/code-changes): changed source and supporting code; this project defines its scoped integrity and risk policy, not an official blanket full-audit or effort recommendation.
