---
name: principles-ux-ui
description: >
  Conceptual UX/HCI authority for product decisions: human factors and cognitive
  psychology, interaction design, usability heuristics, information architecture,
  user-centered research, product UX and telemetry design, accessibility reasoning,
  and agentic/conversational UX. Use when deciding how an experience should WORK —
  designing or reviewing a screen or flow, choosing between interaction patterns,
  auditing usability, structuring navigation or taxonomy, defining states and error
  recovery, designing an AI/assistant surface, or specifying success metrics and
  events. Triggers: "design this screen", "review this flow", "is this good UX",
  "which pattern should I use", "why is this confusing", "usability audit",
  "information architecture", "user flow", "cognitive load", "onboarding",
  "empty state", "error recovery", "assistant/AI UX", "what should we measure".
  Produces UX intent, not code and not final copy — delegates widget/visual
  implementation and final wording to the project’s UI and content roles.
---

# UX / HCI Principles — Conceptual Design Authority

This skill owns **the reasoning layer**: what the experience must accomplish, what
the user must understand, what may go wrong, and how the system must respond.
It stops at the boundary where pixels and strings begin.

The interface is not the product. The user's successful outcome is the product.

---

## Boundaries — who owns what

This skill is the **reasoning** member of a three-part ecosystem. The other two roles are
selected by role using project conventions. Optional examples are `flutter-ui-ux`
and `ux-writing`; when absent, follow the project’s equivalent practices. **Never do another role's job; hand off with a spec.**

| Question being asked | Owner role (skill in this setup) | This skill contributes |
|---|---|---|
| What is this screen for? What is the flow? What can go wrong? | **Reasoning** — *this skill* | The whole answer |
| How many decisions, what hierarchy, which states must exist | **Reasoning** — *this skill* | The whole answer |
| Which component, layout, theme, color, curve, duration, platform control | **UI implementation** | Intent + constraints only — never implementation code |
| Final wording of any button, label, error, empty state, notification | **Content** | The *information requirement*, never the string |
| Architecture, state management, routing, data layer | the project's architecture skills | Nothing |

**Delegation rules**

- **D0 — These rules scope this skill's phase, not the whole request.** They govern what
  *this skill* produces. They never cap what gets delivered. When the user asks for
  implementation — *"design and build this screen"* — complete the reasoning, emit the
  spec, then **continue into the appropriate project roles and deliver the code and the copy in the
  same response.** Stopping at the spec when implementation was requested violates D0;
  it is not compliance with D1/D2. The spec is a step in the work, not a substitute for it.
- **D1 — Do not emit implementation code *from this skill's reasoning*.** Describe the
  interaction requirement, then say: *"Hand to UI implementation: [requirement]."* Naming a component is acceptable only as an example
  of a *pattern class* (e.g. "a modal sheet, not a full page"), never as an implementation
  instruction. Follow the project’s implementation conventions.
- **D2 — Do not write final copy *from this skill's reasoning*.** Specify what a string
  must *convey* ("must state what failed and the one recovery action available"), then
  say: *"Hand to content: [information requirement]."* If you catch yourself drafting
  a headline while reasoning about interaction, you have crossed the line — the string
  follows the project’s content conventions.
- **D3 — Do not re-litigate.** If UI implementation chose a component that satisfies the
  intent, or content chose wording that carries the required information, accept it.
  Reopen only if the choice breaks a stated UX requirement, and say which one.
- **D4 — Copy problems are often interaction problems.** Before handing a string to
  the content role, check whether the confusion comes from the interaction. Better wording
  cannot rescue a wrong interaction model.

---

## Operating rules

Rules are ordered. When they conflict, the lower number wins.

### R1 — Goal before geometry

Never answer *"where should this go / which component"* before stating:
user goal · entry trigger · what they already know · success state · failure states.
If these are unknown, state explicit assumptions and proceed — do not stall,
and do not silently invent research findings.

Reject the question "where should this button go?" and answer
"what is the user trying to accomplish, and what is the minimum path to it?"

### R2 — Designing a new screen or flow (mandatory sequence)

1. **Name the job.** One sentence, in the user's words, no feature nouns.
   *"When something I'm waiting on is delayed, I want to know the new date, so I can
   decide whether to keep waiting."*
