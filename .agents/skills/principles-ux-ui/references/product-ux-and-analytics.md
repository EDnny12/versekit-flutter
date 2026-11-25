# Product UX & Data-Driven Design

Load when defining what a feature is *for*, what success means, what to instrument,
how to run an experiment, or how to interpret a metric.

Governing rule from SKILL.md **R7**: for a new or materially changed flow, identify
how to evaluate its outcome during design. Plan events when instrumentation is in scope;
the measurement declaration alone does not require adding analytics.

**Contents** — 1. Three kinds of goal · 2. Goals → Signals → Metrics, and HEART ·
3. Lifecycle and the activation moment · 4. Friction · 5. Behavioral design and its
ethical bound · 6. Telemetry and event design · 7. Funnels · 8. Experiments ·
9. Heatmaps and session recording · 10. Standardized instruments (SUS, SEQ, NPS) ·
11. Quantitative vs qualitative · 12. Metric anti-patterns

---

## 1. Three kinds of goal

Name all three, separately, and state the conflicts out loud.

- **User goal** — what the person is trying to accomplish, in their words.
- **Business goal** — what the organization needs (revenue, retention, cost).
- **Product goal** — the measurable behavior change that serves both.

When a proposal serves the business at the user's expense, **say so explicitly** and
offer the honest alternative. Sustainable product design is finding the overlap, not
disguising the conflict.

**Value proposition test:** what does the user get, that they can't easily get
elsewhere, that they actually care about? If a feature cannot answer this, no amount
of UX polish will save it.

---

## 2. Goals → Signals → Metrics

The discipline that prevents measuring what is easy instead of what matters.

1. **Goal** — what success means, in plain language.
   *"People find recommendations they feel confident acting on."*
2. **Signal** — the observable behavior that indicates the goal is being met.
   *"Users accept a recommendation and don't reverse it later."*
3. **Metric** — the specific, computable number.
   *"% of accepted recommendations still in place after 7 days."*

Never skip from goal to metric. The jump is where vanity metrics enter.

## HEART framework

For choosing *which* metrics, per feature (not all five for everything):

| Dimension | Measures | Typical metric |
|---|---|---|
| **Happiness** | Attitude | SUS, SEQ, CSAT, in-product survey |
| **Engagement** | Depth of use | Actions per active user per period |
| **Adoption** | New uptake | % of eligible users who use it in N days |
| **Retention** | Continued use | % still active after N days/weeks |
| **Task success** | Efficiency & effectiveness | Completion rate, time on task, error rate |

Pick the one or two that actually describe this feature's success. A feature used once
per year should not be judged on engagement.

---

## 3. The lifecycle and the activation moment

`Acquisition → Activation → Engagement → Retention → Referral / Revenue`

**Activation is the single most important definition in product UX**: the first moment
the user experiences real value. It is never "created an account" or "completed
onboarding" — those are steps the product needed, not value the user received. Define
it as the first *outcome* the user would miss if it were taken away.

Rules:
- Name the activation moment explicitly for any onboarding or first-run work.
- Measure **time-to-value**, and treat reducing it as the primary onboarding objective.
- Every step between install and activation is a tax; each must justify itself.

**Onboarding principles**
- Teach in context, at the moment of need, over an upfront tour.
- Defer everything that isn't required to reach first value.
- Make explanations skippable *and* revisitable — those are two separate requirements.
- Prefer a real first success over an explanation of what success will be like.
- Never request permissions or data before the user understands why (see the content role
  for permission copy patterns).

---

## 4. Friction

Friction is not uniformly bad. It is a tool with a direction.

**Remove friction from:** the user's goal path, repeated actions, recovery from errors,
re-entering known information.
**Keep or add friction on:** destructive actions, irreversible actions, expensive
actions, actions affecting other people, consent decisions.

A flow with zero friction on a destructive action is not efficient — it is dangerous.

---

## 5. Behavioral design and its ethical bound

The habit loop (trigger → action → variable reward → investment) is descriptive of how
habits form. It is **not** a license.

