# Cognitive & Interaction Foundations

The scientific layer: why people behave as they do, and which design lever
addresses which limitation. Load when diagnosing *why* something confuses users,
when applying a specific law, or when classifying an error.

**Every entry below states how the principle is misapplied.** Misapplication is
the common failure, not ignorance.

**Contents** — 1. Norman's model of action · 2. Memory, attention, perception ·
3. Cognitive load (Sweller) · 4. The laws (Hick, Fitts, Steering, Miller, Weber, Tesler,
Zeigarnik, goal-gradient, serial position, Von Restorff, Jakob, Doherty, peak–end,
aesthetic–usability, Postel, parsimony) · 5. Gestalt · 6. Error taxonomy: slips vs
mistakes · 7. Feedforward, feedback, modes · 8. Decision making · 9. Situated cognition ·
10. Mental models

---

## 1. Norman's model of action

The single most useful diagnostic frame. Every interaction crosses two gulfs.

**Gulf of execution** — the distance between the user's intention and the actions
the system makes available. Bridged by: affordances, signifiers, constraints,
mapping, feedforward.
*Symptom when unbridged:* "I don't know what to do here" / "I didn't know I could do that."

**Gulf of evaluation** — the distance between the system's state and the user's
ability to perceive and interpret it. Bridged by: feedback, visible state,
conceptual model.
*Symptom when unbridged:* "Did that work?" / "What did it just do?" / repeated taps.

**Seven stages:** goal → plan → specify → perform → perceive → interpret → compare.
When a flow fails, locate the stage. A failure at *specify* needs a different fix
than a failure at *interpret*.

**Norman's five fundamental principles**

| Principle | Definition | Design question |
|---|---|---|
| **Affordance** | The relationship between an object's properties and what it *can* be used for | Is the action actually possible here? |
| **Signifier** | The perceivable signal that communicates the affordance | Can the user *tell* it is possible? |
| **Mapping** | The correspondence between control and effect | Does the control's arrangement mirror the outcome? |
| **Constraint** | Physical, logical, semantic, or cultural limits on possible actions | Can we make the wrong action impossible? |
| **Feedback** | Communication of the result of an action | Does the user know what happened, immediately? |

Plus the **conceptual model**: the simplified story the interface tells about how
it works. It does not have to be technically accurate — it has to be *predictive*.
A conceptual model that predicts correctly is better than one that is true.

> A technically discoverable interaction with no signifier is an undiscovered
> interaction. "The user can swipe" is not a design; "the user can tell they can
> swipe" is.

---

## 2. Memory, attention and perception

**Working memory.** Miller's "7±2" reflects memory-task findings that are routinely
over-applied to interfaces. **Around four chunks** (Cowan, 2001) describes
capacity under particular memory-task conditions, not a universal limit on visible
options. Familiarity, chunking, distraction, and the task change memory demands.

*Application:* group related information meaningfully; avoid requiring a value from
screen A to use on screen B; persist partially entered data across interruption.

**Recognition vs recall.** Recognition uses cues present in the environment; recall
requires retrieval from memory. Recognition is faster, more accurate, and far more
robust under load.
*Application:* show the current selection rather than requiring the user to remember
it; show recent/previous choices; show examples rather than describing formats.

**Attention is selective and expensive.**
- *Change blindness* — users miss changes that occur outside their focus, including
  changes they caused. A state change with no motion, sound, or position shift near
  the point of attention will be missed.
- *Inattentional blindness* — users focused on a task do not perceive unrelated
  elements, however prominent.
- *Banner blindness* — users learn to ignore regions and shapes associated with
  promotion. Styling a necessary message like an ad makes it invisible.

*Application:* place feedback near the locus of attention (the element acted upon),
not in a distant corner. Confirmations at the top of a long scrolled page are unseen.

**Perception is relative, not absolute.** Users judge size, brightness, spacing and
duration by comparison, never by measurement. See Weber's Law below.

---

## 3. Cognitive load (Sweller)

