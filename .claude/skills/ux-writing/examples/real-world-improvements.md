# Real-World UX Writing Improvements

This document shows illustrative UX text transformations scored against the
four quality standards: Purposeful, Concise, Conversational, and Clear. Scores
are comparative editorial judgments, not measured usability outcomes.

## Contents

- [E-commerce Checkout Error](#e-commerce-checkout-error)
- [SaaS Dashboard Empty State](#saas-dashboard-empty-state)
- [Mobile App Permission Request](#mobile-app-permission-request)
- [Account Deletion Confirmation](#account-deletion-confirmation)
- [Password Requirements](#password-requirements)
- [Newsletter Unsubscribe Confirmation](#newsletter-unsubscribe-confirmation)
- [File Upload Progress](#file-upload-progress)
- [Common Patterns Across These Improvements](#common-patterns-across-these-improvements)
- [Quick Self-Audit Questions](#quick-self-audit-questions)

## E-commerce Checkout Error

Scenario: The payment is confirmed unsuccessful and the product supports another attempt or payment method. An unknown or pending outcome requires different status copy, not an invitation to pay again.

### Before
"An error has occurred while processing your payment. Please try again later or contact customer support if the problem persists."

**Analysis:**
- **Purposeful**: 2/10 — Doesn't help user recover or understand next steps
- **Concise**: 4/10 — 20 words, vague timeframe ("later")
- **Conversational**: 4/10 — Robotic system-speak ("an error has occurred")
- **Clear**: 2/10 — What error? When is "later"? Why did it fail?

**Overall**: 3/10 — Poor user experience

### After
"We couldn't process your payment. Try again or use a different payment method."

**Analysis:**
- **Purposeful**: 9/10 — Provides meaningful recovery options
- **Concise**: 9/10 — 13 words, direct instructions
- **Conversational**: 9/10 — Natural language ("we couldn't")
- **Clear**: 9/10 — Specific problem and available actions

**Overall**: 9/10 — Excellent

**Why it works**: Users know exactly what failed and how to continue without the copy inventing a cause.

---

## SaaS Dashboard Empty State

Scenario: This is a first-use state, and connecting an account is the real,
available step that populates the dashboard.

### Before
"No data available."

**Analysis:**
- **Purposeful**: 2/10 — Doesn't explain why or guide next steps
- **Concise**: 10/10 — Very brief, but too brief
- **Conversational**: 5/10 — Cold and unhelpful
- **Clear**: 3/10 — Technically accurate but not helpful

**Overall**: 4/10 — Needs significant work

### After
"No data yet. Connect your account to see insights."

**Analysis:**
- **Purposeful**: 9/10 — Explains state and provides clear CTA
- **Concise**: 9/10 — 9 words, includes action
- **Conversational**: 8/10 — Friendly "yet" implies this is temporary
- **Clear**: 9/10 — Tells you exactly what to do

**Overall**: 9/10 — Excellent

**Why it works**: "Yet" creates expectation of future value, CTA is specific and actionable.

---

## Mobile App Permission Request

Scenario: The user taps **Find coffee nearby**, which is the point where the
feature needs location access. The app uses the native system permission UI
rather than imitating it with an extra pre-permission screen.

### Before
"Location access is needed for a better experience."
[Native system controls]

**Analysis:**
- **Purposeful**: 4/10 — Doesn't explain the actual use
- **Concise**: 7/10 — Short but vague
- **Conversational**: 5/10 — Generic system-oriented phrasing
- **Clear**: 5/10 — The requested resource is clear, but the purpose isn't

**Overall**: 5/10 — Adequate but could be better

### After
"Your location is used to find coffee shops near you."
[Native system controls]

**Analysis:**
- **Purposeful**: 9/10 — States the specific feature purpose
- **Concise**: 8/10 — Brief without becoming vague
- **Conversational**: 8/10 — Direct and natural
- **Clear**: 9/10 — Says exactly how location is used

**Overall**: 9/10 — Excellent

**Why it works**: The request occurs in context, the purpose string is
specific, and the native prompt retains ownership of the platform's choices.
Do not add an explanatory screen when the feature context and purpose string
already provide enough information.

---

## Account Deletion Confirmation

Scenario: Deletion has the consequences stated below. Preserve the product's actual deletion scope, retention, and reversibility when adapting the example.

### Before
"Are you sure you want to delete your account? This action cannot be undone. All your data will be permanently deleted."

**Analysis:**
- **Purposeful**: 6/10 — Warns of consequences but feels heavy-handed
- **Concise**: 5/10 — 21 words, some redundancy ("permanently deleted")
- **Conversational**: 5/10 — Somewhat robotic multiple sentences
- **Clear**: 7/10 — Consequences are clear

**Overall**: 6/10 — Adequate but could be improved

### After
"Delete your account? You'll lose all your data and this can't be undone."

**Analysis:**
- **Purposeful**: 8/10 — Clear warning without being preachy
- **Concise**: 9/10 — 13 words, no redundancy
- **Conversational**: 9/10 — Natural phrasing, contraction
- **Clear**: 9/10 — Consequences clearly stated

**Overall**: 9/10 — Excellent

**Why it works**: Question format engages user, contractions feel human, consequences clear without repetition.

---

## Password Requirements

Assume the product's validator already enforces the exact rules below. This
example improves how those requirements are presented; it does not recommend
or evaluate the underlying password policy.

### Before
"Password must contain at least 8 characters including uppercase letters, lowercase letters, numbers and special characters."

**Analysis:**
- **Purposeful**: 7/10 — Provides requirements but hard to scan
- **Concise**: 4/10 — 16 words in one dense sentence
- **Conversational**: 5/10 — List reads like technical documentation
- **Clear**: 6/10 — Complete info but overwhelming format

**Overall**: 5/10 — Adequate but not optimal

### After
"Use 8+ characters
Include uppercase and lowercase letters, a number, and a symbol"

**Analysis:**
- **Purposeful**: 9/10 — States the actual validation requirements
- **Concise**: 9/10 — Requirements are broken into scannable lines
- **Conversational**: 8/10 — Direct without sounding like a system error
- **Clear**: 9/10 — Preserves every requirement from the original

**Overall**: 9/10 — Excellent

**Why it works**: Two short lines are easier to scan, and the copy states the
actual rules without claiming that one checklist guarantees password strength.

---

## Newsletter Unsubscribe Confirmation

Scenario: Unsubscription is confirmed, and resubscribing from settings is supported.

### Before
"You have been successfully unsubscribed from our mailing list. You will no longer receive emails from us. Thank you for your participation."

**Analysis:**
- **Purposeful**: 4/10 — Overly formal for someone leaving
- **Concise**: 3/10 — 22 words, lots of redundancy
- **Conversational**: 3/10 — Corporate, stiff
- **Clear**: 7/10 — Message is clear but verbose

**Overall**: 4/10 — Needs work

### After
"You're unsubscribed. You can resubscribe anytime in your settings."

**Analysis:**
- **Purposeful**: 9/10 — Confirms action, offers easy reversal
- **Concise**: 10/10 — 9 words, direct
- **Conversational**: 10/10 — Casual, respectful
- **Clear**: 9/10 — Simple and actionable

**Overall**: 9/10 — Excellent

**Why it works**: Respects user's decision, provides exit ramp without guilt, uses contraction.

---

## File Upload Progress

### Before
"File uploading... Please wait."

**Analysis:**
- **Purposeful**: 5/10 — Shows status but does not identify the file or expose measurable progress when available
- **Concise**: 8/10 — Very brief
- **Conversational**: 5/10 — Somewhat robotic
- **Clear**: 6/10 — Basic info only

**Overall**: 6/10 — Adequate

### After
"Uploading report.pdf… 80%"

**Analysis:**
- **Purposeful**: 9/10 — Shows the filename and measured progress
- **Concise**: 9/10 — Brief status plus filename and percentage
- **Conversational**: 8/10 — Direct without filler
- **Clear**: 9/10 — Identifies the file and the determinate state

**Overall**: 8/10 — Good

**Why it works**: The filename confirms the right file is uploading, and the
percentage reports actual determinate progress. Show a percentage only when
the implementation can measure it accurately; otherwise use an indeterminate
status without guessing.

---

## Common Patterns Across These Improvements

1. **Lead with specifics, not generics** — "We couldn't process your payment" vs "An error occurred"
2. **Explain permission purpose in context** — When the feature context alone is not clear enough, explain how the requested access enables the feature; still request it at the point of need
3. **Use contractions when they fit the voice** — "You're" often feels more conversational than "You are"
4. **Break dense text into scannable chunks** — Two short lines are often easier to scan than one long sentence
5. **Remove redundancy** — "Permanently deleted" → "can't be undone"
6. **Use direct instructions** — "Use 8+ characters" instead of one dense requirements sentence
7. **Provide recovery paths** — Provide a clear recovery path when user action is needed or available; do not invent an action when the system already handles recovery or none exists
8. **Respect user decisions** — Don't guilt-trip people who opt out

## Quick Self-Audit Questions

Use these to improve any UX text:

1. **Can I remove any words without losing meaning?**
2. **Does this explain what the user needs to know right now?**
3. **Would I actually say this out loud to a friend?**
4. **Is there a specific verb I could use instead of a generic one?**
5. **When I'm asking for something, is its purpose clear where it needs to be?**
