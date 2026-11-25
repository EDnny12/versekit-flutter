# Accessibility Guidelines for UX Writing

Writing accessible content helps more users—including people using assistive
technology, experiencing cognitive differences, or facing situational
limitations—understand and interact with your product.

This reference covers wording and content requirements. Coordinate interaction and visual choices with the project's UX/UI skills; validate runtime semantics in the implemented app rather than inferring them from copy or a mockup.

## Contents

- [Core Principles](#core-principles)
- [Screen Reader Optimization](#screen-reader-optimization)
- [Cognitive Accessibility](#cognitive-accessibility)
- [Plain Language Guidelines](#plain-language-guidelines)
- [Multi-Modal Communication](#multi-modal-communication)
- [Forms and Input Accessibility](#forms-and-input-accessibility)
- [Writing for Translation](#writing-for-translation)
- [High-Stress Context Accessibility](#high-stress-context-accessibility)
- [Testing for Accessibility](#testing-for-accessibility)
- [Quick Reference Checklist](#quick-reference-checklist)
- [Resources](#resources)

## Core Principles

### 1. Perceivable
Users must be able to perceive the information being presented.

**For UX Writers:**
- Provide purpose-based alternatives for informative non-text content; make decorative or already-described visuals ignorable by assistive technology ([SC 1.1.1](https://www.w3.org/WAI/WCAG22/Understanding/non-text-content.html))
- Don't rely on color alone to convey meaning
- Ensure sufficient color contrast (WCAG AA: 4.5:1 for body text, 3:1 for large text)
- Write clear, descriptive labels for all interactive elements

### 2. Operable
Users must be able to operate the interface.

**For UX Writers:**
- Write clear button labels that describe the action
- Label skip links where the interface uses them, such as web navigation ("Skip to main content")
- Write descriptive link text (not "click here")
- Use consistent terminology for navigation

### 3. Understandable
Users must be able to understand the information and interface.

**For UX Writers:**
- Use plain language, calibrated to your audience — roughly 7th-8th grade is a reasonable starting point for general audiences
- Keep sentences short for critical content — roughly 8-14 words is a helpful guide, not a hard limit
- Define technical terms on first use
- Provide clear instructions and error messages

### 4. Robust
Content must work with current and future assistive technologies.

**For UX Writers:**
- Write proper labels for form fields
- Structure content with clear headings
- Specify meaningful content roles for the platform's semantic structure
- Ensure error messages are programmatically associated with fields

---

## Screen Reader Optimization

### How Screen Readers Work
Screen readers expose the semantic navigation order. Depending on the
platform and control, an announcement can include:
1. Label or text content
2. Element role (button, link, heading, form field)
3. State (expanded, collapsed, selected, required)

### Writing for Screen Readers

**Buttons**
- ❌ Poor: "Submit" (when context is ambiguous)
- ✅ Good: "Submit application"
- ✅ Better: "Submit job application"

**Links**
- ❌ Poor: "Click here to learn more"
- ❌ Poor: "Read more" (about what?)
- ✅ Good: "Learn about our privacy policy"
- ✅ Good: "View pricing details"

**Form Fields**
- ❌ Poor: Placeholder text as only label
- ✅ Good: Visible label + optional placeholder
- ✅ Example: Label: "Email address", Placeholder: "name@example.com"

**Error Messages**
Write errors that make sense with their field label. The implementation must associate the error with the field; the actual announcement and order depend on the platform, control, and screen reader. Illustrative announcements:
- ❌ Poor: "Invalid" (announced as "Email address, invalid")
- ✅ Good: "Must include @" (announced as "Email address, must include @")
- ✅ Better: "Email must include @" (complete sentence)

**Images and Icons**
- Give meaningful non-text content a concise alternative that conveys purpose
- Treat decorative images and icons, or ones already described by adjacent text,
  as decorative so assistive technology does not announce duplicate content
- Put the accessible name on an icon-only control, not on the icon separately
- ❌ Poor: "image.png"
- ❌ Poor: "icon"
- ✅ Good: A checkmark beside "Changes saved" is decorative; the visible status
  text carries the meaning
- ✅ Good: A standalone informative image has concise, purpose-focused alternative
  text based on what the user needs to understand

**Accessible Names for Icon-Only Controls**
When visual context (an icon alone) isn't enough for a screen reader to announce a control's purpose, give it an explicit accessible name using the right mechanism for the platform — this is not a universal "always add ARIA" rule, since ARIA is a *web* technology:
- **Web**: `aria-label` — e.g., a magnifying-glass search button: `aria-label="Search"`; an X close button: `aria-label="Close dialog"`; an icon-only social link: `aria-label="Visit us on Twitter"`
- **Native/framework UI**: use the platform or framework's own accessibility semantics instead of ARIA — for example Flutter's `Semantics(label: 'Search')`, iOS's `accessibilityLabel`, or Android's `contentDescription`

**Controls with Visible Text**
- Prefer the existing visible label and native semantics when sufficient. If an accessible name is supplied, it must contain the visible label, preferably at the start, for voice-control compatibility ([WCAG 2.5.3](https://www.w3.org/WAI/WCAG22/Understanding/label-in-name.html)).
- Example: Visible "Delete" can have the accessible name "Delete saved address"; replacing it with "Remove location" would break that correspondence.
- Put supplementary instructions in the appropriate accessible description or hint when supported; avoid repeating roles or already-announced text.

---

## Cognitive Accessibility

### Comprehension Heuristics
These are general readability heuristics, not measured comprehension-rate research for any specific product — use them as a starting point and validate with real users when the stakes justify it.
- **Short sentences (roughly 8-14 words)**: Tend to be easier to scan and comprehend quickly
- **Long/complex sentences**: Comprehension tends to drop as length and syntactic complexity increase
- **Beyond roughly 25 words**: A reasonable point to look for ways to split the sentence, not a hard ceiling

### Best Practices

**Keep Sentences Short**
- Critical instructions: roughly 8-14 words as a guide
- Error messages: roughly 12-18 words (including the solution) as a guide
- General content: roughly 15-20 words average
- Complex explanations: Break into multiple short sentences rather than stretching one sentence to fit a count

**Use Simple Language**
- Choose common words over complex ones
  - ❌ "Utilize" → ✅ "Use"
  - ❌ "Purchase" → ✅ "Buy"
  - ❌ "Terminate" → ✅ "End"
- Avoid jargon unless your audience expects it
- Define technical terms on first use

**Create Scannable Content**
- Use clear headings (H1, H2, H3 hierarchy)
- Break content into short paragraphs that scan well in the available width and text scale; 3-4 lines is an editorial starting point, not a layout limit
- Use bulleted lists for related items
- Front-load important information

**Provide Consistent Patterns**
- Use the same words for the same actions
- Place elements in predictable locations
- Follow established UI patterns
- Reduce cognitive load in high-stress moments (errors, confirmations)

**Reduce Memory Load**
- Don't make users remember information from previous screens
- Repeat critical information when needed
- Provide context at the point of action
- Use progressive disclosure for complex flows

---

## Plain Language Guidelines

### Reading Level Starting Points

Treat these as English-language starting points, not fixed requirements — confirm against real users and the product's actual content. Flesch-Kincaid uses US school grades; other languages need appropriate review, and isolated labels do not provide a meaningful comprehension test. Preserve useful expert terminology without making sentences complex merely to reach a higher grade.

**General Public**
- Starting point: roughly 7th-8th grade (Flesch-Kincaid)
- Sentence length: roughly 15-20 words average
- Word choice: Common, everyday words

**Professional Tools**
- Starting point: roughly 9th-10th grade
- Sentence length: roughly 20-25 words as a guide
- Word choice: Industry terms okay if audience expects them

**Technical Products**
- Starting point: roughly 10th-11th grade
- Sentence length: roughly 25 words as a guide
- Word choice: Technical terms with clear definitions

### Plain Language Techniques

**Prefer Active Voice**
- Prefer active voice when identifying the actor helps: "We'll process your payment" makes responsibility explicit.
- Passive voice can correctly foreground the outcome: "Your account was created" or "Changes saved" may be clearer than emphasizing the service.
- Choose according to focus, truthfulness, and product voice; passive grammar alone is not an accessibility failure.

**Concrete Verbs**
- ❌ Weak: "Make a selection"
- ✅ Strong: "Choose"
- ❌ Weak: "Provide notification"
- ✅ Strong: "Notify"

**Positive Framing**
- ❌ Negative: "Don't forget to save"
- ✅ Positive: "Remember to save"
- ❌ Negative: "You can't proceed without..."
- ✅ Positive: "To proceed, please..."

**Use Idioms and Metaphors Deliberately**
Avoid them when they reduce comprehension, accessibility, translation quality,
or localization fit. They can be appropriate when the intended audience
understands them and the established product voice genuinely calls for them;
validate that choice rather than applying a blanket ban. Risky generic examples:
- ❌ "Get the ball rolling"
- ❌ "Think outside the box"
- ❌ "Hit the ground running"
- ✅ Use literal language instead

---

## Multi-Modal Communication

### Don't Rely on Color Alone

**Bad Example:**
- Red text: "Email"
- (Users with color blindness can't distinguish the error)

**Good Example:**
- "Error: Email must include @" + red icon
- (Text provides meaning independent of color)

### Redundant Cues

Provide multiple ways to perceive important information:

**Status Messages**
- Color + icon + text
- Example: Green checkmark + "Success: Changes saved"

**Required Fields**
- Asterisk + "required" label + error on submission
- Example: "Email address *" with note "* Required field"

**Error States**
- Color + icon + error message + border
- Example: Red border + error icon + "Email must include @"

**Links vs Plain Text**
- Prefer a persistent non-color distinction, such as an underline, for inline links. With that distinction, 3:1 contrast against surrounding body text is not an additional universal requirement.
- [WCAG technique G183](https://www.w3.org/WAI/WCAG22/Techniques/general/G183) provides a sufficient approach for inline links distinguished only by color and lightness: at least 3:1 against surrounding text. Additional hover/focus cues can supplement this distinction, but are not an extra requirement of G183. Prefer a persistent cue for touch interfaces.
- Link text still needs the applicable text-to-background contrast. Have the UI/accessibility role verify the implementation.

---

## Forms and Input Accessibility

### Labels

**Always Visible**
- Don't hide labels on focus
- Don't use placeholder as only label
- Keep labels adjacent to fields

**Clear and Descriptive**
- "Name" is sufficient when its meaning is clear in context.
- Use "Full name" when the complete name is actually required.
- Add "as it appears on your ID" only when that requirement exists; a more restrictive label is not inherently more accessible.

### Instructions

**Provide Before Input**
- Explain requirements before user types
- Keep instructions visible as user completes field

**Be Specific**
- ❌ Vague: "Enter valid email"
- ✅ Specific: "Email must include @"
- ✅ Example: "Email (you@example.com)"

### Error Messages

**Pattern: [What's wrong]. [How to fix].**
- ❌ "Invalid"
- ❌ "Error"
- ✅ "Email must include @"
- ✅ "Password must be at least 8 characters"

**Timing**
- Follow the form's UX model: validate after meaningful completion/blur or on submission, without treating exploration or incomplete typing as an error.
- On failed submission, expose errors and move focus appropriately to an error summary or the first invalid field, according to the platform and form pattern.
- Live hints can explain requirements; keep them distinct from error warnings, and update an existing error as the user corrects it.

See [NN/g's error-message guidelines](https://www.nngroup.com/articles/error-message-guidelines/) for severity and premature-validation guidance.

**Location**
- Place error message near the field (above or below)
- Ensure screen readers announce error with field label
- Keep relevant guidance available while correcting input; clear or update errors once they no longer apply

---

## Writing for Translation

### Keep It Simple
- Prefer clear sentences with explicit meaning; brevity alone does not guarantee translation accuracy
- Avoid unnecessary grammatical complexity and ambiguous references
- Preserve domain terms when they are more precise than a generic alternative

### Preserve Message Contracts
- Write complete translatable messages rather than concatenating sentence fragments; word order and grammar vary by locale.
- Preserve named placeholders and their types or meanings when editing an existing string. Include translator context and sample values when useful; coordinate contract changes with implementation rather than silently renaming variables.
- Use the localization system's plural/select variants when wording depends on count or another value; do not build English-only suffixes such as "item(s)". Provide the variants required by the target locale and supported message format.
- Format dates, times, numbers, and currencies through locale-aware mechanisms. Clarify the intended time zone or currency when it affects the decision, rather than inventing a fixed textual format.
- In Flutter, use the project's existing localization setup. See [Flutter internationalization](https://docs.flutter.dev/ui/internationalization) for placeholders, plural/select messages, translator descriptions, and value formatting; generation and wiring belong to implementation.

### Review Culturally-Specific References
- ❌ "Home run" (baseball reference)
- ❌ "The ball is in your court" (idiom)
- ❌ "During the holidays" (varies by culture)
- ✅ Prefer universal concepts when a cultural reference would exclude or confuse the audience

### Plan for Text Expansion
Text can expand substantially in translation, especially short UI strings. The amount depends on the source string, target language, script, and rendered glyph widths; a language-wide percentage cannot establish that a particular label fits. See [W3C's text-size guidance](https://www.w3.org/International/articles/article-text-size.en.html).

**Design Implications:**
- Let buttons, titles, and helper text wrap or grow where possible; avoid fixed-width assumptions and truncation that hides meaning.
- Test with actual translations for supported locales at relevant text sizes and screen widths. Before translations exist, use deliberately long sample strings to expose layout constraints, then replace those samples with real strings for final review.

### Gender-Neutral Language
- In English, use "they/them" for unknown subjects where appropriate; choose natural inclusive wording for each target language rather than translating pronoun rules mechanically
- Avoid gendered job titles
  - ❌ "Policeman" → ✅ "Police officer"
  - ❌ "Stewardess" → ✅ "Flight attendant"
- Structure sentences to avoid gender assumptions

---

## High-Stress Context Accessibility

Users experiencing stress, frustration, or urgency have reduced cognitive capacity.

### Error Messages
- **Be immediately clear**: State the problem upfront
- **Provide quick recovery**: One-step solution when possible
- **Avoid blame**: Never use judgmental language
- **Stay calm**: Reassuring tone without being condescending

### Time-Sensitive Actions
- **Clear deadlines**: Specific times, not "soon"
- **Visible countdown**: "5 minutes remaining"
- **Obvious actions**: Bold, clear CTAs

### High-Stakes Decisions
- **Transparent consequences**: "You'll lose all data"
- **Reversibility**: State if action can be undone
- **Easy exit**: Clear "Cancel" or "Go back" options

---

## Testing for Accessibility

### Automated Tools
- **WAVE**: Web accessibility evaluation tool
- **axe DevTools**: Browser extension for accessibility testing
- **Lighthouse**: Built into Chrome DevTools

### Manual Testing

**Screen Reader Test**
- Turn on VoiceOver (iOS/macOS), TalkBack (Android), or NVDA (Windows), as applicable
- Navigate with that assistive technology's gestures or commands; separately test keyboard/focus navigation where supported
- Verify all content is announced meaningfully
- Check that error messages are clear when announced

**Readability Test**
- Hemingway Editor: Highlights complex sentences
- Readable.com: Multiple readability scores
- Microsoft Word: Flesch-Kincaid scoring

**Color Contrast Test**
- WebAIM Contrast Checker
- Under WCAG 2.2 SC 1.4.3, verify at least 4.5:1 for normal text and 3:1 for large-scale text (at least 18pt, or 14pt bold), with the criterion's applicable exceptions
- Assess non-text information needed to identify controls and states under [SC 1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html); its 3:1 rule is not a requirement for every decorative border or UI element

**Keyboard Navigation Test**
- Unplug your mouse
- Complete all tasks using only keyboard
- Verify all interactive elements are reachable
- Check that focus order is logical

---

## Quick Reference Checklist

### Before Publishing Any UX Text

- [ ] All interactive elements have clear, descriptive labels
- [ ] Accessible names contain their visible text labels, and error associations are verified in the implementation
- [ ] Links describe destination ("View pricing" not "Click here")
- [ ] Error messages are specific and include recovery when user action is available
- [ ] Color is not the only indicator of meaning
- [ ] Text has sufficient contrast (respecting standard WCAG thresholds depending on size/weight)
- [ ] Sentence length is appropriate for the audience and task; long text is easy to scan
- [ ] Reading level is appropriate for audience
- [ ] Any idioms, metaphors, or cultural references fit the audience and do not harm comprehension, accessibility, or localization
- [ ] Required fields are marked with more than just color
- [ ] Form instructions appear before input fields
- [ ] Success and error states include text, not just icons
- [ ] Dynamic and translated messages preserve placeholders, required variants, and locale-specific formatting

---

## Resources

### WCAG Guidelines
- [WCAG 2.2 Quick Reference](https://www.w3.org/WAI/WCAG22/quickref/)
- [Understanding WCAG Success Criteria](https://www.w3.org/WAI/WCAG22/Understanding/)

### Testing Tools
- [WAVE Web Accessibility Evaluation Tool](https://wave.webaim.org/)
- [Hemingway Editor](http://hemingwayapp.com/)
- [WebAIM Contrast Checker](https://webaim.org/resources/contrastchecker/)

### Plain Language
- [PlainLanguage.gov](https://www.plainlanguage.gov/)
- [Readable.com](https://readable.com/)
- [NN/g: Plain language for experts](https://www.nngroup.com/articles/plain-language-experts/) — retain precise domain terms while keeping the surrounding language clear
- [NN/g: Readability and comprehension](https://www.nngroup.com/articles/legibility-readability-comprehension/) — readability formulas are approximate aids, not user-comprehension measurements
- [Microsoft: Readability statistics](https://support.microsoft.com/en-us/office/get-your-document-s-readability-and-level-statistics-85b4969e-e80a-4777-8dd3-f7fc3c8b3fd2) — Flesch-Kincaid grade interpretation and language limitations

### Screen Readers
- VoiceOver (Mac/iOS): Built-in
- NVDA (Windows): Free download
- JAWS (Windows): Commercial

---

**Remember**: Accessibility isn't a feature—it's a baseline requirement. Writing accessibly makes your product better for everyone, not just users with disabilities.
