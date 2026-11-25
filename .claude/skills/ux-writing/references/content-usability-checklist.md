# Content Usability Checklist

Use this checklist to evaluate UX text quality. Rate each criterion 0-10 as a
comparative editorial aid, not as a measured usability result.

Apply only criteria relevant to the content and context. Respect the product's language, platform conventions, and UX intent; do not require every string to satisfy an optional business, stylistic, or length preference.

## Contents

- [Concise](#concise)
- [Purposeful](#purposeful)
- [Conversational](#conversational)
- [Clear](#clear)
- [Scoring Guide](#scoring-guide)
- [How to Use This Checklist](#how-to-use-this-checklist)
- [Example Evaluation](#example-evaluation)

## Concise

**Every word has a distinct job**
- No filler words like "basically", "actually", "just"
- Each word adds meaning or clarity
- Can't remove words without losing meaning

**High information density in minimal words**
- Maximum meaning per word
- Efficient phrasing
- No redundancy

**Line length fits the available space and reads well**
- Roughly 40-60 characters per line is a commonly cited readability heuristic for body text — a useful starting point, not a hard rule
- Breaks appropriately for scanning
- Not too long (causes focus loss) or too short (causes back-and-forth eye movement)
- Actual limits should come from the UI space available, not just this heuristic

**Short sentences and paragraphs**
- Paragraphs scan well in the actual layout; 3-4 lines is an illustrative starting point, not a text-scaling constraint
- Sentences vary in length; ~15-20 words is a drafting guide, not an acceptance threshold
- Broken into scannable chunks

**Front-loaded with signal words**
- Most important words come first
- Action words at start of sentences
- Users see key information immediately

**Ideas ordered by priority**
- Most critical information first
- Secondary details follow
- Nice-to-know information last

## Purposeful

**User goals are clear and supported**
- Text helps users complete their task
- Addresses user's "why am I here?" question
- Removes barriers to action

**Product objectives respect user goals**
- Supports relevant product objectives without misleading users or obstructing their task
- Does not assume every message needs to drive conversion, engagement, or retention
- Keeps consequences and choices clear, including cancellation and opting out

**Brand voice is reflected**
- Consistent with brand personality
- Recognizable as coming from this product
- Uses appropriate tone for context

**Value proposition is evident**
- User benefit is clear
- Explains "what's in it for me?"
- Makes the value or purpose clear when it helps the user understand or decide

**Subject matter focuses on user benefit**
- Uses second person ("you") when it makes the text clearer or more natural
- Emphasizes outcomes, not features
- User-centered, not company-centered

**Active, inviting framing**
- Motivates action without being pushy
- Matches user's intention and journey stage
- Appropriate level of urgency

## Conversational

**Natural, spoken language**
- Sounds like something you'd say aloud
- Flows naturally when read
- Not stiff or overly formal

**Active voice predominates**
- Subject performs the action
- Direct and energetic
- Use passive when it improves clarity, focus, or flow

**Connecting words included**
- Prepositions present ("to", "from", "with")
- Articles included ("a", "an", "the")
- Not telegraphic or robotic

**Familiar words and phrases**
- Uses language your users use
- Based on user research and testing
- No unnecessary technical jargon

**Personality in appropriate moments**
- Voice shines through when context allows
- Not overly serious in light contexts
- Not playful in serious moments

## Clear

**Accurate action words**
- Specific verbs that describe the action
- "Delete" not "Remove" for permanent deletion
- "Save" not "OK" for saving changes

**Command forms used appropriately**
- Action-oriented labels when the context needs them
- Conventional labels accepted when the surrounding context is clear
- Clear, direct instructions
- Action-oriented language

**Plain language**
- Roughly 7th grade reading level as a starting point for general audiences, roughly 10th grade for professional contexts — calibrate to your actual audience rather than treating these as fixed targets
- Avoids complex vocabulary and sentence structures

**Meaningful, descriptive titles**
- Titles tell you where you are
- Not generic or vague
- Provide context and orientation

**Consistent patterns and terminology**
- Same word means same thing throughout
- UI patterns applied consistently
- Terminology documented in style guide
- Casing and grammar follow the target language, applicable platform conventions, and product style
- Claims match the actual state, verified cause, and available action, including skip and pending paths
- Accessible names retain visible labels; localized messages retain placeholder and plural/select contracts

## Scoring Guide

**9-10**: Excellent — Best practice example
**7-8**: Good — Minor improvements possible
**5-6**: Adequate — Notable issues to address
**3-4**: Needs work — Significant problems
**0-2**: Poor — Major revision required

## How to Use This Checklist

1. **Review individual pieces** — Evaluate specific UI strings, messages, or flows
2. **Audit entire experiences** — Score major screens or user journeys
3. **Compare options** — Rate different versions to choose the best
4. **Track improvements** — Compare before and after edits without presenting the score as a measured user outcome
5. **Build rationale** — Use scores to explain writing decisions
6. **Focus efforts** — Identify lowest-scoring areas to improve first

## Example Evaluation

**Text**: "An error occurred while processing your request. Please try again."

**Concise**: 6/10 — Wordy, could be "We couldn't process your request. Try again."
**Purposeful**: 4/10 — Doesn't help user fix the problem or explain what happened
**Conversational**: 5/10 — Somewhat robotic, "an error occurred" is system-speak
**Clear**: 5/10 — Vague, doesn't specify which request failed

**Overall**: 5/10 — Adequate but needs significant improvement

**Improved**: "We couldn't save your changes. Try again."

**Concise**: 9/10 — Brief, direct, no wasted words
**Purposeful**: 8/10 — Provides a next step without inventing a cause
**Conversational**: 9/10 — Natural, human phrasing
**Clear**: 9/10 — Specific about what failed and what to do

**Overall**: 9/10 — Excellent
