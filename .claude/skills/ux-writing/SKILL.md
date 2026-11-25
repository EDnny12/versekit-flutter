---
name: ux-writing
description: Write, edit, or audit accessible interface copy for mobile apps and other digital products, including labels, errors, empty states, onboarding, and conversational UI. Use for final wording, terminology, voice and tone, and localization-ready content. Coordinate interaction decisions with UX principles and visual or widget implementation with the project's UI skill.
---

# UX Writing

Write clear, concise, user-centered interface copy (UX text/microcopy) for digital products and experiences. This skill provides frameworks, patterns, and best practices for creating text that helps users accomplish their goals.

## When to Use This Skill

Use this skill when:
- Writing interface copy (buttons, labels, titles, messages, forms)
- Editing existing UX text for clarity and effectiveness
- Creating error messages, notifications, or success messages
- Writing content for conversational flows or onboarding experiences
- Establishing voice and tone for a product
- Auditing product content for consistency and usability

## Scope and Coordination

- Own final wording, terminology, voice, tone, and content requirements for accessibility and localization. Preserve the product's existing vocabulary, voice, supported locales, and string contracts before introducing new conventions.
- Use `principles-ux-ui` for interaction intent, states, recovery, and flow decisions, and `flutter-ui-ux` for Flutter components, layout, semantics, and visual implementation, when available; otherwise use the project's equivalents. Templates illustrate content for those decisions, not required screens or widgets. Raise an interaction issue when wording alone cannot resolve it.
- For an implementation request, continue through the relevant skills to deliver the requested result; these boundaries do not require separate agents or stopping after a copy handoff. A focused copy edit does not require a full UX redesign.
- Match wording to verified behavior: causes, completion, deadlines, data safety, and available actions must be supported. In Flutter, map domain failures to localized presentation messages using the existing architecture; do not put UI copy in domain contracts or expose raw exceptions.
- Follow the target language, applicable platform conventions, and established product style. The English examples use sentence case as an illustrative default; Apple button conventions may use title-style capitalization. Neither casing nor English grammar rules are universal requirements across locales.

## Core UX Writing Principles

### The Four Quality Standards

Every piece of UX text should be:

1. **Purposeful** — Helps users achieve their goals; supports product and business goals without misleading users or obstructing their choices
2. **Concise** — Uses the fewest words possible without losing meaning
3. **Conversational** — Sounds natural and human, not robotic
4. **Clear** — Unambiguous, accurate, and easy to understand

### Key Best Practices

**Conciseness**
- Aim for roughly 40-60 characters per line as a readability starting point — the actual limit is set by the available UI space and how the text wraps there, not a fixed count
- Every word must have a job
- Break dense text into scannable chunks
- Front-load important information

**Clarity**
- Use plain language for every audience, preserving useful domain terms for experts without adding unnecessary linguistic complexity
- Avoid unnecessary or unexplained jargon and idioms. Use established domain terminology when it matches the users' expertise and mental model
- Use consistent terminology throughout
- Choose meaningful, specific verbs

**Conversational Tone**
- Write how you speak
- Rely primarily on active voice for clarity, using passive voice only when it improves focus or flow
- Include prepositions and articles
- Avoid robotic phrasing

**User-Centered**
- Focus on user benefits, not features
- Anticipate and answer user questions
- Reach for second-person ("you") language when it makes the text clearer or more natural — not as a requirement in every string
- Match user's language and mental models

## UX Text Patterns

Apply these common patterns for interface elements.

### Titles
- **Purpose**: Orient users to where they are
- **Format**: Noun phrases for destinations or categories; action phrases for task instructions. Apply the product's locale and platform style.
- **Types**: Brand titles, content titles, category titles, task titles
- **Examples**: "Account settings", "Your library", "Create new post"

### Buttons and Links
- **Purpose**: Enable users to take action
- **Format**: Prefer an active, specific verb for the action being taken (`[Verb] [object]`, e.g. "Save changes", "Delete account", "View details"). Conventional, context-clear labels like "Done", "Next", "Continue", or "Back" are fine where the surrounding flow already makes the action obvious, and platform/domain conventions win when they're clearer than a generic verb-object pair.
- **Avoid**: Ambiguous labels like "Click here" or contextless "Submit"

### Error Messages
- **Purpose**: Explain the problem and help users recover when action is available
- **Format**: Clear, specific, and appropriate to the context
- **Pattern**: `[What failed]. [Verified useful cause, if known]. [Recovery step, when available].`

**Error Message Types**

