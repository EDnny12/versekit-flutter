# User-Centered Design, Research & Validation

Load when choosing a research method, designing a study, or synthesizing findings.

Governing rule from SKILL.md **R10**: designer intuition is a hypothesis, not evidence.
Label every claim as *established principle*, *reasonable inference*, or *assumption
needing validation*.

**Contents** — 1. ISO 9241-210 cycle · 2. Choosing a method · 3. Generative methods ·
4. Descriptive artifacts (personas, JTBD, journey maps) · 5. Problem framing ·
6. Evaluative methods (usability test, cognitive walkthrough, heuristic eval) ·
7. Sample size · 8. Surveys · 9. Prototyping · 10. Synthesis · 11. Anti-patterns

---

## 1. The human-centred design cycle (ISO 9241-210)

Four activities, iterated until requirements are met — not a linear process.

1. **Understand and specify the context of use** — who, doing what, in what
   environment, under what constraints. Skipping this is the origin of most product
   failure; everything downstream inherits the error.
2. **Specify the user requirements** — what must be true for the user to succeed.
   Requirements, not solutions.
3. **Produce design solutions** — at the lowest fidelity that can answer the question.
4. **Evaluate against requirements** — with real users, against the requirements from
   step 2, not against the team's taste.

Its principles: base the design on an explicit understanding of users, tasks and
environments; involve users throughout; drive and refine by user-centred evaluation;
iterate; address the whole user experience; include multidisciplinary skills.

**Context of use is a deliverable**, not background. For a mobile product it typically
includes: one-handed use, interruption, poor or intermittent network, time pressure,
social observation (using the app where others can see the screen), divided attention,
and emotional stakes.

---

## 2. Choosing a method

Two axes (Rohrer). Place the question before choosing the tool.

|  | **Qualitative** (why / how to fix) | **Quantitative** (how many / how much) |
|---|---|---|
| **Behavioral** (what people do) | Usability testing, field observation, contextual inquiry | Analytics, A/B tests, funnels, clickstream |
| **Attitudinal** (what people say) | Interviews, concept testing, diary studies | Surveys, SUS/SEQ/NPS, desirability studies |

Third axis — **context of use**: natural (field, diary), scripted (usability test),
de-contextualized (interview, survey), hybrid (participatory design).

**Question → method**

| Question | Method |
|---|---|
| Can users complete this task? | Moderated usability test, think-aloud |
| Where do users struggle at scale? | Analytics + funnel analysis |
| Why do they abandon here? | Analytics to locate, then usability test or interviews |
| Does this even solve a real problem? | Generative interviews, contextual inquiry |
| Which of two designs performs better? | A/B test (live) or comparative usability test (pre-launch) |
| Any obvious defects, cheaply and now? | Heuristic evaluation + cognitive walkthrough |
| Does our structure match their model? | Card sorting (build), tree testing (validate) |
| What happens over weeks, in real life? | Diary study, longitudinal analytics |
| How do users talk about this? | Interviews, support tickets, search logs, app reviews |
| Is the concept desirable at all? | Concept test, fake-door test (with ethical care) |

---

## 3. Generative methods (before you have a solution)

- **Semi-structured interviews** — a guide, not a script. Ask about **past specific
  behavior**, never about hypothetical futures. "Walk me through the last time you had
  to do X" produces data; "Would you use a feature that…" produces noise.
- **Contextual inquiry** — observe real work in its real setting, in a
  master/apprentice posture. The highest-value method for discovering the workarounds
  and constraints people never think to mention.
- **Diary studies** — capture behavior over time, across contexts, when the moments
  are dispersed, private, or infrequent. The only practical method for seasonal or
  occasional behavior that a scheduled session will never catch.
- **Field observation** — what people actually do, as distinct from what they report.

**The core asymmetry:** people are reliable reporters of their problems and unreliable
reporters of their future behavior and their preferences. Ask about the past.

---

## 4. Descriptive artifacts — and whether they're worth the cost

| Artifact | Use when | Fails when |
|---|---|---|
| **Persona** | Multiple distinct user types drive different design decisions | Invented from assumption; demographics without behavior |
| **JTBD** | You need to understand motivation and the real competition | Rewritten features with "job" in front |
| **Scenario** | Communicating a flow in context | Idealized and frictionless |
| **User story** | Framing a unit of work around user value | Feature specs in story costume |
| **Journey map** | Locating pain across a long multi-touchpoint experience | Built without data; used as decoration |
| **Empathy map** | Aligning a team on one user's state quickly | Substituted for actual research |
| **Service blueprint** | Front-stage failures are caused backstage | The product has no meaningful back-stage |

**Hard rule:** an artifact built from assumption rather than data is a hypothesis with
professional typography. Label it as such, every time. The danger is that it gets
quoted as evidence three months later.

**JTBD framing:**
> When **[situation]**, I want to **[motivation]**, so I can **[expected outcome]**.

The competition is whatever the user does *instead* — often a spreadsheet, a group
chat, or nothing at all.

---

## 5. Problem framing

Frame the problem before evaluating solutions. Most bad products are well-executed
answers to badly framed questions.

**Problem statement:**
> **[User]** needs a way to **[need]** because **[insight]**.
> We'll know it works when **[observable outcome]**.