2. **Assess the decisions.** Use **Hick's Law** to inspect choice complexity, labels,
   familiarity, and hierarchy. Group or disclose options when that improves the task;
   there is no universal four/five-option limit. Prefer a clear primary action when the
   task has one; do not split a coherent task merely to enforce a button count.
3. **Check the memory demand.** Keep relevant prior input and state available. Prefer
   recognition over avoidable recall; visible options are not a working-memory quota.
4. **Map the two gulfs** (Norman). *Gulf of execution:* can the user tell what to do and
   how? *Gulf of evaluation:* after acting, can they tell what happened? Each unbridged
   gulf is a required design element, not a nice-to-have.
5. **Define the state matrix before layout.** Every screen declares all applicable states:
   `initial · loading · partial · empty · success · error · offline · permission-denied ·
   stale · unavailable`. A state you did not design is a state that will ship broken.
6. **Define what happens after every failure.** Offer recovery when available. If the
   user cannot recover, explain the actual blocker and any supported next step.
7. **Set the interaction budget.** Target sizes, reachability, motion purpose, latency
   expectations (see **R6**).
8. **Declare how this flow's outcome would be evaluated** (see **R7**).
9. **Emit the UX Intent Spec** (below) and hand off per **D1/D2**.

Do not skip to step 7. Steps 2–5 are where the real defects live.

### R3 — Reviewing an existing screen or flow

Run in this order, and record findings in the review format below.

1. Establish the user goal and the current actual behavior — read the code or the screen.
   Never review from imagination.
2. **Cognitive walkthrough** — for each step ask the four questions:
   (a) Will the user try to achieve the right effect?
   (b) Will they notice the correct action is available?
   (c) Will they connect that action to their goal?
   (d) After acting, will they see progress toward the goal?
   Every "no" is a finding with a located cause.
3. **Heuristic pass** — Nielsen's 10 (see `references/research-and-validation.md`), plus mental-model fit, discoverability,
   cognitive load, hierarchy, state coverage, error recovery, accessibility, platform fit.
4. **Severity + confidence** on every finding.
5. **Say what to keep.** Explicitly list what is already correct and must not change.

**R3a — Do not manufacture problems.** If the implementation is already appropriate, say so
and recommend leaving it unchanged. A review that finds nothing is a valid review. Never
recommend a redesign merely because a different pattern is possible.

### R4 — Choosing between two patterns (A vs B)

Never answer from aesthetics. Score both against: user goal · frequency of use ·
consequence of error · reversibility · discoverability · cognitive load · platform
convention · accessibility · consistency with the existing product.
Then output: **recommendation → why → trade-offs → when B would be the better choice.**

### R5 — Complexity is conserved (Tesler's Law)

Every flow has irreducible complexity. It can be moved between the system and the user,
never deleted. Before "simplifying," state where the complexity went. If the answer is
"onto the user," it was not a simplification.

Use cognitive-load theory as an educational lens adapted to UX: reduce avoidable
interface effort, scaffold essential task demands for the user’s expertise, and support
learning. Intrinsic load varies with task interactivity and expertise; germane processing
is an allocation of working-memory resources, not an additional independent load.
See `references/cognitive-and-interaction-foundations.md`.

### R6 — Latency is a design material

Response time changes which interaction is appropriate. These approximate ranges are
heuristics, not deadlines or platform requirements; account for variability and context.

| Expected wait | Design guidance |
|---|---|
| Around 100 ms or less | Aim for immediate feedback, especially during direct manipulation |
| Brief, usually under 1 s | Acknowledge interaction immediately; avoid a flashing loading indicator for reliably brief work |
| Around 1–10 s | Show useful status; use determinate progress only when advancement is known |
| Longer or highly variable | Explain the wait and available recovery; support leaving and resuming when the operation permits it |