**Validation Errors (Inline)**
- Show errors after meaningful input completion or attempted submission; do not warn on untouched fields or incomplete typing before the user has had a reasonable chance to provide a value
- Brief, specific guidance to correct input
- Pattern: `[Field] [specific requirement]`
- Examples:
  - "Email must include @"
  - "Password must be at least 8 characters"
  - "Choose a date in the future"
- Timing: Follow the form's interaction model: completion/blur or submission as appropriate. Live requirement hints and updates while correcting an existing error should help without premature warnings.
- Location: Below or beside the field

**Operation Errors**
- Show when local or backend operations fail and the result matters to the user's task
- Explain what happened and, when the cause is known, verified, and useful to the user, explain why. Never guess at a technical cause.
- Pattern: `[Action failed]. [Verified/useful cause, if known]. [Recovery step, when available].`
- Examples:
  - "Payment failed. Your card was declined. Try a different payment method."
  - "Couldn't save changes. Connection lost. Reconnect and try again."
  - "Upload failed. File is too large. Choose a file under 10MB."
- Timing: Immediately after failure
- Presentation: Match severity and scope with the UX/UI skills. Inline feedback or a banner may suffice; reserve modal interruption for issues requiring immediate attention. A failed background refresh should preserve useful loaded content with appropriate feedback.

**Blocking Errors**
- Prevent use of the affected feature or app only when it truly cannot continue until resolved
- Clear explanation of blocker and resolution
- Pattern: `[What's blocked]. [Verified cause, if useful]. [Available next step, if any].`
- Examples:
  - "Update required. This version is no longer supported. Update now to continue."
  - "Subscription expired. Your account is paused. Renew subscription to restore access."
  - "Verification needed. Confirm your email to access features. Check your inbox."
- Timing: On app launch or feature access
- Presentation: Explain the blocker within its actual scope; the UX/UI skills determine the suitable surface

**Permission Requests**
- Request permission at the point of need, in the feature context that requires it
- Explain the specific user benefit or purpose when that context alone does not make the need clear, and use accurate platform purpose strings
- Pattern when an explanation helps: `[Specific purpose/benefit]. [Permission needed].`
- Examples of feature context and purpose copy—not separate pre-permission screens:
  - Feature setting: "Order updates"; helper text: "Get notified when orders ship." Request notification permission after the user enables it.
  - Feature action: "Find nearby stores"; purpose string where the platform uses one: "Use your location to find nearby stores."
  - Feature action: "Record voice note"; purpose string where the platform uses one: "Use your microphone to record voice notes."
- Do not add a pre-permission screen merely to imitate or repeat the native system prompt; use one only when platform guidance or genuinely necessary context calls for it
- Do not request unrelated permissions early just to collect them during onboarding
- Timing: When the user invokes the feature that needs access
- Location: In context of the feature

**What to Avoid**
- Technical codes without explanation ("Error 403")
- Accusatory language or unexplained validation jargon; "invalid" is not inherently blameful, but useful correction guidance is usually clearer
- Robotic tone ("An error has occurred")
- Dead ends when a recovery path is needed or available
- Generic messages when the failed action is known; if the cause is unknown, state what failed without guessing why

### Success Messages
- **Purpose**: Confirm action completion
- **Format**: Confirm a verified completed outcome, specific and proportional to the task. Distinguish pending, skipped, and failed actions from success. Past tense often fits ("Changes saved"), but let context decide.
- **Pattern**: `[Action] [result/benefit]`
- **Examples**: "Changes saved", "Email sent", "Profile updated"

### Empty States
- **Purpose**: Guide users when content is absent
- **Types**: First-use, user-cleared, no search results, filtered-to-nothing, purely informational — each calls for different content. Access restrictions and blockers need distinct unavailable-state wording.
- **Format**: Explain why it's empty only when that information is useful or not already clear, and include a call to action only when there's a meaningful next step. A first-use empty state usually wants one ("No projects yet. **Create project**"); a user-cleared state ("Inbox zero!") or a purely informational one ("No alerts") often needs neither an explanation nor a CTA.
- **Example**: "No messages yet. Start a conversation to connect with your team."
- A successful query with no matches is not an error. A loading failure or unavailable access does not establish that content is empty; describe the actual state.

### Form Fields
- **Labels**: Clear noun phrases describing input ("Email address", "Phone number")
- **Instructions**: Prefer clear action language; explain why information is needed when that context helps the user understand or decide
- **Placeholder**: Use sparingly, only for standard inputs like "name@example.com"
- **Helper text**: Static, on-demand, or automatic based on importance