**How Might We** — reframe the problem as an open opportunity, at the right altitude.
Too narrow ("HMW make the button bigger") smuggles in a solution; too broad ("HMW
delight users") is unusable.

**Opportunity solution tree** — outcome → opportunities (from research) → solutions →
experiments. Keeps solutions traceable to a real, observed need, and exposes the ones
that aren't.

---

## 6. Evaluative methods

### Usability testing
- **Moderated** — you can probe *why*. Best for exploratory and complex flows.
- **Unmoderated** — cheaper, faster, larger n. Best for well-defined, comparative tasks.

**Protocol rules**
- Give **tasks with a goal**, never instructions. State the outcome the participant
  should reach and let them find the path — never "tap the search icon and type…"
- **Think-aloud**: ask for concurrent narration; prompt with "what are you thinking?"
  and nothing else. Concurrent narration slightly slows and alters behavior; use
  retrospective think-aloud when timing accuracy matters.
- **Never help.** The silence when a participant is stuck is the finding.
- **Never explain the design.** If it needs explaining, that is the result.
- Watch what they *do*; weight it far above what they *say*.
- Test the riskiest assumption first — sessions run long and the last task is often lost.

### Cognitive walkthrough (no users required)
For each step in a task, ask:
1. Will the user try to achieve the right effect?
2. Will they notice that the correct action is available?
3. Will they associate that action with the effect they want?
4. After acting, will they see progress toward their goal?

Every "no" is a finding with a located cause. Cheap, fast, and specifically good at
finding *learnability* problems for first-time users.

### Heuristic evaluation (no users required)
Independent evaluators inspect against [Nielsen's 10 heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/), then consolidate:

1. Visibility of system status; 2. Match with the real world; 3. User control and freedom;
4. Consistency and standards; 5. Error prevention; 6. Recognition rather than recall;
7. Flexibility and efficiency of use; 8. Aesthetic and minimalist design;
9. Help users recognize, diagnose and recover from errors; 10. Help and documentation.

Consistency does not mean uniformity; vary for a user reason. Prevent errors with
sensible defaults and constraints. Minimalism removes what does not help, not necessary
content. Documentation must not compensate for an unclear interface.
- **3–5 evaluators**; one evaluator finds only a fraction of the issues.
- Evaluate independently first, aggregate after — discussion first produces groupthink.
- Rate severity and confidence per issue.
- **It finds violations, not user problems.** It cannot tell you whether users care.
  Cheap complement to testing, never a replacement.

---

## 7. Sample size

**Qualitative:** the "5 users find ~85% of problems" figure is an illustrative
discovery model, not a guaranteed coverage rate. It assumes comparable users and tasks;
the chance of detecting a problem depends on how often participants encounter it.
Small iterative rounds are useful for finding common issues, but choose participants
and round size for the actual question. See [NN/g's original model](https://www.nngroup.com/articles/why-you-only-need-to-test-with-5-users/)
and [sample-size guidance](https://www.nngroup.com/articles/how-many-test-users/).
- Recruit separately for materially different user groups and tasks; roughly 2–5 per
  group is a planning range for qualitative discovery, not a fixed requirement.
- Rare-but-severe problems need more participants.
- Comparative or quantitative claims need quantitative sample sizes.
- Prefer iterative rounds (5 → fix → 5) over one large round; you learn more per user.

**Quantitative:** compute from the minimum detectable effect, baseline rate, desired
power (≈0.8) and significance (≈0.05) — before running. A study that can't detect the
effect you care about produces "no difference" regardless of the truth.

---

## 8. Surveys — high risk, low cost

Surveys are the easiest method to run and the easiest to invalidate.

Pitfalls: leading questions · double-barreled questions ("Was it fast and easy?") ·
missing/unbalanced scale options · acquiescence bias (agreeing by default) · social
desirability bias · asking about hypothetical future behavior · sampling only engaged
users (they are not your problem) · unlabeled scale midpoints · asking users to
prioritize features (everything becomes important).

Use surveys for: measuring known attitudes at scale, tracking a metric over time,
segmenting a population. **Not** for discovering why something fails, and never for
deciding what to build.

---

## 9. Prototyping

Match fidelity to the question. Higher fidelity costs more *and* suppresses feedback
(see aesthetic–usability effect).

| Fidelity | Answers |
|---|---|
| Sketch / flow diagram | Is the structure and sequence right? |
| Wireframe | Is the hierarchy and information right? |
| Clickable, unstyled | Can users navigate and complete the task? |
| High fidelity | Does the visual hierarchy work? Is it desirable? |
| Live / instrumented | How does it perform at scale, over time? |

**Prototype the risky part, not the whole product.** If the risk is the taxonomy, a
tree test beats a beautiful screen.

---

## 10. Synthesis

- **Affinity mapping** — cluster observations bottom-up; let themes emerge. Do not
  start from pre-made categories, or you will find what you brought with you.
- **Separate observation from interpretation.** "User tapped back three times"
  (observation) vs "user was confused by the label" (interpretation). Keep them in
  different columns; interpretations get revised, observations don't.
- **Triangulate.** A finding supported by observation *and* analytics *and* support
  tickets is actionable. A single session is a hypothesis.
- **Count frequency and rate severity separately.** A problem hit by one participant
  that loses their data outranks one hit by all five that mildly annoys.
- **Report what would change your mind.** Every finding gets a confidence level and a
  note on what evidence would raise it.

---

## 11. Research anti-patterns

- **Validation theater** — running a study to confirm a decision already made. If no
  result could change the plan, don't run it.
- **Asking users to design** — "what would you like here?" People are experts in their
  problems, not in solutions.
- **Stated vs revealed preference** — believing what people say they'll do over what
  they do. Weight behavior above claims, always.
- **Leading the participant** — "was that easy?" Ask "how did that go?"
- **Generalizing from one segment** — power users are not new users; the team is not
  the user.
- **Over-indexing on the loudest** — vocal complainers and app-store reviews are a
  biased sample; use them to generate hypotheses, not to prioritize.
- **Research theater without decisions** — a study with no decision attached to its
  outcome is expensive documentation.
- **Misreading the null result** — a well-powered study finding no meaningful difference
  can inform a decision; an underpowered "no difference" leaves the question unresolved.