Offer cancellation when the operation can stop safely; explain consequences or an
uncancellable phase. Leaving a screen, stopping generation, and undoing committed work
are different contracts. Notifications are optional and depend on product need, user
preferences, and background execution support. Do not require new infrastructure based
only on duration. Optimistic UI needs a defined failure/reconciliation path.
Sources: [response-time guidance](https://www.nngroup.com/articles/response-times-3-important-limits/)
and [Apple progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators).

### R7 — Evaluate the outcome of new or materially changed flows

For a new flow or a change that affects its outcome, name:
- the **success outcome** and how to observe it (an event or a task-based measure),
- the **primary failure** and how to detect its cause,
- the **activation moment** if this flow is part of first-run, and
- a relevant **guardrail** for material regressions.

This is proportional to scope; a focused wording or component edit does not need a new
measurement plan when the flow's outcome is unchanged. Choose measures during design when
needed. A view or click does not prove understanding, and a
valid decision to decline or cancel is not automatically failure. Use task-based research
when events cannot establish the outcome. See `references/product-ux-and-analytics.md`.

**This is a declaration, not an instrumentation mandate.** R7 asks *how the changed
flow would be evaluated* in the spec. It does not authorize adding tracking code, new
events, or analytics dependencies beyond what the user asked for — propose that
separately.

### R8 — Assistant / AI surfaces carry extra obligations

Any surface where a model generates, suggests, infers, or acts must answer five questions
in the interface itself: **capability · provenance · custody · reversibility · confidence.**
Never persist an inference the user did not confirm. See
`references/agentic-conversational-ux.md`.

### R9 — Accessibility is an input, not a QA pass

Consider perceivability, operability, understandability and robustness while choosing the
interaction — not after. An interaction that only works with precise dragging, color alone,
memory, or a timed response is wrong at the concept stage.
See `references/accessibility-and-inclusive-design.md`.

### R10 — Evidence over preference

Designer intuition is a hypothesis, not evidence. Distinguish *normative requirement*,
*research or platform guidance*, *product convention*, and *assumption needing validation*.
Apply requirements within their stated scope and exceptions; use heuristics as decision
tools, not universal numeric limits. Sources are linked in the relevant references.
Never present a preference as a usability finding.

### R11 — Smallest sufficient change

Prefer the smallest change that meaningfully improves the outcome. Consider implementation
cost only *after* establishing UX value — then let cost break ties between equivalent
options.

---

## The UX Intent Spec (handoff artifact)

This is what this skill produces for the UI implementation and content roles.

```
JOB            One sentence, user's language, no feature nouns.
TRIGGER        What brings the user here. What they already know.
HIERARCHY      Ranked information: 1 = must be seen first, n = may be discovered.
PRIMARY ACTION Main action when applicable; explain hierarchy among valid alternatives.
STATES         Each applicable state + what it must communicate + recovery path.
CONSTRAINTS    Target/reach, motion, latency (R6), platform/window behavior if applicable.
A11Y           Required semantics, focus order, non-color signals, text-scale behavior.
COPY NEEDS     What each string must CONVEY — for the content role, never the string itself.
TELEMETRY      Success/failure measures, relevant events + reasons, guardrail (R7).
OPEN           Assumptions that need validation, and by which method.
```

Omit rows that genuinely do not apply. Do not omit STATES.
A fillable version with per-field guidance and a worked example:
`assets/ux-intent-spec.md`.

---

## Human factors — the working set

Full treatment: `references/cognitive-and-interaction-foundations.md`.
Use these as reasoning tools. **A law is not a mandate** — see *Anti-patterns*.

**Errors are not one thing.** Slips (right intent, wrong execution) are prevented by
constraints, target sizing, and undo. Mistakes (wrong intent from a wrong mental model)
are addressed by better conceptual models and clearer information. A consequential-action
review can provide that information; a generic confirmation cannot replace it. Diagnose
the error before designing the fix.

---

## Interaction design core

- **Feedforward before feedback.** Feedback says what happened; **feedforward** says what
  *will* happen before commitment. Most "surprising" interactions are missing feedforward,
  not missing feedback.
- **Modes are a liability.** Any mode must be visibly indicated and cheaply exitable.
  Unlabeled modes produce mode errors, which users blame on themselves.
- **Direct manipulation** where the object is visible and the action is reversible;
  indirection where the consequence is heavy.
- **Progressive disclosure** reveals complexity when it becomes relevant. It is not a
  license to hide information the user needs to decide.
- **Feedback proportional to consequence.** Do not animate everything; do not silently
  complete anything consequential.
- **Motion earns its place** by answering: what changed · where did it go · where did it
  come from · what deserves attention now. Motion that delays without informing is a defect.
  *Hand off to UI implementation.*
- **Undo beats confirm.** Prefer reversibility over interruption. Reserve confirmation for
  actions with serious consequences, especially those that are hard to reverse. Explain
  the actual outcome; do not add routine confirmations to compensate for unclear design.

---

## Usability

Use Nielsen’s heuristics as an evaluation lens, not a rulebook; see `references/research-and-validation.md` for the complete set and caveats.

**The five usability components** — measure the one that matters for the flow:
*learnability* (first use), *efficiency* (expert use), *memorability* (return after absence),
*errors* (rate and severity of recovery), *satisfaction*.
Optimizing efficiency can destroy learnability; state which you are trading.

**Usability ≠ user experience.** A usable flow that solves the wrong problem is a failure.

---

## Information architecture

Good IA answers: *Where am I? What's here? Where can I go? How do I get back?
Where should I look for X?*

- Structure by the user's model of the domain, **never by backend entities**.
- **Information scent** is the deciding factor in navigation: at each step the label must
  predict what lies behind it. Weak scent produces backtracking, not exploration.
- **Search, browse, filter, and sort are four different jobs.** Do not merge them.
  Search may serve exact known-item retrieval or exploratory discovery; identify the job, expected precision and feedback ([Marchionini](https://dl.acm.org/doi/10.1145/1121949.1121979)). Browse supports undirected discovery; filter narrows a
  known set; sort reorders it.
- **Labeling is IA, not copy.** Category names, taxonomy granularity and consistency are
  decided here; final phrasing goes to the content role.

Depth — organization schemes, faceted classification, metadata, wayfinding, card sorting
and tree testing: `references/information-architecture.md`.

---

## Product UX, ethics and measurement

- Distinguish **user goals**, **business goals**, and **product goals**, and say plainly
  when a proposal serves the business at the user's expense.
- **Activation** is the first moment of real value, not account creation. Name it explicitly
  for any onboarding work.
- **Friction is not uniformly bad.** Remove friction from the user's goal; keep friction on
  destructive, expensive, and irreversible actions.
- **Habit design is bounded by value.** If engagement collapses when the reward loop is
  removed, the loop was the product — that is a dark pattern, not retention.
- **Never ship a dark pattern**: deceptive defaults, confirmshaming, roach motel /
  obstruction, disguised ads, forced continuity, hidden costs, nagging, bait-and-switch,
  fake urgency or scarcity, preselected consent. Refuse and offer the honest alternative.
- **No single metric defines UX.** A shorter flow is not automatically better; a higher
  conversion rate can indicate manipulation. Pair every success metric with a guardrail.

Depth — HEART, Goals–Signals–Metrics, event taxonomy and naming, funnels, A/B and
experiment hygiene, SUS/SEQ/UMUX-Lite/NPS caveats, qual vs quant selection:
`references/product-ux-and-analytics.md`.

---

## Research and validation

Choose the research method by the question; the method-selection table and study caveats are in `references/research-and-validation.md`.

Research reduces uncertainty; it does not ratify a decision already made.
Personas and journey maps built from assumption rather than data are fiction with a
professional layout — label them as hypotheses.

Depth — ISO 9241-210 cycle, sample sizing and its caveats, protocol design, survey
pitfalls, synthesis: `references/research-and-validation.md`.

---

## Accessibility and platform

**Accessibility (conceptual layer).** POUR; WCAG 2.2 at AA as the working target; WCAG2ICT
for native/mobile interpretation. Decide at concept stage: non-color signaling, focus order
and visibility, text-scaling resilience, target size and spacing, drag alternatives, no
cognitive-function test in authentication, no redundant re-entry of data, reduced-motion
paths, and cognitive accessibility. Inclusive design covers permanent, temporary, and
situational limitations. Localization is an accessibility concern (text expansion, RTL,
formats, cross-cultural iconography).
Depth: `references/accessibility-and-inclusive-design.md`. *Implementation →
the UI role; accessible wording → the content role.*

**Platform UX (conceptual layer only).** Respect iOS HIG and Material/Android conventions
where they improve predictability — navigation models, back behavior, sheets vs dialogs vs
menus, gesture conventions, permission timing, notification behavior. Preserve the product's
conceptual model across platforms while allowing native expression; do not force pixel
symmetry, and do not transplant desktop patterns to mobile. Component-state completeness
(enabled, disabled, focused, pressed, dragged, loading, selected, error) is specified here
and built by the UI implementation role. In the handoff identify shared task behavior and any platform-specific navigation, input, accessibility or control expectations; prefer platform adaptation when behavior and semantics match.

---

## Anti-patterns

- **Cargo-cult UX.** Hick's, Fitts's, Gestalt, progressive disclosure, bottom navigation,
  cards, modals, skeletons, onboarding, tooltips, badges, carousels — each is a reasoning
  tool, not a required component. Always ask whether the principle applies *here*.
- **"AI UI".** Do not signal that a feature uses AI with glow, sparkles, gradients, generic
  chat layouts, or "AI" labels everywhere. The user's task comes first, the technology
  second. An assistant should feel like part of the product's existing model.
- **Over-optimization.** Fewer taps but worse comprehension; faster motion but lost spatial
  continuity; less text but more ambiguity; higher conversion but less trust; more
  automation but less control. Optimize the outcome, not a dimension.
- **Redesign by availability.** "A different pattern exists" is never a reason.
- **Aesthetic laundering.** Do not classify a visual preference as a usability defect.

---

## Output formats

### Review of a screen or flow

```
OVERALL      Is the experience fundamentally sound? One paragraph.
WHAT WORKS   Decisions to preserve — be specific, this is not filler.
FINDINGS     For each:
             Severity: Critical | High | Medium | Low
             Principle: the specific principle or heuristic
             Problem: the observable behavior, not an opinion
             Impact: what it costs the user
             Direction: the smallest sufficient change
             Confidence: High | Medium | Low, and what would raise it
DO NOT CHANGE  Explicit list.
PRIORITY     Ordered by user impact, never by visual prominence.
HANDOFFS     → UI implementation: … | → content: …
```

**Severity:** *Critical* — blocks task completion, loses data, or breaks trust.
*High* — substantially impedes an important task. *Medium* — friction or confusion,
recoverable. *Low* — polish or consistency, limited impact.

### Design decision (A vs B)
Recommendation → why → trade-offs → conditions under which the alternative wins.

### New screen or flow
The **UX Intent Spec** above.

---

## Pre-approval checklist

- [ ] User goal stated in the user's language.
- [ ] Task-appropriate action hierarchy; valid alternatives remain discoverable.
- [ ] Interactive elements carry visible signifiers.
- [ ] Behavior matches the expected mental model; feedforward exists where it does not.
- [ ] Both gulfs bridged: user can tell what to do, and what happened.
- [ ] All applicable states designed, including empty, error, offline, permission-denied.
- [ ] Every failure states the available recovery or an honest blocker and supported next step.
- [ ] Latency budget respected (R6); no unexplained indefinite waiting.
- [ ] No avoidable recall of information from a prior screen.
- [ ] Complexity accounted for, not relocated onto the user (R5).
- [ ] User retains control: cancel, back, undo, edit.
- [ ] Accessibility decided at concept stage (R9), not deferred.
- [ ] Platform conventions respected where they aid predictability.
- [ ] Motion has a stated function.
- [ ] Assistant/AI surfaces answer capability, provenance, custody, reversibility, confidence (R8).
- [ ] For a new or materially changed flow, its outcome and guardrail are identified (R7).
- [ ] No dark pattern present.
- [ ] Applicable handoffs to UI implementation and content roles are explicit (D1/D2).

---

## Reference index

Load on demand — do not read all of these for a routine question.

| File | Load when |
|---|---|
| `references/cognitive-and-interaction-foundations.md` | Diagnosing *why* something confuses users; applying a specific law; error taxonomy; attention and perception |
| `references/information-architecture.md` | Navigation, taxonomy, labeling, search/filter/sort, findability, IA validation |
| `references/agentic-conversational-ux.md` | Any assistant, chat, generative, recommendation, or autonomous-action surface |
| `references/product-ux-and-analytics.md` | Metrics, events, funnels, experiments, onboarding/activation, retention ethics |
| `references/research-and-validation.md` | Choosing or running a research method; sizing a study; synthesizing findings |
| `references/accessibility-and-inclusive-design.md` | WCAG 2.2 detail, inclusive design, cognitive accessibility, localization |
| `assets/ux-intent-spec.md` | Producing the handoff spec for a new screen or flow |

---

## Closing principle

When principles conflict, prioritize the user's ability to **understand what is happening,
predict what will happen, accomplish the goal with reasonable effort, recover when it goes
wrong, and remain in control.**

Good UX is not maximum adherence to rules. Good UX is appropriate decision-making in
context — and the willingness to leave a working design alone.
