# Onboarding Flow Template

Use this template to write content for an onboarding experience defined with the UX-principles role. Reuse the product's voice and include only steps that help users reach value; contextual guidance or direct entry may be sufficient.

## Contents

- [Onboarding Principles](#onboarding-principles)
- [Core Flow Structure](#core-flow-structure)
- [Template: Welcome Screen](#template-welcome-screen)
- [Template: Account Setup](#template-account-setup)
- [Template: Feature Introduction](#template-feature-introduction)
- [Template: First Success / Completion](#template-first-success--completion)
- [Onboarding Step Checklist](#onboarding-step-checklist)
- [Content Patterns by Step Type](#content-patterns-by-step-type)
- [Tone Variations](#tone-variations)
- [Multi-Screen Flow Example](#multi-screen-flow-example)
- [Common Mistakes to Avoid](#common-mistakes-to-avoid)
- [Quick Flow Builder](#quick-flow-builder)
- [Testing Your Onboarding](#testing-your-onboarding)

## Onboarding Principles

1. **Show value early** — Help users succeed in their first session
2. **Progressive disclosure** — Don't overwhelm with all features at once
3. **Optional whenever possible** — Let users skip and explore
4. **Confirm real progress** — Acknowledge meaningful completed actions proportionally; skipped or pending actions are not successes
5. **Be concise** — Users want to start using the product, not read about it

## Core Flow Structure

One possible structure, not a required sequence:

```
Welcome → Setup → First Success → Next Steps
```

Omit unnecessary screens and postpone nonessential setup. Use contextual tips when they serve the task better than a separate tutorial. [Apple's onboarding guidance](https://developer.apple.com/design/human-interface-guidelines/onboarding) supports optional, brief instruction and learning through use; it does not prescribe a universal screen count.

Each step should answer:
- **Where am I?** (Progress/orientation in a multi-step flow)
- **What do I do here?** (Clear instruction)
- **Why does this matter?** (Benefit to user)
- **Can I skip this?** (Clear exit for optional steps; explain required steps)

## Template: Welcome Screen

**Purpose**: Orient user and set expectations

```
**Headline**: [Welcome + value proposition]
**Body**: [2-3 benefits, bulleted]
**Primary CTA**: [Get started action]
**Secondary CTA**: [Sign in, if applicable]
```

**Example:**
```
**Headline**: Welcome to TaskFlow
**Body**: 
• Organize projects with your team
• Track progress in real time  
• Keep track of deadlines

**Primary CTA**: Create account
**Secondary CTA**: Sign in
```

---

## Template: Account Setup

**Purpose**: Collect essential information only

```
**Title**: [Action-oriented title]
**Body**: [Why this information is needed]
**Fields**: [Minimum required fields]
**Primary CTA**: [Continue/Next action]
**Secondary CTA**: [Skip, if truly optional]
```

**Example when an account enables cross-device access and guest use is supported:**
```
**Title**: Create your account
**Body**: Access your projects across devices.

**Fields**:
- Email  
- Password

**Primary CTA**: Create account
**Secondary CTA**: Continue as guest
```

**Best practices:**
- Only ask for what you absolutely need now
- Explain non-obvious requests and requirements
- Use smart defaults when possible
- Allow skipping optional steps

---

## Template: Feature Introduction

**Purpose**: Teach one feature at a time through action

```
**Title**: [Feature name + benefit]
**Body**: [Brief explanation, 1-2 sentences]
**Visual**: [Screenshot or illustration]
**Primary CTA**: [Action to try the feature]
**Secondary CTA**: Skip / Next
**Progress**: [X of Y steps]
```

**Example:**
```
**Title**: Create your first project
**Body**: Projects help you organize related tasks and collaborate with your team.

[Visual: Screenshot of project view]

**Primary CTA**: Create project
**Secondary CTA**: Skip for now
**Progress**: Step 2 of 4
```

**Best practices:**
- Show, don't tell (use visuals)
- Let users try immediately
- Keep explanations concise (roughly 20 words or fewer as a guide)
- Allow skipping when the step is optional and skipping doesn't prevent required, safe, or compliant use of the product. Required setup — identity verification, legal consent, security steps like MFA enrollment where the product mandates it — may legitimately be non-skippable; make that reason clear rather than skipping silently.

---

## Template: First Success / Completion

**Purpose**: Confirm a verified first success and offer a useful next action when appropriate

```
**Title**: [Accurate, proportional completion statement]
**Body**: [What they accomplished + what's possible next]
**Primary CTA**: [Next natural action]
**Secondary CTA**: [Alternative or exit to product]
```

**Example:**
```
**Title**: You're all set!
**Body**: You created your first project. Ready to invite your team?

**Primary CTA**: Invite team members
**Secondary CTA**: Explore on my own
```

**Best practices:**
- Use exclamation points sparingly; there is no universal per-flow quota
- Make the celebration feel earned
- Show this copy only after the named outcome is confirmed; provide neutral continuation for a skipped step and appropriate feedback for pending or failed work
- Suggest logical next step
- Provide exit to main product

---

## Onboarding Step Checklist

For each step in your onboarding flow, verify:

- [ ] **Single focus** — One action or concept per step
- [ ] **Clear value** — User knows why this matters
- [ ] **Actionable** — User knows exactly what to do
- [ ] **Skippable** — Optional steps can be skipped; required steps are explained
- [ ] **Progress visible** — Multi-step flows provide appropriate orientation
- [ ] **Concise** — Body text roughly 30 words or fewer as a guide
- [ ] **Appropriate tone** — Encouraging without being patronizing
- [ ] **Truthful branches** — Completion, skip, pending, and failure messages match their actual triggers

## Content Patterns by Step Type

### Welcome/Introduction
**Pattern**: "Welcome to [Product]. [Do X to achieve Y]."

Examples:
- "Welcome to Notion. Create beautiful docs, wikis, and projects."
- "Welcome to Figma. Design, prototype, and collaborate in real time."

### Permission Request

Permissions are not a default onboarding-collection step. Request each one at
the point of need, when the user invokes the feature that requires it. Explain
the specific benefit or purpose when it helps the user understand the request,
and use an accurate platform purpose string. Do not add a pre-permission screen
that merely imitates or duplicates the native prompt.

**Pattern when an explanation is useful**: "[Specific purpose/benefit]. [Permission needed]."

Examples of feature context and purpose copy—not extra interstitial screens:
- Feature setting: **Shipment alerts**; helper text: "Get notified when your order ships." Request native notification permission after the user enables it.
- Feature action: **Scan document**; purpose string where the platform uses one: "Use your camera to scan documents." Request camera access when the user invokes the action.

### Feature Tutorial
**Pattern**: "[Action]. [Brief benefit]."

Examples:
- "Add your first task. Keep track of your work and deadlines."
- "Create a workspace. Collaborate with your team in one place."

### Completion
**Pattern**: "[Celebration]! [What's now possible]. [Optional: Next step]"

Examples:
- "You're ready to go! Start creating, or invite teammates to collaborate."
- "Setup complete! Your workspace is ready for your team."

## Tone Variations

### Professional/B2B
```
**Title**: Set up your workspace
**Body**: Add team members and create your first project.
**CTA**: Continue setup
```

### Consumer/Casual
```
**Title**: Let's get you started!
**Body**: Choose your preferences to personalize the app.
**CTA**: Let's go
```

### Technical/Developer
```
**Title**: Configure your environment
**Body**: Connect your repository to start deploying.
**CTA**: Connect repo
```

## Multi-Screen Flow Example

Illustrative flow for an app where optional preferences affect editing suggestions. Use it only when those steps serve the product's UX intent; the numbers are not a target for other apps.

### Screen 1: Welcome
```
**Welcome to WriteRight**

Write better, faster with AI-powered editing.

• Fix grammar instantly
• Improve clarity and tone
• Write with confidence

[Get started]
```

### Screen 2: Setup
```
**What brings you to WriteRight?** (2 of 4)

Select all that apply:
□ Business writing
□ Creative writing  
□ Student papers
□ Personal projects

[Continue] [Skip]
```

### Screen 3: First Action
```
**Try it out** (3 of 4)

Paste a draft to get editing suggestions.

[Text input box]

[Analyze my writing] [Skip]
```

### Screen 4: Continue After the Optional Action

After analysis finishes successfully and suggestions are available:
```
**Suggestions ready**

Review the suggested edits and choose what to keep.

[Review suggestions] [Start writing]
```

If the user skips the action, continue directly to the editor without a success claim. While analysis is pending, show its actual status; on failure, explain that suggestions could not be loaded and offer retry only when supported. Do not advance automatically to completion. A completed analysis with no suggestions should state that result without claiming the writing is perfect or improved.

## Common Mistakes to Avoid

❌ **Unnecessary steps**: Mandatory welcome, setup, or feature screens that do not help the current task
✅ **Focused flow**: Only necessary steps to first value, with optional or contextual guidance where useful

❌ **Feature dump**: "Here are 47 things you can do!"
✅ **Progressive disclosure**: One key feature at a time

❌ **No skip option**: Forcing users through every screen
✅ **Respect choice**: Skip available for optional features

❌ **Unverified success**: "You improved your writing" after the user skips analysis
✅ **Accurate state**: Offer the editor directly after skipping; confirm only outcomes that actually occurred

❌ **Corporate speak**: "Facilitate enhanced productivity"
✅ **Plain language**: "Get more done"

## Quick Flow Builder

Use this to draft content for the necessary steps; do not add screens to fill the template:

**Product name:**
**Core value (one sentence):**
**Essential setup, if any, and why it is needed now:**
**First user action that shows value:**
**Guidance needed at that action, if any:**
**Verified success and any useful next step:**
**Optional steps and destination when skipped:**

**Draft flow:**
[Entry] → [Necessary setup or contextual guidance, if any] → [First useful action] → [Actual result]

## Testing Your Onboarding

Questions to answer:
1. Is onboarding as short as the task allows, and have you measured time to first value?
2. Do users achieve something meaningful in their first session?
3. Can users skip optional steps without confusion?
4. Is the tone encouraging without being condescending?
5. Does each screen have a single, clear purpose?
6. Do all applicable result, skip, pending, and failure branches convey only what actually happened?
