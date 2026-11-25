# Error Message Template

Use this template to write clear error messages and provide recovery when user action is needed or available.

Use the actual validation or operation result and available actions. Examples assume their stated causes are verified; copy must not define new product requirements. Coordinate timing and presentation with the UX/UI roles.

## Contents

- [Structure](#structure)
- [Template](#template)
- [Error Message Checklist](#error-message-checklist)
- [Voice Variations by Context](#voice-variations-by-context)
- [Common Mistakes to Avoid](#common-mistakes-to-avoid)
- [Quick Fill Template](#quick-fill-template)

## Structure

```
[What failed] [Verified, useful cause, if known] [Recovery path when user action is needed or available]
```

## Template

### Inline Error (Form Validation)
**Format**: Brief correction guidance after a genuine error, not while the user is still completing valid input

```
[Field requirement or constraint]
```

**Examples:**
- Email must include @
- Password needs 8+ characters
- Card number is incomplete
- Choose a future date

---

### Detour Error (Recoverable Problem)
**Format**: Problem + Solution

```
**Title**: [Action that failed]
**Body**: [Verified explanation, if useful]. [Recovery instruction, when available].
**Button**: [Specific recovery action, when available]
```

**Example when the application has verified that the connection was lost:**
```
**Title**: Can't save changes
**Body**: Connection lost. Reconnect and try again.
**Button**: Retry
```

---

### Blocking Error (System Issue)
**Format**: Clear explanation + verified timeline/reassurance when available

```
**Title**: [What's unavailable]
**Body**: [Why it's unavailable, if known]. [Verified timeline, if known]. [Verified reassurance, if useful].
**Button**: [Status check or alternative action, when available]
```

**Example when maintenance timing and data safety are verified:**
```
**Title**: Service temporarily unavailable  
**Body**: We're updating our systems and will be back in about 15 minutes. Your data is safe.
**Button**: Check status
```

---

## Error Message Checklist

Before finalizing an error message, verify:

- [ ] **Avoids blame** — Describes the problem or constraint without accusing the user; use terms such as "invalid" only when they are the clearest accurate language
- [ ] **Context-appropriate tone** — Acknowledge impact when useful without dramatizing it
- [ ] **Specific problem** — Not generic "something went wrong"
- [ ] **Clear recovery** — Provide a specific path when user action is needed or available; do not invent one
- [ ] **Front-loaded** — Most important info first
- [ ] **Active voice when clearer** — Prefer "We couldn't save" over "changes could not be saved" in this context
- [ ] **Human language** — Not system codes or technical jargon

## Voice Variations by Context

### High-Stakes Error (Payment, Security, Data Loss)
**Tone**: Serious, clear, reassuring

Use this example when the payment is confirmed unsuccessful and retry is supported. If the outcome is still unknown, communicate that uncertainty and the available status-check path instead of asserting failure or inviting another payment.

```
We couldn't process your payment. Try again or use a different payment method.
```

### Low-Stakes Error (Optional Feature, Nice-to-Have)
**Tone**: Light, helpful, not dramatic

```
Couldn't load preview. Refresh to try again.
```

### First-Time User Error
**Tone**: Educational, patient

```
Profile photo must be under 5MB. Try a smaller file or compress your image.
```

## Common Mistakes to Avoid

❌ **Vague**: "An error occurred"
✅ **Specific**: "We couldn't save your changes"

❌ **Unhelpfully generic for a known missing @**: "Invalid email address"
✅ **Specific to that validation result**: "Email must include @"

❌ **Technical**: "ERR_CONNECTION_TIMEOUT"
✅ **Human**: "Request timed out. Try again."

❌ **No solution when action is available**: "Upload failed"
✅ **Actionable when the size limit is known**: "Upload failed. File is over 10MB. Choose a smaller file."

❌ **Unspecified action**: "Your request could not be processed"
✅ **Known action**: "We couldn't save your changes"

Active voice is a preference when clearer, not a correctness test. "Changes couldn't be saved" can also be appropriate when the outcome is the useful focus.

## Quick Fill Template

Use this for rapid error message drafting:

**What failed:**
**Why (if verified, known, and useful):**
**What user should do (if action is needed or available):**

**Draft:**
[What failed]. [Verified cause, if useful]. [Next action, if needed or available].

**Example filled:**
- What failed: Couldn't send invite
- Why: The validator confirmed that the address is missing @
- What to do: Correct the address

Draft: "Couldn't send invite. Email must include @."

If validation reports only an invalid format, use broader guidance: "Couldn't send invite. Enter an email address in the format name@example.com."
