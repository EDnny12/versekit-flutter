# Agentic & Conversational UX

Load for any surface where a model **generates, suggests, infers, decides, or acts**:
assistants, chat, recommendations, autofill, summarization, autonomous background
actions.

Deterministic UX principles still apply. This file covers what they do **not** cover.

**Contents** — 1. The determinism shift · 2. The five obligations (capability,
provenance, custody, reversibility, confidence) · 3. The agency ladder · 4.
Non-deterministic feedback · 5. Ambiguity and repair · 6. Context preservation ·
7. GUI ↔ conversational handover · 8. Trust calibration · 9. Inference ethics ·
10. Failure taxonomy · 11. Anti-patterns · 12. Checklist

---

## 1. The determinism shift

| | Deterministic UI | Generative / agentic UI |
|---|---|---|
| Same input | Same output | Varying output |
| Mental model | Learnable by repetition | Learned as a *distribution*, not a rule |
| Correctness | Binary | Graded; plausible-but-wrong is the default failure |
| Feedback | States what happened | Must also state *how sure*, *from what*, and *what it did* |
| Trust | Earned once, holds | Continuously re-negotiated after every output |
| Error | System failed | Output may be fluent, confident, and wrong |

**Consequence:** you cannot promise a result; you can only characterize a range and
make correction cheap. Design the correction path with the same care as the happy path —
it will be used far more often than in deterministic features.

---

## 2. The five obligations

Every agentic surface must answer all five *in the interface*, not in documentation.

### Capability — "What can it do, and what can't it?"
Scope must be legible before first use and recoverable at any point. Users form wildly
inaccurate capability models from a text input and a friendly name. An empty prompt box
is the worst possible capability signifier: it implies unlimited competence.
*Design:* concrete example prompts or entry actions over abstract descriptions; state
limits plainly where they will be hit; never imply abilities the system lacks.

### Provenance — "Where did this come from?"
Users must distinguish, at a glance:
`user-authored` · `user-confirmed` · `system-inferred` · `system-generated` ·
`imported/third-party`.
This is a structural requirement of the information architecture, not a badge. A
generated suggestion sitting in the same visual container as user-entered data is a
trust defect.

### Custody — "What was saved, where, and who agreed?"
State what persists, at the moment it persists. Distinguish *shown to you now* from
*stored about you*. No silent persistence of anything derived from behavior.
**Never persist an inference the user did not explicitly confirm.**

### Reversibility — "How do I undo, edit, or delete this?"
Every generated or inferred item is editable and removable, individually. Learning must
be reviewable as a list — not just correctable in aggregate. "Reset everything" is not
a reversibility mechanism.

### Confidence — "What is uncertain here?"
Communicate uncertainty honestly and proportionally.
Two failure modes, both harmful: **false certainty** (fluent output presented as fact)
and **hedge spam** (so many caveats the output is useless and users stop reading them).
Signal uncertainty where the user's next action depends on it, and stay silent where it
does not. Never fabricate an explanation for why the model produced something.

---

## 3. The agency ladder

Match autonomy to consequence. Level must be **proportional to reversibility × impact**.

| Level | Behavior | Appropriate when |
|---|---|---|
| **1 — Suggest** | Proposes; user does everything | Low confidence, high consequence, or subjective |
| **2 — Draft for approval** | Prepares; user reviews and commits | Output is substantial but must be owned by the user |
| **3 — Act with confirmation** | Proposes to act; single explicit approval | Reversible, moderate consequence |
| **4 — Act and notify** | Acts; tells the user clearly; offers undo | Reversible, low consequence, high frequency |
| **5 — Act silently** | Acts with no notification | Trivial, fully reversible, and expected |

**Hard rules**
- Irreversible or externally visible actions (sending, sharing, purchasing, publishing,
  deleting, inviting) never exceed **Level 3**.
- Anything at Level 4+ must produce a durable, reviewable record of what was done.
- Level must not silently escalate as confidence rises. Escalation is a user-visible
  setting or an explicit user grant.
- The user can always drop the level down. Autonomy is delegated, never assumed.

---

## 4. Non-deterministic feedback

**Streaming output is a state, not a transition.** While generating, the interface must
answer: is it still working · can I stop · is that all · can I use what is already here.
Text appearing progressively without a completion signal leaves users unable to tell
"done" from "stalled."

**Latency (R6 applies).** Generative operations can be long or unpredictable. Explain
ongoing work; show named phases only when they reflect actual system state. Do not invent
phases or percentages. Offer stopping generation when supported, distinguishing it from
canceling an external operation or reversing a committed action. For long jobs, support
leaving/resuming when feasible; notifications depend on product need and user preferences.

**Regeneration must be non-destructive.** Never discard a prior output to produce a new
one without the user's consent. Users frequently prefer the earlier version. Keep it
retrievable.

**Variability must not look like a bug.** If a repeated request yields different output,
the interface should make it clear that variation is expected — otherwise users read it
as instability and lose trust in the whole feature.

**Partial success is a first-class state.** "Completed 3 of 5" is a real outcome and
needs its own design. Do not collapse it into success or into error.

---

## 5. Ambiguity and repair

When user intent is under-specified:

1. **Prefer one targeted clarifying question over a confident wrong answer.** One.
   Interrogation is worse than a wrong guess the user can correct.
2. **Prefer offering 2–3 concrete interpretations over an open-ended question.**
   Recognition over recall applies to conversation too. "Did you mean X or Y?" beats
   "Can you tell me more?"
3. **Prefer acting on the most likely interpretation while making it correctable**,
   when the action is cheap and reversible. State the assumption made.
4. **Never silently narrow the request** and present partial work as complete.

