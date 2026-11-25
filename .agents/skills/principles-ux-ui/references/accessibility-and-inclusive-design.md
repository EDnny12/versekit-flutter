# Accessibility & Inclusive Design

The **conceptual** layer: which decisions must be made while choosing the interaction.
UI and platform implementation → the UI implementation role. Accessible wording, labels and error
text → the content role.

Governing rule from SKILL.md **R9**: accessibility is an input to the design, not a QA
pass. An interaction that only works with precise dragging, color alone, memory, or a
timed response is wrong at the concept stage — no amount of implementation fixes it.

**Contents** — 1. POUR · 2. WCAG 2.2 structure, status, and the nine new criteria ·
3. Target size · 4. Contrast · 5. By capability (vision, motor, hearing, cognitive,
vestibular) · 6. Inclusive design and the persona spectrum · 7. Localization and
cross-cultural UX · 8. Concept-stage checklist · 9. Anti-patterns

---

## 1. POUR

| Principle | Means | Concept-stage question |
|---|---|---|
| **Perceivable** | Information must be presentable in ways users can perceive | Does any meaning depend on one sense or one channel? |
| **Operable** | Interface and navigation must be operable | Can every action be performed without precise motor control or a deadline? |
| **Understandable** | Information and operation must be understandable | Is it predictable, consistent, and error-tolerant? |
| **Robust** | Content must work with assistive technologies | Does it expose real semantics, or only visuals? |

---

## 2. WCAG 2.2 — structure and status

- Structure: **4 principles → 13 guidelines → success criteria**, each at level
  **A**, **AA**, or **AAA**. **86 success criteria total** (WCAG 2.1's 78, plus the 9
  new ones, minus 4.1.1 Parsing).
- **Target WCAG 2.2 AA as this skill's quality baseline**, applying criteria to the
  platform and content in scope. Add applicable AAA improvements; blanket AAA is not
  recommended as a general policy because some content cannot satisfy all AAA criteria.
- **WCAG 2.2** became a W3C Recommendation in October 2023 and is the current version.
  WCAG 3.0 remains a working draft — do not plan against it.
- **4.1.1 Parsing was removed** in 2.2 — not deprecated, removed. It no longer applies.
- **WCAG2ICT** helps interpret WCAG for non-web software, including native mobile apps.
  It is a **W3C Group Note — informative guidance that sets no requirements**, and
  conformance to WCAG2ICT is not a thing that exists. Use it to reason about how a
  criterion applies to a native surface; cite WCAG itself for the requirement.
- **Quality target and legal obligation are different.** Applicability depends on
  jurisdiction, organization, product/service, dates, and the referenced standard/version.
  Do not present EAA/EN 301 549, Section 508, or ADA as identical rules for every app.
  For example, the US ADA Title II web/mobile rule for state and local governments
  references WCAG 2.1 AA. Verify the applicable official rule for compliance work.

## The nine new criteria in WCAG 2.2

These are the ones most likely to be missed, and most of them are *design* decisions.

| SC | Level | Design implication |
|---|---|---|
| **2.4.11 Focus Not Obscured (Min)** | AA | The focused element must not be entirely hidden by author-created content; full visibility is the stronger design target |
| **2.4.12 Focus Not Obscured (Enh)** | AAA | Focused element fully visible |
| **2.4.13 Focus Appearance** | AAA | Focus indicator meets size and contrast thresholds |
| **2.5.7 Dragging Movements** | AA | Author-provided drag actions need a single-pointer, non-drag alternative unless dragging is essential. Check reorder and sliders; also check swipe actions under 2.5.1 when the path or direction matters |
| **2.5.8 Target Size (Minimum)** | AA | Pointer targets are at least **24×24 CSS px** or meet one of the criterion's five exceptions; spacing is only one exception |
| **3.2.6 Consistent Help** | A | When listed help mechanisms repeat across pages in a set, keep their relative order; the criterion does not require adding help |
| **3.3.7 Redundant Entry** | A | Reuse information already entered/provided in the same process — auto-populate or offer selection; exceptions include essential re-entry, security, or invalid information |
| **3.3.8 Accessible Authentication (Min)** | AA | A cognitive function test needs an alternative or assistance mechanism, or must fit the object-recognition/personal-content exceptions. Support password managers and paste where relevant; passkeys are an option, not a requirement |
| **3.3.9 Accessible Authentication (Enh)** | AAA | Requires the alternative or assistance mechanism; object-recognition and personal-content exceptions from 3.3.8 do not apply |

