# Multiverse: Claude Code instructions

Follow the [engineering workflow](docs/engineering/workflow.md):
**Requirement/spec → PLAN → IMPLEMENT → VALIDATE → REVIEW → final human approval**.

## Role & Model Configuration (Claude Environment)
- **ORCHESTRATOR + PLANNER**: `Claude Opus 5` (`high` reasoning)
- **IMPLEMENTER**: `Claude Sonnet` (`high` reasoning)
- **REVIEWER**: `Claude Opus 5` (`high` reasoning)

`high` states intended reasoning depth, not a parameter passed with the dispatch:
Claude Code has no per-dispatch effort field. The main context's model is a
developer selection made in the session (the `/model` command), not a value
read from a versioned file — unlike Codex, there is no `.codex/config.toml`
counterpart here. If the active main model differs from the table above, or a
listed model is unavailable, report that fact instead of claiming the dispatch
used it.

## Native dispatch
- Dispatch with `Agent(description=..., prompt="ROLE: ...", subagent_type="general-purpose", model="sonnet" | "opus")`. Every call starts a child with no memory of prior runs, so a fresh context is structural, not an option requested per call.
- Resume an existing child with `SendMessage(to: "<agent name or id>", message: ...)`. It cannot change that child's model.
- See [workflow.md](docs/engineering/workflow.md#native-subagent-dispatch-per-environment) for the full contract, the other environments, and when a file-writing-free `subagent_type` is the better REVIEWER choice.

## Working Agreements & Sources
- Follow [AGENTS.md](AGENTS.md) for all architectural rules, boundaries, and working agreements.
- Only one implementation writer is active at a time; the fresh REVIEWER runs read-only after IMPLEMENT, with task and relevant dependency writers frozen; proven unrelated writers may continue under the workflow's scoped manifest and inventory/classification protocol.
- For an authorized change request, record the plan and acceptance criteria, resolve only genuine blocking decisions with the user, and proceed automatically to the first IMPLEMENTER dispatch. PLAN-only requests still stop after planning. Final human approval remains distinct and follows independent REVIEW.
- Use compact factual handoffs through accessible requirement/plan/evidence references and the shared workflow, with inaccessible chat decisions inline. Preserve the current dirty baseline; prefer suitable worktrees for new concurrent tasks. Relevant state changes require affected validation and fresh REVIEW; proven unrelated changes preserve evidence/verdicts, and unresolved relevance remains pending.
- A child dispatched with an explicit `ROLE` never recursively dispatches its own subagents.
- PLAN-only or informational requests stop after the plan; do not dispatch an IMPLEMENTER or REVIEWER for them.
- Use [scripts/check.sh](scripts/check.sh) with the profiles selected in PLAN. Skipped or blocked checks do not count as passed.
- Immediately before handoff, the IMPLEMENTER performs the comprehensive reviewer-style self-review defined in the workflow, fixes real in-scope issues, reruns affected checks, and reports its evidence and limitations. This remains distinct from the fresh, read-only independent REVIEWER phase.
- Repeat in-scope corrections, validation, and fresh independent REVIEW without a numeric correction cap until `PASS` or `PASS WITH NON-BLOCKING FINDINGS`; then stop corrections and proceed to final human approval. Genuine blockers remain pending. Codex selects each correction worker by remaining complexity and risk; Claude retains the models above.
- Preserve cumulative review counters and factual state when user-authorized native capacity continuation moves the task to another chat; follow the [continuation contract](docs/engineering/workflow.md#continuation-when-native-agent-capacity-is-exhausted), including stopping source execution and verifying destination acknowledgment. Do not assume a new chat resets quota or invent unavailable native controls.
- Finish with evidence and the workflow status: **ready for REVIEW**, **ready for human approval**, or **validation/fixes pending**.
