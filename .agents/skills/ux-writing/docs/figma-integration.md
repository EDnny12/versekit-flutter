# Using the UX Writing Skill with Figma

Connect this skill to Figma so your agent can review and improve UX copy directly from your designs. Useful for content designers, product designers, and anyone who needs to audit or enhance UX text in Figma mockups.

## Contents

- [What You Can Do](#what-you-can-do)
- [Quick Example](#quick-example)
- [Connect Figma to Your Agent](#connect-figma-to-your-agent)
- [The UX Writing Figma Workflow](#the-ux-writing-figma-workflow)
- [Example Prompts](#example-prompts)
- [Tips for Best Results](#tips-for-best-results)
- [Troubleshooting](#troubleshooting)
- [Resources](#resources)

## What You Can Do

Once connected, you can:
- **Share Figma frame links** with your agent and get instant UX writing feedback
- **Audit existing designs** for accessibility, clarity, and tone
- **Generate improved copy** that follows best practices
- **Review entire flows** for consistency and voice
- **Get specific suggestions** based on the four quality standards (purposeful, concise, conversational, clear)

A design review can assess wording, visible labels, and documented semantic intent. It cannot confirm runtime screen-reader compatibility, focus behavior, or announcements from a static frame; report those as implementation checks. Use the UX-principles role for flow decisions and the UI role for visual or widget changes.

## Quick Example

```
Here's my login screen: [Figma link]

Review all the UX copy using the UX Writing Skill. Check for:
- Content accessibility (meaningful labels and plain language; note runtime checks separately)
- Error message clarity
- Button labels
- Tone consistency
```

Your agent can analyze the design, identify relevant text elements, and provide detailed feedback with specific improvements.

---

## Connect Figma to Your Agent

Figma's MCP server setup is client-specific and changes over time — this section intentionally stays short rather than tracking every client's current install flow.

1. **Check the current official guide first**: [developers.figma.com/docs/figma-mcp-server](https://developers.figma.com/docs/figma-mcp-server/) — this is the authority on what's supported and how to install it today, for whichever agent/IDE you're using.
2. **Prefer a client-specific plugin over manual MCP configuration when one is offered.** Figma's own docs currently recommend installing an official plugin (e.g., for Claude Code, the Codex app, or Cursor) as the primary path, with manual MCP server configuration as a fallback.
3. **If manual setup is needed**, your client's own MCP-connection docs will have the exact syntax (it differs by client and changes over client versions). The Figma remote MCP server's base endpoint is `https://mcp.figma.com/mcp`.
4. **Verify the connection** by asking your agent: `Do you have access to Figma?` It should confirm the connection and describe what it can do.

> **Time-sensitive example — verify before using.** As of 2026-08-07, per [Figma's remote server installation docs](https://developers.figma.com/docs/figma-mcp-server/remote-server-installation/): Claude Code preferred a plugin (`claude plugin install figma@claude-plugins-official`) with manual fallback `claude mcp add --transport http figma https://mcp.figma.com/mcp`; Codex used `codex mcp add figma --url https://mcp.figma.com/mcp`; Cursor preferred a plugin via `/add-plugin figma` in chat, with a deep-link install as the manual fallback. Treat all of this as illustrative only — re-check the official guide for the current command before running anything.

## The UX Writing Figma Workflow

This workflow is less dependent on client tooling.

### 1. Provide the right context
Share the specific frame(s) you want reviewed, not just a whole file. For a flow, share every screen in order and say so — the agent should review it as a sequence, not isolated screens. Mention anything the frame's visuals alone won't convey: the target audience, an established voice/tone, platform (web/iOS/Android), or a specific concern (e.g., "I'm worried the error copy is too technical").

### 2. Select and link the relevant frame
In Figma, select the frame and copy its link (right-click → **Copy link**, or copy the URL with the frame selected). Some clients work better from a Dev Mode selection (`Shift + D`) — if your agent can't resolve a plain file link, try a Dev Mode section link instead.

### 3. Audit the copy
Ask for the audit using this skill's own framework rather than a generic review — reference the four quality standards, the accessibility guidelines, or the content usability checklist by name so the agent applies this skill's actual criteria (see [Example Prompts](#example-prompts) below). Heuristic numbers (word counts, character limits, reading levels) are starting points, not pass/fail thresholds — flag deviations as things to consider, not violations.

### 4. Preserve component/design-system context
Note what's already established before rewriting: existing component names/variants, whether a string is reused across multiple instances of the same component, and the product's established voice (see `references/voice-chart-template.md`). A rewrite that reads well in isolation but breaks a component's role (e.g., turning a short chip label into a two-line sentence) is a worse outcome than a smaller, in-context fix.

### 5. Report findings
Structure feedback so it's actionable: what's wrong, why it matters, and the specific rewrite — not just a rewritten block of copy with no rationale. For a multi-screen audit, separate "must fix" from "nice to have" (see the "Complete UX Audit Workflow" example below).

Mark unverified triggers, outcomes, and semantic behavior as unknown. If the frames omit a skip, pending, or error path, identify the missing context rather than inventing successful completion. Scores are comparative editorial judgments, not measured usability or accessibility certification.

### 6. Writing back to Figma (only when supported)
Some MCP connections are read-only; others may expose a way to update text layers directly. Don't assume write access — confirm in the current session whether the connected tool actually supports updating the Figma file before offering to apply changes directly to the canvas. When it doesn't, return the rewritten copy as text for the designer to paste in themselves.

---

## Example Prompts

### Quick Audit

```
I need to review copy in this checkout flow before launch:
[Figma link to checkout screens]

Using the UX Writing Skill, audit for:
- Accessibility issues
- Sentence length (roughly 20 words or fewer as a guide, flag anything harder to scan)
- Button labels (specific when needed; conventional labels are valid when context makes the action clear)
- Error message clarity
- Consistency across screens

Provide a prioritized list of issues.
```

### Voice and Tone Check

```
Review the tone in these empty states:
[Figma link]

Our voice is: helpful, friendly, professional
Check if the copy matches this voice and suggest improvements.
Use the tone adaptation framework from the UX Writing Skill.
```

### Accessibility Audit

```
Audit this form for accessibility:
[Figma link to form]

Using accessibility guidelines from the UX Writing Skill, check:
- Meaningful labels and intended announcements; identify runtime screen-reader checks that the design alone cannot verify
- Form labels (visible, not just placeholders)
- Error messages (descriptive, actionable)
- Plain language (roughly 7th-8th grade reading level as a starting point)
- Link text (descriptive, not "click here")
```

### Before/After Improvements

```
Here's my current error screen: [Figma link]

Using the UX Writing Skill:
1. Score the current copy against the 4 quality standards
2. Identify specific problems
3. Provide a rewritten version
4. Explain what changed and why
```

### Cross-Platform Consistency

```
Compare copy across these three platforms:
- Web: [Figma link 1]
- iOS: [Figma link 2]
- Android: [Figma link 3]

Check for:
- Terminology consistency
- Tone consistency
- Platform-specific conventions (e.g., "tap" vs "click")
- Character count appropriateness for each platform
```

### Complete UX Audit Workflow

```
I'm reviewing our checkout flow before launch. Here are the 4 key frames:

1. Cart: [Figma link]
2. Shipping: [Figma link]
3. Payment: [Figma link]
4. Confirmation: [Figma link]

Using the UX Writing Skill, perform a complete audit:

Check for:
- All 4 quality standards (purposeful, concise, conversational, clear)
- Content accessibility (labels and plain language; separate runtime checks from design findings)
- Error messages (empathetic, actionable, specific)
- Form labels (visible, descriptive, not placeholder-only)
- Button labels (specific when needed, or conventional labels when clear in context)
- Voice consistency across all screens
- Appropriate tone for context

Provide:
1. Optional editorial score (1–10) with rationale, not a measured usability result
2. Critical issues (must fix before launch)
3. Recommended improvements (nice to have)
4. Rewritten copy for any critical issues
5. Summary of patterns used well

Format as a design review report.
```

### Build a Voice Chart from Existing Designs

```
Analyze the copy in these designs: [multiple Figma links]

Using the voice chart template from the UX Writing Skill, create a voice chart showing:
- 3–5 key brand concepts
- Voice characteristics for each
- Do/Don't examples from our actual product
- Tone variations for different contexts
```

### Generate Test Copy

```
I need placeholder copy for this wireframe: [link]

Generate realistic UX copy for all text elements following our voice:
- Helpful, professional, encouraging
- Reading level: roughly 8th grade as a starting point
- Keep button labels concise (roughly 25 characters as a guide, fit the actual button width)
```

### Localization Prep

```
Review this design for translation readiness: [link]

Check:
- Text expansion space for actual supported locales and long short-form labels; avoid relying on a fixed language percentage
- Idioms or cultural references that may harm comprehension or localization
- Complete messages, named placeholders, and plural/select variants where content is dynamic; identify implementation details the design does not expose
- Translator context and locale-aware dates, times, numbers, and currencies
- Character limits that might break in other languages
```

---

## Tips for Best Results

### Be Specific About What You Want

❌ **Too vague:**
> "Review this design: [link]"

✅ **Better:**
> "Review the error messages in this form: [link]. Check for accessibility, clarity, and actionable guidance."

### Reference Multiple Frames for Context

```
Review this 3-step onboarding flow:
1. Welcome screen: [link]
2. Account setup: [link]
3. Preferences: [link]

Check for consistent voice and progressive disclosure of information.
```

### Ask for Specific Frameworks

```
Use the tone adaptation framework to suggest appropriate tone for this error state: [link]
```

```
Score this against the content usability checklist: [link]
```

### Explicitly Mention the Skill

Naming the skill in your prompt makes it more likely to actually get applied, especially outside Claude Code:

```
Using the UX Writing Skill, review this design: [link]
```

Some clients also support invoking it directly (e.g. a `/skills` picker, or a `$skill-name`/`@skill-name` mention) — check your client's own docs for the current syntax.

---

## Troubleshooting

### "I don't have access to that Figma file"
1. Confirm the connected Figma account has access and re-authenticate if needed. If access is missing, use the normal targeted access request; do not broaden file visibility to troubleshoot an authentication problem.
2. Try copying the link again — it may have been truncated or expired.
3. If your client needs a Dev Mode link specifically, copy the section link from Dev Mode (`Shift + D`) rather than the plain file URL.

### MCP connection is disconnected or was never established
1. Check your client's own MCP/connection status view (name and location vary by client).
2. Re-authenticate with Figma if prompted.
3. If that doesn't resolve it, re-verify your setup against the [current official Figma MCP guide](https://developers.figma.com/docs/figma-mcp-server/) — connection UI and commands change between client versions.

### The skill doesn't seem to activate
Explicitly mention it in your prompt:
```
Using the UX Writing Skill, review this design: [link]
```
Or ask your agent to apply specific frameworks directly:
```
Apply the four quality standards (purposeful, concise, conversational, clear) to this copy: [link]
```

---

## Resources

- **Figma MCP documentation**: [developers.figma.com/docs/figma-mcp-server](https://developers.figma.com/docs/figma-mcp-server/) — the authority on current setup and capabilities
- **This skill's other references**: [Voice chart](../references/voice-chart-template.md), [content checklist](../references/content-usability-checklist.md), [accessibility and localization](../references/accessibility-guidelines.md)