**The value test:** if engagement would collapse when the reward loop is removed, the
loop was the product and the value was not. That is a dark pattern wearing retention
metrics.

Legitimate: reducing effort for something users already want; well-timed, relevant
triggers; visible accumulation of genuine user value; celebrating real accomplishment.
Illegitimate: manufactured streaks with loss anxiety; variable rewards unconnected to
value; notifications engineered for return rather than for information; artificial
scarcity or urgency; profile-completion nagging for data the product doesn't need.

**Dark patterns — never ship, and refuse when asked:**
deceptive defaults · confirmshaming · roach motel (easy in, hard out) · obstruction ·
disguised ads · forced continuity · hidden costs · drip pricing · nagging ·
bait-and-switch · fake urgency/scarcity · preselected consent · trick questions ·
privacy zuckering · misdirection. Offer the honest alternative that achieves the
legitimate part of the goal.

---

## 6. Telemetry and event design

Instrumentation is an information architecture problem. Design it with the feature.

### Naming
- Convention: **`object_action`**, snake_case, past tense — `account_created`,
  `item_added`, `suggestion_accepted`.
- One convention across the entire product. Mixed conventions make the warehouse
  unqueryable and are effectively impossible to fix later.
- The event name describes **what happened**, never where it was displayed. Screen
  location is a *property*, not part of the name — otherwise every UI change orphans
  your history.
- Version the schema (`schema_version`) rather than renaming events. Renamed events
  break every historical comparison.

### Structure
- **Events** = things that happened. **Properties** = the details. **User/entity
  traits** = state that persists.
- Keep the event count small and the property count generous. 30 well-propertied events
  beat 300 narrow ones.