**Pay particular attention to 2.5.1, 2.5.7, and 3.3.8 in mobile flows.** A swipe
whose path or direction matters is covered by [2.5.1 Pointer Gestures](https://www.w3.org/WAI/WCAG22/Understanding/pointer-gestures.html);
a drag that requires holding contact while moving is covered by [2.5.7 Dragging Movements](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements.html).
The same interaction can warrant checking both. These web criteria have essential and
user-agent exceptions; WCAG2ICT guides their interpretation in native software.
Swipe-only actions and authentication that requires remembering or transcribing
information can exclude users. The object-recognition/personal-content exceptions in
3.3.8 are not a recommendation to introduce CAPTCHAs.

---

## 3. Target size — use the strictest applicable

| Source | Figure | Nature |
|---|---|---|
| [WCAG 2.2 SC 2.5.8](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html) (AA) | 24 × 24 CSS px | Web conformance rule, with five exceptions including spacing, equivalent, and inline targets |
| [Apple guidance](https://developer.apple.com/design/tips/) | 44 × 44 pt | General guidance for finger-operated controls |
| [Android guidance](https://developer.android.com/guide/topics/ui/accessibility/views/apps-views) | 48 × 48 dp | Recommended touch target |

WCAG's 24 CSS px is a web conformance threshold, **not** a touch design target. Use
platform touch guidance as the working target and check the specific control and input
method when it matters. The figures use different units and are not directly interchangeable;
WCAG2ICT offers informative guidance for applying WCAG to native software.

Spacing and differentiation matter alongside size. Reduce accidental activation of
destructive actions near frequent actions; follow platform control layouts rather than
treating adjacency itself as forbidden.

---

## 4. Contrast

- Normal text: **4.5:1** (SC 1.4.3, AA)
- Large text (≥18 pt, or ≥14 pt bold): **3:1**
- Non-text UI components and graphical objects needed for understanding: **3:1** (SC 1.4.11)
- Enhanced (AAA, SC 1.4.6): 7:1 / 4.5:1

Concept-stage consequence: **never encode meaning in color alone** (SC 1.4.1). Status,
errors, selection, availability and required-field indication each need a second
channel — icon, text, shape, position, or pattern.

---

## 5. By capability

### Vision
Screen readers (VoiceOver / TalkBack), magnification, low vision, color vision
deficiency, blindness.
*Concept decisions:* a logical reading and focus order that preserves meaning; informative
images and icon-only controls have purpose-based alternatives while decorative visuals
are ignored by assistive technology; important state changes are available to assistive
technology, not just rendered; layouts remain usable with applicable text resizing and
platform accessibility text settings; nothing depends on color alone; focus remains
visible and is not trapped.

### Motor
Tremor, limited dexterity, one-handed or switch/keyboard-only use, temporary injury.
*Concept decisions:* provide a simple pointer alternative for author-provided dragging
(2.5.7) and for multipoint/path-based gestures (2.5.1), within each criterion's scope
and exceptions; adequate target size and spacing; no reliance on precise timing or
device motion as the only path; when content sets a time limit, check [SC 2.2.1's](https://www.w3.org/WAI/WCAG22/Understanding/timing-adjustable.html)
turn-off, adjust, extend, and exception paths; separate destructive actions to reduce
accidental activation.

### Hearing
*Concept decisions:* no information conveyed by sound alone; captions/transcripts for
media; haptic or visual equivalents for audio cues.

### Cognitive — the most-neglected and largest group
*Concept decisions:* consistent placement and behavior across screens (SC 3.2.3, 3.2.4);
no unexpected context changes on focus or input (3.2.1, 3.2.2); plain language and short
sentences (→ the content role); reduce avoidable recall and reuse prior input in the same
process (3.3.7). Provide review/correction or another permitted safeguard for submissions
in 3.3.4's scope; broader use is a design choice. Establish task hierarchy, indicate progress
when useful, and avoid unnecessary time pressure. Provide accessible authentication paths
(3.3.8) and consistent placement of help when offered (3.2.6).

### Vestibular / motion sensitivity
*Concept decisions:* large parallax, zoom, and spinning transitions can cause nausea
and migraine. As a design preference beyond AA, offer a reduced-motion path for
non-essential motion that may trigger symptoms. [SC 2.3.3](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html)
is **AAA** and specifically covers non-essential motion animation triggered by an
interaction; it does not impose a blanket reduced-motion requirement on every fade or
every automatically started animation.

**SC 2.2.2 Pause, Stop, Hide** applies to moving/blinking/scrolling content only when
**all three** are true — it (1) starts automatically, (2) lasts more than five seconds,
and (3) is presented in parallel with other content — unless the motion is essential to
the activity. Auto-updating content has no five-second threshold: conditions (1) and (3)
alone trigger the requirement for a pause, stop, hide, or frequency control.
*Design stance:* a carousel, ticker, or animated banner alongside real content needs a
control. A full-screen loading animation with nothing beside it does not — but still
respect reduced-motion.

Never flash more than 3 times per second (SC 2.3.1), unless below the general and red
flash thresholds. Treat 3/s as the design rule; the threshold exception is a conformance
detail, not a license.

---

## 6. Inclusive design

**The persona spectrum** (Microsoft Inclusive Design): every ability limitation exists
in three forms.

| Permanent | Temporary | Situational |
|---|---|---|
| One arm | Broken arm | Holding a baby / carrying bags |
| Blind | Cataract surgery | Bright sunlight on a phone |
| Deaf | Ear infection | Loud bar, or no headphones |
| Non-verbal | Laryngitis | Can't speak in a quiet room |
| Cognitive disability | Concussion | Exhausted, stressed, distracted, in a hurry |

**Solve for one, extend to many.** The situational column is the entire user base at
some point — which is why accessibility work improves outcomes for everyone.

**Disability is a mismatched interaction**, not a personal attribute — it is produced
by the design, not by the person. This is the framing that makes accessibility a design
responsibility rather than a compliance obligation.

**Recognize exclusion:** look for where the design assumes an ability, a device, a
network, a language, a name format, a family structure, an income level, or a degree of
literacy. Any product touching relationships, money, occasions or identity carries
assumptions of this kind — audit them explicitly rather than inheriting them.

---

## 7. Localization and cross-cultural UX

Localization is an accessibility concern: unreadable is unusable.

- **Text expansion.** Design layouts for growth. Expansion varies by string length,
  language, script, and glyph width; short labels may expand far more than a language-wide
  estimate suggests. Fixed-width labels and single-line buttons are likely failure points.
  Test actual supported translations and text settings. See [W3C's text-size guidance](https://www.w3.org/International/articles/article-text-size.en.html).
- **RTL** (Arabic, Hebrew) mirrors layout, navigation direction, and directional icons —
  but not clocks, media playback controls, or numbers. Decide RTL support at the
  IA/layout stage.
- **Formats vary:** dates, times, numbers, currency, phone numbers, address structure,
  units, calendars, week start, name order and the very concept of first/last name.
  Never validate a name against a Latin-alphabet pattern.
- **Cross-cultural meaning:** color associations, iconography (mailboxes, gestures,
  animals, hand symbols), humor, formality (tú/usted), and social norms around money,
  reciprocity and obligation differ substantially. Where a product's domain is
  culturally loaded, do not encode one culture's model of holidays, family or etiquette
  as the default.
- **Pluralization and gender** are grammatical requirements, not string concatenation.
  Never build sentences from fragments. → the content role, and the project's localization skill.

---

## 8. Concept-stage checklist

Run this *while choosing the interaction*, not after building it.

- [ ] No meaning conveyed by color alone.
- [ ] Reading and focus order preserve meaning and operation, including when they differ from visual placement.
- [ ] Author-provided drag and multipoint/path-based gestures have applicable simple-pointer alternatives; timed and device-motion actions have accessible paths under the relevant criteria.
- [ ] Pointer targets satisfy WCAG's applicable size/spacing rule and exceptions; touch targets follow the relevant platform guidance.
- [ ] Layout remains usable at applicable text-resize and platform accessibility settings.
- [ ] Focus is visible and satisfies the applicable not-obscured criterion; aim for full visibility.
- [ ] Avoidable recall is reduced; repeated entry in the same process satisfies 3.3.7 or an exception.
- [ ] Authentication satisfies 3.3.8 through an alternative, assistance mechanism, or its stated exceptions; support paste/password managers where relevant.
- [ ] Content-set time limits satisfy 2.2.1 or a stated exception.
- [ ] Non-essential interaction-triggered motion can be disabled at the AAA quality target; other motion is assessed under its applicable criteria and user needs.
- [ ] Applicable input errors are identified in text and associated with their field; recovery is offered when available.
- [ ] Submissions in 3.3.4's scope have a permitted safeguard: reversibility, error checking with correction, or review before commitment.
- [ ] Repeated help mechanisms maintain the required relative order where 3.2.6 applies.
- [ ] Layout accommodates actual supported translations; formats and names are not Latin-assumed.
- [ ] Semantics are real (roles, states, labels), not visual approximations.

---

## 9. Anti-patterns

- **The "accessible version"** — a separate stripped-down experience. Segregation, not
  accessibility. The primary experience must be inclusive.
- **Accessibility as a QA gate** — discovered at the end, when the interaction model is
  already fixed and the fix costs a redesign.
- **Overlay widgets** — third-party "one line of code" accessibility overlays. They do
  not achieve conformance, frequently break assistive technology, and are the subject of
  litigation.
- **Semantics as retrofit** — wrapping a visually-built control in labels afterward
  rather than choosing an interaction that is natively accessible.
- **Contrast-only compliance** — passing a color checker and calling the product
  accessible, while the flow requires memory, dragging, and a countdown.
- **Alt-text theater** — describing decoration, or restating the visible label, adding
  noise for screen-reader users.
- **Testing with the tool, not the technology** — automated checks cannot establish that
  real tasks work with keyboard, switch control, or screen readers. Test those paths in
  the implemented app. → the UI implementation role for the testing procedure.

## Official sources and scope

Checked 2026-09-06; verify current versions and applicability for compliance work.

- [WCAG 2.2](https://www.w3.org/TR/WCAG22/) is normative; its Understanding pages explain criteria and exceptions.
- [WCAG2ICT 2.2](https://www.w3.org/TR/wcag2ict-22/) supplies informative guidance for native software.
- [Pointer Gestures](https://www.w3.org/WAI/WCAG22/Understanding/pointer-gestures.html), [Dragging Movements](https://www.w3.org/WAI/WCAG22/Understanding/dragging-movements.html), [Target Size (Minimum)](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html), and [Animation from Interactions](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html) explain the distinct scopes and exceptions.
- [3.3.8 Accessible Authentication](https://www.w3.org/WAI/WCAG22/Understanding/accessible-authentication-minimum.html), [3.3.7 Redundant Entry](https://www.w3.org/WAI/WCAG22/Understanding/redundant-entry.html), and [2.4.11 Focus Not Obscured](https://www.w3.org/WAI/WCAG22/Understanding/focus-not-obscured-minimum.html).
- [ADA Title II compliance guide](https://www.ada.gov/resources/small-entity-compliance-guide/) — a specific legal scope, not a universal app requirement.