**Repair strategies**, in order of preference: offer alternatives → narrow with a
constrained choice → show an example of a workable request → fall back to the graphical
UI. Repeating the same failure message is not a repair strategy; after two failed
attempts, change modality.

---

## 6. Context preservation

**The user must never restate what they have already told the system in this flow.**
This is the most common and most damaging failure in conversational interfaces.

- Context the system is holding must be **visible** and **removable** — not implicit.
- Entering the assistant from a screen carries that screen's context automatically.
- Context that expires must say so before the user relies on it.
- Correcting a fact must actually update it, not stack a contradiction on top.
- When the system uses prior information, say which information it used. Invisible
  personalization reads as surveillance.

---

## 7. Handover between graphical and conversational UI

The two surfaces are one product, not two.

- **Conversation is never the only path to an essential action.** A user who cannot or
  will not type must still complete every core task.
- **State changes made conversationally appear immediately in the GUI**, in the place
  the user would look for them. A preference set in chat that does not appear in
  settings is a trust break.
- **Entering chat from a screen carries that screen's object and intent.** The user
  should not re-identify what they were looking at.
- **Leaving chat lands somewhere coherent** — ideally the screen showing the result of
  what just happened, not a generic home.
- **The assistant's suggestions should route into real UI** where real UI is better.
  A structured picker beats parsing a date from prose.

---

## 8. Trust calibration

The goal is **calibrated** trust — the user relies on the system exactly as much as it
deserves. Both directions fail:

**Over-trust / automation bias.** Users accept fluent output without verification,
including in domains where they have expertise. Worse when the system is usually right,
because vigilance decays.
*Counter-design:* keep the user's verification cheap (show the source or the reasoning
input); require an explicit act for consequential commitments; never let a review step
degenerate into a rubber stamp with a pre-checked box.

**Under-trust.** After one visible failure, users abandon the feature entirely.
*Counter-design:* recover gracefully and visibly; make the correction improve the next
result and *say so*; never fail silently.

**Trust is built by accurate self-representation, not by confidence.** A system that
says "I'm not sure about this one" and is right to be unsure earns more durable trust
than one that is always assertive.

---

## 9. Inference ethics

Policy for any system that builds a profile or memory of the user:

- Nothing is learned from observation alone; only from **explicitly confirmed** answers.
- The user can **review and delete** everything the system has learned, item by item.
- Every question asked must plausibly improve a decision the user cares about. Do not
  ask because time has passed, or to fill a profile-completion meter.
- Do not collect sensitive or unnecessary information because it is technically available.
- Learning is always **visible and comprehensible** in the user's terms — never an opaque
  score or embedding described as "personalization."
- Evidence of interest is not evidence of fact. Distinguish "you looked at this" from
  "you saved this" from "you want this" from "this is true about you."
- Explicit user constraints (dislikes, restrictions, exclusions) **outrank** every
  inference, permanently.

---

## 10. Failure taxonomy

Each of these needs a designed state. None may fall back to a generic error.

| Failure | User needs | Never do |
|---|---|---|
| **Empty / no result** | Why, and what to try instead | "No results." |
| **Refusal / out of scope** | What it won't do and what to do instead | Blame the user; pretend it's a technical error |
| **Plausible but wrong** | A cheap way to notice and correct | Present with the same confidence as a correct result |
| **Timeout** | Whether work was lost; how to resume | Discard the user's input |
| **Partial** | What succeeded, what didn't, what to do | Collapse into "failed" |
| **Rate limit / quota** | When it resets; what still works | Dead end |
| **Off-topic drift** | A route back to the task | Continue confidently off-task |

The most dangerous failure is **fluent and wrong**, because it produces no error state
at all. Design for detection — proximity to source data, easy comparison, easy edit —
not just for recovery.

---

## 11. Anti-patterns

- **The blank prompt.** An empty input with no capability signal. Users guess, fail, and
  conclude the feature is useless.
- **Chat as an escape hatch** for information architecture that was never designed.
- **Anthropomorphic overclaiming** — implying memory, understanding, feeling, or
  judgment the system does not have. It sets expectations that will be violated.
- **Confidence theater** — percentages, meters, or star ratings not grounded in a real
  calibrated signal.
- **Silent learning** — persisting behavioral inferences without confirmation.
- **Undo-less autonomy** — Level 4/5 actions with no record and no reversal.
- **Sparkle-washing** — signaling AI with glow, gradients, and sparkle icons instead of
  communicating what the feature does for the user. (See SKILL.md → Anti-patterns.)
- **Interrogation onboarding** — extracting profile data through conversation because
  a form would look tedious. The tedium is the same; the form is at least skimmable.

---

## 12. Checklist

- [ ] Capability is legible before first use; limits stated where they'll be hit.
- [ ] Provenance is structurally distinguishable: authored / confirmed / inferred / generated.
- [ ] Custody is stated at the moment of persistence; nothing inferred is saved unconfirmed.
- [ ] Every generated or learned item is individually reviewable, editable, deletable.
- [ ] Uncertainty is honest — no false certainty, no hedge spam, no fabricated reasoning.
- [ ] Agency level matches reversibility × consequence; irreversible actions ≤ Level 3.
- [ ] Streaming state answers: working / stoppable / complete / usable-now.
- [ ] Truthful progress and clear stop/cancel semantics; leave/resume support when feasible (R6).
- [ ] Regeneration preserves the prior output.
- [ ] Partial success has its own designed state.
- [ ] Ambiguity resolved by one targeted question or 2–3 concrete options — not interrogation.
- [ ] Context is visible, removable, and never re-requested within a flow.
- [ ] No essential task requires the conversational path.
- [ ] Conversational state changes are reflected in the GUI where users look for them.
- [ ] Every failure mode in §10 has a designed state.
- [ ] User constraints outrank all inferences.