### Notifications
- **Purpose**: Deliver timely, valuable information
- **Types**: Action-required (intrusive), Passive (less intrusive)
- **Format**: Clear, specific title + contextual description; use a verb-first title when action is required
- **Example**: "Update required. Install the latest version to continue."

## Voice and Tone

### Voice (Consistent Brand Personality)
Voice is the consistent personality of the product. Reuse an established voice; when one is needed, define it using:
- **Concepts**: 3-5 key brand principles/values
- **Voice characteristics**: Descriptive adjectives for each concept
- **Do/Don't examples**: Concrete examples showing voice in action

See [references/voice-chart-template.md](references/voice-chart-template.md) when creating or refining a voice chart.

### Tone (Adaptive to Context)
Tone is how voice adapts to specific situations. While voice remains constant, tone shifts based on user context and emotional state.

**Tone Variables**
- **Purpose**: Why user is seeing this text (information, action, confirmation)
- **Context**: What user is trying to do (learning, completing task, recovering from error)
- **Emotional state**: How user likely feels (frustrated, excited, confused, cautious)
- **Stakes**: Impact of the action (low: changing theme, high: deleting account)

**Tone Adaptation by User Emotional State**

**Frustrated** (errors, failures, blockers)
- Empathetic and solution-focused
- Acknowledge the problem without blame
- Provide a clear recovery path when user action is available
- Example: "Payment failed. Your card was declined. Try a different payment method."

**Confused** (first use, complex features)
- Patient and explanatory
- Break down steps clearly
- Provide context and guidance
- Example: "Connect your bank to see spending insights. We'll guide you through it."

**Confident** (routine tasks, return visits)
- Efficient and direct
- Minimal explanation
- Quick confirmation
- Example: "Saved"

**Cautious** (high-stakes actions, data loss)
- Serious and transparent
- Clear consequences
- Respectful of user's decision
- Example: "Delete account? You'll lose all data and this can't be undone."

**Successful** (completions, achievements)
- Positive and encouraging
- Proportional to achievement
- Brief celebration
- Example: "Profile updated. Your changes are live."

**Tone Adaptation by Content Type**

**Error messages**: Empathetic, reassuring, solution-focused
- Never blame user
- Explain what happened
- Provide a clear next step when user action is needed or available

**Success messages**: Positive, specific, encouraging
- Confirm what happened
- Proportional to action importance
- Brief and clear

**Instructions**: Clear, direct, helpful
- Front-load key action
- Explain why when needed
- Use simple steps

**Onboarding**: Inviting, encouraging, concise
- Welcome without overwhelming
- Focus on value
- Celebrate early wins

**Confirmations**: Serious, transparent, respectful
- Clear about consequences
- No manipulation
- Easy to back out

**Empty states**: Adapt tone and content to the empty-state type
- Explain why it is empty only when that information is useful or not already clear
- Provide a CTA only when a meaningful next action exists
- Use an encouraging tone when it fits the context; purely informational, user-cleared, or system-normal states may need no explanation, CTA, or encouragement

## Editing Process

Edit UX text in four phases:

### Phase 1: Purposeful
- Does text help user achieve their goal?
- Does it support relevant product objectives while preserving truthful information and user choice?
- Is value to user clear?
- Are concerns anticipated and addressed?

### Phase 2: Concise
- Remove unnecessary words
- Combine redundant information
- Ensure every word earns its space
- Front-load important concepts

### Phase 3: Conversational
- Read aloud—would you say this?
- Use active voice (unless passive is clearer)
- Include natural connecting words
- Avoid corporate jargon

### Phase 4: Clear
- Use specific, accurate verbs
- Maintain consistent terminology
- Use readability tools as optional editorial aids for suitable languages and text lengths, not as proof of comprehension
- Ensure unambiguous meaning

## Workflow

1. **Understand context**
   - User goals and needs
   - Relevant product objectives and existing UX intent
   - Verified states, available actions, and technical constraints
   - Existing voice, terminology, platform conventions, locales, and localization placeholders
   - Emotional state of user

2. **Draft content**
   - Start with conversation (what would you say?)
   - Apply appropriate pattern
   - Consider voice and tone
   - Front-load important information

3. **Edit iteratively**
   - Phase 1: Purposeful
   - Phase 2: Concise
   - Phase 3: Conversational
   - Phase 4: Clear

