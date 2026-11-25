# UX Intent Spec — fillable template

The handoff artifact produced by `principles-ux-ui` and consumed by the
UI implementation and content roles, following project conventions.

Copy the block in §2, fill it, delete the guidance. Omit rows that genuinely do not
apply — **never omit STATES**.

---

## 1. Field guidance

| Field | What goes here | Common failure |
|---|---|---|
| **JOB** | One sentence in the user's words. Situation → motivation → outcome. No feature nouns. | Restating the feature name as a job |
| **TRIGGER** | What brought them here, from where, and what they already know | Assuming a cold start when most arrivals are contextual |
| **HIERARCHY** | Ranked list. 1 = must be seen without effort. Rank by *the user's decision*, not by data availability | Ranking by what the API returns first |
| **PRIMARY ACTION** | Main action when the task has one; otherwise explain the hierarchy among valid alternatives | Forcing a preferred choice or splitting a coherent task to meet a button quota |
| **STATES** | Every applicable state + what it must communicate + its recovery path | Designing only the happy path |
| **CONSTRAINTS** | Target size/reach, motion purpose, latency budget (R6), offline and applicable platform/window behavior | Silence, which the implementer reads as "no constraint" |
| **A11Y** | Semantics needed, focus order, non-color signals, text-scale behavior, drag alternatives | Deferring to "we'll add semantics later" |
| **COPY NEEDS** | What each string must *convey* — the information requirement | Writing the actual string (that's the content role's call) |
| **TELEMETRY** | For new or materially changed flows, outcome measure and guardrail; event details only when instrumentation is in scope (R7) | Treating a screen view as proof of an outcome |
| **OPEN** | Assumptions needing validation + the method that would settle each | Presenting an assumption as a finding |

**States worth checking for applicability:** `initial · loading · partial · empty ·
success · error · offline · permission-denied · stale · unavailable`.

---

## 2. Template

```
JOB
  When [situation], I want to [motivation], so I can [outcome].

TRIGGER
  Arrives from: [entry points]
  Already knows: [prior context]
  Does not know: [what must be established here]

HIERARCHY
  1. [must be seen without effort]
  2. [needed to decide]
  3. [supporting]
  n. [may be discovered]

PRIMARY ACTION
  [main action when applicable; explain valid alternatives or no action needed]
SECONDARY
  [subordinate actions]

STATES
  initial            → communicates: […]              recovery: n/a
  loading            → communicates: […]              cancellable: [y/n]
  empty              → communicates: […]              next step: […]
  success            → communicates: […]              where does the user land: […]
  error              → communicates: […]              recovery: […]
  offline            → communicates: […]              recovery: […]
  permission-denied  → communicates: […]              recovery: […]

CONSTRAINTS
  Targets/reach: […]
  Latency budget: […]  (R6)
  Motion: [what it must explain — or "none required"]
  Platform/window behavior: [… or n/a]

A11Y
  Semantics: […]
  Focus order: […]
  Non-color signals: […]
  Text scale: […]
  Drag alternative: [… or n/a]

COPY NEEDS                      → content
  [element]: must convey […]
  [element]: must convey […]

TELEMETRY                       → R7
  Success: [observable outcome] via [event + properties, or research measure]
  Failure: [failure evidence; event + reason values if applicable]
  Guardrail: [metric that must not degrade]

OPEN
  [assumption] — validate via [method]

HANDOFFS
  → UI implementation: […]
  → content:    […]
```

---

## 3. Worked example (domain-neutral)

```
JOB
  When something I'm waiting on is delayed, I want to know the new date,
  so I can decide whether to keep waiting or cancel.

TRIGGER
  Arrives from: push notification, or checking status directly
  Already knows: what they ordered, roughly when it was due
  Does not know: the new date, the reason, whether they can still cancel

HIERARCHY
  1. New expected date
  2. Whether action is required from them
  3. What was delayed (confirming identity of the item)
  4. Reason for the delay
  n. Full history

PRIMARY ACTION
  No acknowledgement required to continue waiting. Keep waiting and cancel are valid
  choices; make cancellation discoverable and explain eligibility and consequences.
SECONDARY
  Contact support · view history

STATES
  initial            → new date + whether action is needed        recovery: n/a
  loading            → fetching status; keep prior data if available  exit: back; leaving does not cancel the order
  error              → status unavailable, last known date shown   recovery: retry, and support
  offline            → showing last known state + its age          recovery: auto-refresh on reconnect
  stale              → this information is N hours old             recovery: manual refresh

CONSTRAINTS
  Targets/reach: cancellation must be discoverable without inviting accidental activation
  Latency budget: usually <1s; retain last known state with its age while refreshing.
                 If no prior data exists and loading persists, show useful loading status
  Motion: none required

A11Y
  Semantics: date announced as a date, not a raw string; status as a live region
  Focus order: status → new date → available actions in a predictable order
  Non-color signals: delay indicated by icon + text, never by red alone
  Text scale: date and reason must not truncate at largest dynamic type
  Drag alternative: n/a

COPY NEEDS                      → content
  Headline: must state that it is delayed AND the new date, in that order
  Reason:   must be a verified cause or omitted entirely — never a guess
  Actions:  must explain available choices and any cancellation consequences
  Stale:    must communicate the age of the data, not just "updated"

TELEMETRY                       → R7
  Success: usability-task comprehension of the new date and choices, plus successful
           completion of the participant's chosen action. Waiting needs no confirmation.
  Events if instrumented: delay_status_viewed (exposure, not proof of understanding),
                          cancellation_completed (valid outcome, not automatically failure)
  Failure: status_fetch_failed + reason ∈ {network, timeout, not_found, unauthorized}
  Guardrail: accidental actions or misunderstanding of consequences must not increase

OPEN
  Assumption: users want the date before the reason.
  Validate via: task-based usability testing of comprehension and finding the chosen
                action. Acknowledgement/cancellation rates alone do not establish either.

HANDOFFS
  → UI implementation: offline/stale states need a persistent inline indicator, not a toast;
                   cancellation must be discoverable and protected from accidental activation.
  → content:    information requirements above; reason must degrade gracefully when the
                   cause is unknown.
```