Cognitive-load theory is an educational lens adapted here to UX, not a fixed
measurement of interface quality. In the [2019 account](https://link.springer.com/article/10.1007/s10648-019-09465-5),
intrinsic load depends on element interactivity and the learner's expertise;
extraneous load arises from the presentation or activity; germane processing
is working-memory resources devoted to relevant intrinsic processing, not an
independent additive source of load.

Reduce avoidable effort imposed by the interface. Scaffold and sequence essential
task demands for the user's expertise, and support learning without removing
capabilities users need. Validate these choices with the actual users and tasks.

---

## 4. The laws — statement, use, misuse

### Hick's Law
*Decision time increases logarithmically with the number and complexity of choices.*
**Decides:** how many options to expose simultaneously; whether a set needs
categorization; whether advanced options should be deferred.
**Apply:** reduce *undifferentiated* choices; group, default, and rank instead.
Categorizing 20 items into 4 groups of 5 is faster than 20 flat items.
**Misused as:** "fewer options is always better." Removing options the user needs
does not reduce decision time — it relocates the task outside the product. The
target is unnecessary decision *complexity*, not option count.

### Fitts's Law
*Time to acquire a target is a function of distance to it and its size.*
**Decides:** target dimensions, placement, and separation between adjacent actions.
**Apply:** frequent and primary actions get large, reachable targets; destructive
actions need spacing and differentiation to reduce accidental activation; edges and corners
are effectively infinite in size on pointer devices; on touch, thumb reach zones matter
more than screen center.
**Misused as:** "make every button huge," destroying hierarchy. Size communicates
importance; inflating everything communicates nothing.

### Steering Law
*Time to navigate a constrained path increases with path length and decreases with
path width.*
**Decides:** drag gestures, sliders, nested/cascading menus, swipe corridors.
**Apply:** long, narrow gesture paths are a motor-accessibility failure. Any
author-provided drag-only action needs a simple pointer alternative unless dragging is
essential (see [WCAG 2.5.7](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements.html)).

### Miller's Law / chunking
See §2. **Misused as:** "no more than 7 navigation items," a rule with no basis.
The real constraint is what must be held in memory, not what is displayed.

### Weber's Law (just-noticeable difference)
*The detectable change in a stimulus is proportional to its magnitude.*
**Decides:** whether a state change, size difference, or emphasis is perceivable
at all.
**Apply:** check whether the intended audience can detect the change in context.
There is no universal 2px or 3% cutoff: stimulus, magnitude, contrast, and viewing
conditions matter. Do not assume small changes are either invisible or harmless;
test important state and focus changes with the relevant accessibility settings.
**Misused as:** justification for jarring changes. Perceivable ≠ maximal.

### Tesler's Law (conservation of complexity)
*Every system has irreducible complexity; it can only be moved, not removed.*
**Decides:** where complexity lives — in the system, or on the user.
**Apply:** before claiming a simplification, name the destination of the complexity.
Smart defaults move it to the system; "advanced settings" moves it to a subset of
users; removing a step often moves it to support requests.
**Misused as:** an excuse for exposing complexity. The bias should be toward the
system absorbing it.

### Zeigarnik effect
*Incomplete tasks are remembered better than completed ones and create tension to finish.*
**Decides:** progress indication, resumable flows, saved drafts.
**Apply:** show progress in multi-step flows; preserve and surface incomplete work;
make resumption a single tap.
**Misused as:** manufactured incompleteness (artificial progress bars, "profile 60%
complete" nagging for data the product does not need). That is a dark pattern.

### Goal-gradient effect
*Effort increases as the perceived goal gets closer.*
**Apply:** show remaining steps rather than completed ones near the end; front-load
easy steps; never introduce a new requirement late in a flow.
**Misused as:** endowed-progress manipulation to drive data collection.

### Serial position effect (primacy and recency)
*First and last items in a series are recalled best.*
**Apply:** put the most important item first and the most actionable last; do not
bury critical information mid-list. In navigation, the middle of a long menu is dead space.

### Von Restorff effect (isolation)
*The item that differs from its neighbors is remembered.*
**Apply:** use distinctiveness to establish task-relevant hierarchy. Too many equally
emphasized elements can obscure priority, but the effect does not prescribe exactly one
highlight or action per view. Emphasize related information and valid choices as needed.

### Jakob's Law
*Users spend most of their time on other products, and expect yours to work the same way.*
**Apply:** the burden of proof is on novelty. A novel pattern must produce a benefit
that exceeds the cost of learning it — and that cost is paid by every user, forever.
**Misused as:** an argument against all differentiation. Differentiate on value, not
on the location of the back button.

### Doherty threshold
*Fast system responses support sustained interaction.*
**Apply:** treat ~400 ms as a historical responsiveness heuristic, not a universal
feedback threshold. Acknowledge interactions immediately; avoid flashing indicators
for reliably brief work. For longer or variable waits, communicate actual progress and
available control. Better status does not replace performance work. See SKILL.md (R6).

### Peak–end rule
*An experience is remembered by its most intense moment and its ending, not its average.*
**Apply:** invest in the peak (the moment of value) and the ending (completion,
confirmation, exit). A flow that is pleasant throughout and ends in an unexplained
error is remembered as a failure. Error recovery is disproportionately valuable
because errors are peaks.

### Aesthetic–usability effect
*Attractive interfaces are perceived as more usable, and their defects are tolerated
and under-reported.*
**Apply:** this is a warning for reviewers, not a design technique. A polished
prototype suppresses usability feedback in testing. Never conclude a design is usable
because testers liked it.

### Postel's Law (robustness)
*Be liberal in what you accept, conservative in what you produce.*
**Apply:** accept reasonable input variations when their meaning is unambiguous.
Normalize only when meaning is preserved; use known locale/context and show or clarify
ambiguous interpretations (for example, `03/04/2026`). Preserve names as entered unless
a justified transformation is safe. Tolerant input does not bypass domain validation.

### Law of parsimony (Occam)
Among designs that satisfy the requirements equally, prefer the one with fewer moving
parts. **Not** a mandate to remove requirements.

---

## 5. Gestalt principles

How the visual system infers relationship before any reading occurs.

| Principle | Effect | Use |
|---|---|---|
| **Proximity** | Near things are read as one group | The primary grouping tool; overrides most others |
| **Similarity** | Alike things are read as related | Consistent treatment for equivalent function |
| **Common region** | A shared boundary/background groups items | Cards, sections, containers |
| **Continuity** | Aligned elements are read as a sequence | Lists, alignment, reading flow |
| **Closure** | Incomplete shapes are perceived as whole | Cut-off content signals scrollability |
| **Figure/ground** | One layer reads as object, the other as background | Modals, overlays, focus |
| **Common fate** | Things moving together are read as one unit | Grouped transitions, coordinated motion |

**The governing rule:** visual grouping must reinforce semantic grouping. When
proximity says "these belong together" and the data model says they do not, the user
believes the proximity. Every layout is an implicit claim about relationships —
check that the claim is true.

---

## 6. Error taxonomy — slips vs mistakes

The fix depends entirely on the type. Diagnose before designing.

### Slips — correct intention, wrong execution
The user knew what to do and did something else. Caused by automaticity, similarity,
or interruption.

| Slip type | Example | Prevention |
|---|---|---|
| **Capture** | A familiar sequence overrides the intended one | Break the similarity; differentiate the paths |
| **Description-similarity** | Right action, wrong but similar object | Visual/positional differentiation; separation |
| **Memory-lapse** | Step forgotten mid-sequence | Show progress; persist partial state; do not require memory |
| **Mode error** | Correct action in the wrong mode | Eliminate the mode, or make it unmissable |
| **Action-based** | Motor error, mis-tap | Fitts's Law, target size, spacing, undo |

**Slips are prevented by constraints, sizing, differentiation, and undo.**
They are *not* prevented by explanation — the user already understood.

### Mistakes — wrong intention, from a wrong model
The user did exactly what they meant to do, and it was the wrong thing.

- **Rule-based** — applied a correct rule in the wrong situation, or a bad rule.
  *Fix:* clearer situation cues, feedforward, better constraints on when actions appear.
- **Knowledge-based** — no adequate model of the system at all.
  *Fix:* a better conceptual model, better information, better labeling, examples.
- **Memory-lapse mistake** — forgot the goal or a critical fact.
  *Fix:* make goals and state persistent and visible.

**A generic confirmation does not repair a wrong mental model.** A specific review
that explains the actual consequence can reveal a mistaken assumption before commitment.
Prefer clearer models and information in the flow; reserve interruption for meaningful
consequences, especially when recovery is difficult.

### Stance
Treat "human error" as a design failure by default. If many users make the same error,
the interface caused it. Design so errors are hard to make, cheap to detect, and
trivial to reverse — in that order of preference.

---

## 7. Feedforward, feedback, and modes

**Feedforward** communicates *what will happen* before the user commits.
Feedback communicates *what happened* after. Most "surprising" interactions are
missing feedforward.

Forms of feedforward: the label itself; a preview of the result; a visible consequence
("This will notify 12 people"); constraint (the action is unavailable and says why);
progressive reveal during a gesture (a swipe revealing its action before release).

**Rule:** any action with a consequential, non-obvious, or irreversible outcome
requires feedforward. Put it near the decision; a confirmation can carry it when a
consequential action warrants review. A generic "Are you sure?" adds interruption
without explaining the outcome.

**Modes.** A mode is a state in which the same input produces different results.
Modes are a permanent liability. If a mode is unavoidable:
1. Its presence must be continuously and unmissably visible.
2. Exiting must be obvious and cheap.
3. Its scope must be clear (what does it affect?).
Prefer *quasimodes* (held, spring-loaded — released when the user stops acting) and
mode-free designs where the object determines the action.

---

## 8. Decision making

- **Satisficing** (Simon) — users select the first adequate option, not the best one.
  They do not read exhaustively. Design for scanning and for a good-enough first
  choice being a genuinely good choice.
- **Defaults are decisions.** Most users accept them. A default is the strongest
  design lever available and therefore the most ethically loaded. Default to the
  user's benefit, always.
- **Anchoring** — the first value presented frames all subsequent judgment.
- **Loss aversion** — losses feel larger than equivalent gains. Legitimate use:
  clearly stating what will be lost before a destructive action. Illegitimate use:
  manufacturing fear of loss to drive conversion.
- **Choice overload** is real but conditional — it depends on option similarity,
  domain expertise, and whether preferences are already formed. The famous jam study
  replicates inconsistently. Do not treat "more options always hurt" as settled;
  treat *undifferentiated, unranked* options as the actual problem.

---

## 9. Situated and distributed cognition

Cognition is not confined to the head. Users offload memory and reasoning onto the
environment — notes, tabs, screenshots, the interface itself.

*Design consequences:*
- Users will be interrupted. Every non-trivial flow must survive interruption and
  resume without loss.
- Context of use is part of the design: one hand, moving, low light, poor network,
  divided attention, emotional stress, time pressure.
- If users routinely take screenshots or write things down to use your product, that
  is a defect report: the product failed to keep something visible that it should have.
- Physical and social context matter — an interaction that is fine alone may be
  unusable in public.

---

## 10. Mental models

A mental model is the user's belief about how the system works. It is built from
prior products, cultural convention, real-world analogy, and the interface's own
behavior. It is usually incomplete and partly wrong — and it still governs every
prediction the user makes.

**Before introducing any new interaction, ask:**
1. What existing concept does this resemble?
2. What would a user predict this control does?
3. Does the visual treatment communicate the same behavior it performs?
4. Will the result match the prediction?

**When a novel behavior is genuinely necessary:** make its purpose evident, give it
a strong signifier, provide immediate feedback, preserve surrounding context, and
guarantee recovery. Do not assume users will learn an unusual behavior because it is
technically discoverable — most will simply not find it.

**Breaking a mental model is occasionally correct** — when the existing model
actively prevents the user's goal. It is a deliberate, expensive decision with a
transition cost. Never do it accidentally.

## Sources and interpretation

These are research findings and design heuristics, not universal UI quotas.

- [Cowan: working-memory capacity and its boundary conditions](https://pubmed.ncbi.nlm.nih.gov/11515286/).
- [Nielsen: memory limits do not set menu-length limits](https://www.nngroup.com/articles/short-term-memory-and-web-usability/).
- [Nielsen: informative confirmations and when to use them](https://www.nngroup.com/articles/confirmation-dialog/).
- [W3C: focus appearance](https://www.w3.org/WAI/WCAG22/Understanding/focus-appearance.html) — concrete size/contrast criteria; not a universal perceptual threshold.