4. **Test and measure**
   - Review with team
   - Test with users when possible
   - Measure task completion, comprehension
   - Iterate based on feedback
   - For changed states, review the relevant success, pending, failure, and skip paths; confirm each message matches its trigger
   - For localization, preserve complete messages and placeholder/plural contracts; use the [translation guidance](references/accessibility-guidelines.md#writing-for-translation) when drafting dynamic or translated content

## Accessibility in UX Writing

Writing accessible content helps more users, including those using assistive technology, understand and interact with your product.

### Core Accessibility Principles

**Screen Reader Optimization**
- Ensure every interactive element has a meaningful accessible name in context. Reuse the visible label/system semantics when they're already sufficient (a lone "Submit" button on a single-purpose form is often fine as-is); add or override semantics for custom or ambiguous controls (e.g., an icon-only button, or several "Submit" buttons on one screen) when needed.
- When a visible text label exists, the accessible name must contain that label, preferably at its start, so voice-control users can speak what they see (WCAG 2.5.3).
- Write descriptive link text ("Read pricing details" not "Click here")
- Write errors that make sense with their field labels; require the implementation to associate them programmatically and verify announcements with the target screen reader
- Use platform-appropriate accessibility semantics when visual context alone is insufficient. Use ARIA on the web; use the platform/framework semantics APIs for native applications (for example Flutter Semantics).

**Cognitive Accessibility**
- Use 8-14 words per sentence as a helpful heuristic for high comprehension (avoiding rigid word limits if clarity requires more).
- Break complex information into scannable chunks
- Use clear headings and logical hierarchy
- Provide consistent, predictable patterns

**Multi-Modal Communication**
- Don't rely on color alone to convey meaning
- Convey status in text; icons and color can reinforce it (for example, "Error: Email required" beside an error icon)
- Give informative images and icon-only controls purpose-based text alternatives; mark decorative or already-described visuals so assistive technology skips them (see [SC 1.1.1](https://www.w3.org/WAI/WCAG22/Understanding/non-text-content.html))
- Meet WCAG contrast requirements: under WCAG 2.2 SC 1.4.3, normal text needs at least 4.5:1 and large-scale text (≥18pt, or ≥14pt bold) needs at least 3:1; non-text UI components have their own criteria. Detailed visual implementation is a UI/accessibility-skill concern, not a copy one.

**Plain Language for All**
- Calibrate reading level to the audience — a 7th-8th grade level is a reasonable starting point for general-audience products, but validate against your actual users and content rather than treating it as a fixed target
- Define technical terms when first used
- Use idioms, metaphors, and cultural references only when the audience understands them and the established product voice genuinely calls for them; otherwise avoid them when they reduce comprehension, accessibility, translation quality, or localization fit
- Use common, everyday words

### Accessible Pattern Examples

**Buttons**
- ❌ Poor: "Submit" (if context is ambiguous or missing for screen readers)
- ✅ Good: "Submit application"

**Links**
- ❌ Poor: "Click here for more information"
- ✅ Good: "Read our privacy policy"

**Error Messages**
- ❌ Poor: Red text showing "Invalid"
- ✅ Good: "Error: Email must include @" (with error icon)

**Form Labels**
- ❌ Poor: Placeholder-only fields
- ✅ Good: Visible label + optional placeholder

## UX Text Benchmarks

Use these heuristics to guide effective UX text. Prioritize clarity, context, localization, accessibility, and user testing over rigid numerical limits.

### Sentence Length Starting Points

These are starting heuristics to draft from, not acceptance criteria — clarity, context, available UI space, audience expertise, and (when you have it) user-testing evidence all outrank hitting a specific word count.

**By Content Type**
- **Buttons/CTAs**: 2-4 words is a typical range; longer is fine when the extra word(s) remove real ambiguity
- **Titles**: roughly 3-6 words / up to ~40 characters as a guide, more if the screen's information architecture genuinely needs it
- **Error messages**: roughly 12-18 words (including the solution) as a rough guide
- **Instructions**: roughly 14-20 words as a guide; break into steps rather than cramming past that
- **Body copy**: roughly 15-20 words per sentence on average
- **Notifications**: roughly 10-15 words for title + body

**Comprehension Heuristics**
- Short sentences (roughly 8-14 words) tend to be easier to scan and comprehend quickly
- Comprehension tends to drop as sentences get longer or more syntactically complex — beyond roughly 25 words is a reasonable point to look for ways to split the sentence, not a hard ceiling
- These are general readability heuristics, not measured comprehension-rate research specific to any product's copy — validate with real user testing when the stakes justify it

### Character and Line Length

**Illustrative Ranges**

Actual limits should come from the UI space available and how the text wraps there; the ranges below are a reasonable starting point when you don't yet have that constraint in front of you.
- **Line length**: roughly 40-60 characters is a commonly cited readability sweet spot for body text
- **Button labels**: roughly 15-25 characters
- **Page titles**: roughly 30-50 characters
- **Notification titles**: roughly 35-45 characters

### Reading Level Guidelines

Flesch-Kincaid grade levels describe English text using US school grades; do not transfer them directly to Spanish or other languages, or treat scores for isolated labels as a comprehension test. Use language-appropriate review and in-context testing. Expert vocabulary can be necessary; higher linguistic complexity is not a goal.

**By Audience** — treat these as audience-appropriate starting points, not requirements; confirm with real users and adjust to your product's actual audience and content
- **General public**: roughly 7th-8th grade (Flesch-Kincaid) as a starting point
- **Professional tools**: roughly 9th-10th grade
- **Technical products**: roughly 10th-11th grade
- **Specialized fields**: roughly 11th-12th grade, only when the audience expects and benefits from that level of precision

**Testing Tools**
- Hemingway Editor: Highlights complex sentences
- Readable.com: Provides multiple readability scores
- Microsoft Word: Built-in Flesch-Kincaid scoring

## Common Mistakes to Avoid

- Using passive voice excessively
- Ambiguous or generic button labels when specificity is needed
- Blaming users in error messages
- Overly clever humor in serious contexts
- Inconsistent terminology
- Hidden instructions or explanations
- System-oriented language vs. user language
- Too many words (not concise enough)
- Robotic, corporate tone
- Relying on color alone for meaning
- Writing inaccessible link text ("Click here")

### Avoiding Artificial Enthusiasm and Marketing Filler
Avoid vague claims, inflated adjectives, and empty filler that fails to communicate a concrete action or benefit. This restriction applies primarily to structural and static UI copy in both English and Spanish.

**What to Avoid in UI Copy (Empty Filler / AI Slop):**
- "Unlock your potential" / "Desbloquea todo tu potencial"
- "Experience a seamless journey" / "Disfruta de una experiencia fluida"
- "Elevate your workflow" / "Eleva tu productividad"
- "Supercharge your..." / "Potencia tu..."
- "Incredible features" / "Funcionalidades increíbles"
- "Experiencia increíble" / "Potencia tu experiencia"

*Note: Conversational assistants and conversational flows are governed by their own specific voice guidelines. While they should still avoid artificial enthusiasm and unnecessary filler, natural conversational phrasing (e.g., "Sure, I can help with...") is permitted in their context. The strict restriction against filler applies to structural UI.*

**What to Do Instead (Structural UI Copy):**
- State exactly what the feature does or what the user achieves.
- Use verbs that describe the actual task (e.g., "Create your first exchange" instead of "Embark on your gifting journey").
- Keep the tone helpful, human, and contextual to the product, avoiding the sound of a generic marketing brochure.

## Quick Reference

**Casing**: Follow the language, applicable platform convention, and product style; sentence case is the default in these English examples<br>
**Specific action labels when context needs them**: "Delete account"; conventional labels remain valid when clear<br>
**User-focused**: "Save time with shortcuts" (not "We offer shortcuts")  
**Specific verbs**: "Delete" (not "Remove" when permanently deleting)  
**Front-loaded**: "Password must be 8 characters" (not "Must be 8 characters for your password")

## Resources

Read only the resources relevant to the request:
- [Accessibility and localization](references/accessibility-guidelines.md): Names, errors, translation contracts, and validation responsibilities
- [Voice chart](references/voice-chart-template.md): Create or refine product voice when needed
- [Content usability checklist](references/content-usability-checklist.md): Review copy quality using editorial criteria
- [Detailed patterns](references/patterns-detailed.md): Compare wording across product voices
- [Before/after examples](examples/real-world-improvements.md): Understand the rationale behind edits and illustrative scores
- [Error template](templates/error-message-template.md): Draft messages for verified failures and available recovery
- [Empty-state template](templates/empty-state-template.md): Match absent-content messages to the actual state
- [Onboarding template](templates/onboarding-flow-template.md): Write content for the steps and branches the experience needs
- [Figma workflow](docs/figma-integration.md): Review design copy through supported MCP capabilities

Platform and research references: [Apple button labels](https://developer.apple.com/design/human-interface-guidelines/buttons), [NN/g error-message guidelines](https://www.nngroup.com/articles/error-message-guidelines/), and [NN/g on readability versus comprehension](https://www.nngroup.com/articles/legibility-readability-comprehension/). Apply each within its scope; editorial preferences and numerical heuristics are not universal empirical guarantees.