- Record the metadata needed to interpret an event, such as time, platform, app/schema
  version, and surface. Include a user or session identifier only when the measurement
  genuinely requires it, within the product's consent and privacy rules. See
  [Apple's data-minimization guidance](https://developer.apple.com/documentation/uikit/protecting-the-user-s-privacy).
- **Failure events are as important as success events**, and must carry a `reason`
  property with a bounded, enumerated set of values — free-text reasons are unanalyzable.

### Rules
- **Never put PII in event names or properties.** No emails, names, message contents,
  user-authored text, or any free text that could contain them. Use stable pseudonymous IDs.
- Instrument the **user-meaningful outcome**, not the screen view. `screen_viewed` tells
  you nothing about whether anyone succeeded.
- Maintain an **event dictionary**: name, definition, when it fires, properties with
  allowed values, owner. Undocumented events get reinterpreted and silently misused.
- When instrumentation is in scope, define the event **before** building the feature.
  Instrumentation added after launch cannot answer questions about launch.
- Respect consent and platform tracking rules; instrument what you need to improve the
  product, not everything you technically can.

---

## 7. Funnels

A funnel is an ordered sequence of events on the way to an outcome.

- Define the steps from the **user's journey**, not from the screen sequence.
- The largest absolute drop-off is not always the biggest opportunity — a step with a
  60% drop that only 100 users reach matters less than a 15% drop affecting everyone.
- **Always segment.** An aggregate funnel routinely hides one segment failing completely
  while another succeeds. Segment by platform, new vs returning, entry point, and locale
  at minimum.
- Funnels tell you **where**, never **why**. Pair every funnel finding with qualitative
  work before designing a fix. Designing from a drop-off number alone is guessing with
  extra steps.
- Beware time windows: a "drop-off" is often a user who returned two days later.

---

## 8. Experiments

**Hypothesis format:**
> Because we observed **[evidence]**, we believe that **[change]** will cause
> **[measurable effect]** for **[segment]**. We'll know we're right when
> **[primary metric]** moves by **[amount]** without degrading **[guardrail]**.

**Rules**
- **Prefer one primary metric**, declared before launch. If the question needs multiple
  primary outcomes, account for multiple testing in the analysis and decision rule;
  unadjusted repeated comparisons increase false-positive risk.
- **Guardrail metrics** are mandatory: retention, error rate, task success, support
  volume, uninstalls. They catch conversion wins that damage the product.
- Compute the required sample from the **minimum detectable effect** before starting.
  An underpowered test that shows "no difference" has shown nothing.
- **Do not peek** and stop when it looks significant — that inflates false positives.
  Fix the duration in advance, or use a sequential-testing method designed for it.
- Run at least one full weekly cycle; behavior differs by day.
- Account for **novelty effect** (temporary lift from newness) and **primacy effect**
  (temporary drop while existing users re-learn). Both decay; short tests read the
  transient, not the steady state.
- **Statistical significance is not importance.** With enough users, a meaningless
  change is significant. Ask whether the effect size matters.

**When not to A/B test:** low traffic; the change is obviously correct (a fixed bug);
the outcome takes months to appear; the question is "why," not "which"; or the test
itself would harm users. Qualitative evaluation is faster and often more informative.

---

## 9. Behavioral analytics tools and their limits

- **Heatmaps** show where attention/interaction clustered, aggregated. They cannot tell
  you *why*, and they flatten distinct segments into one misleading average.
- **Session recordings** are the highest-fidelity qualitative signal available at scale
  — and the highest privacy risk. Mask all input by default; obtain consent; never
  record credentials, payment, or message content. Use them to explain a known drop-off,
  not to browse for problems.
- **Both are hypothesis generators, never evidence of cause.**

---

## 10. Standardized UX instruments

| Instrument | Measures | Notes |
|---|---|---|
| **SEQ** (Single Ease Question) | Perceived difficulty of one task, 7-pt | Best value per cost. Ask immediately after the task. |
| **SUS** | Overall perceived usability, 10 items → 0–100 | ~68 is a commonly used historical benchmark. The 0–100 score is neither a percentage nor a percentile; percentile ranks require a reference distribution |
| **UMUX-Lite** | Usability + usefulness, 2 items | Correlates well with SUS at a fraction of the length |
| **CSAT** | Satisfaction with a specific interaction | Narrow, immediate, easy to act on |
| **NPS** | Stated likelihood to recommend | Popular, weak diagnostic. Never use it to evaluate a screen or flow. |
| **Task success rate** | % completing unaided | Define "success" strictly and in advance |
| **Time on task** | Efficiency | Only meaningful vs a baseline; slower can mean more careful |
| **Error rate** | Errors per task, with severity | More actionable than time |

**Rule:** attitudinal instruments measure perception; behavioral metrics measure
outcomes. They disagree often, and both are true. Investigate the gap rather than
picking the flattering one.

---

## 11. Quantitative and qualitative

| Use quantitative for | Use qualitative for |
|---|---|
| How many, how often, where, which | Why, what for, what does it mean to them |
| Detecting that something changed | Explaining what changed and what to do |
| Comparing two known options | Discovering the option nobody considered |
| Monitoring over time | Understanding an unexpected result |

**Never design from quantitative data alone.** It reliably tells you where users
struggle and reliably misleads you about the cause. Pair the two: analytics locates,
research explains.

---

## 12. Metric anti-patterns

- **Vanity metrics** — totals that only go up (cumulative signups, page views). They
  cannot inform a decision.
- **Single-metric optimization** — conversion up, trust down. Always pair with guardrails.
- **Goodhart's law** — once a metric becomes a target, it stops measuring what it did.
  Watch for the behavior that games it.
- **Averaging bimodal data** — an "average" that describes nobody. Look at distributions
  and segments.
- **Survivorship bias** — analyzing only users who completed, ignoring those who left.
- **Proxy drift** — the proxy metric (time in app, taps) diverges from the real goal
  (the user's successful outcome) and nobody notices.
- **Shorter is better** — fewer taps at the cost of comprehension is not an improvement.
- **Correlation as mandate** — power users do X, therefore make everyone do X.

## Measurement source

[MeasuringU: interpreting SUS](https://measuringu.com/sus/) distinguishes the scaled
score from percentile ranks derived from benchmark data. State the reference population
when reporting a percentile; do not interpret a score of 70 as the 70th percentile.
