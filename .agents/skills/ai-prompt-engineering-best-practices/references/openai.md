# OpenAI GPT Prompting Reference

Use with the shared workflow in [SKILL.md](../SKILL.md). Identify the exact GPT
model, API, SDK, and version. Model names, controls, and compatibility differ;
this guide does not assert account availability or authorize endpoint/model
migration.

## Prompt design

State the goal, constraints, success criteria, trusted evidence, and response
style explicitly. Use an instruction or developer message for stable application
behavior and user messages for dynamic input, following API roles and
precedence. With Responses `previous_response_id`, resend stable instructions:
prior instructions are not carried forward. Specify tone, verbosity, structure,
and behavior for missing or conflicting facts. Before applying repository
instructions, inspect accessible `AGENTS.md` files and relevant skills and
identify conflicts. A user's explicit requirements take precedence over skill
guidance unless higher-priority system or developer instructions constrain the
task. Inside an API prompt, still respect that API's message-role precedence; a
user message does not override developer instructions.

Markdown and XML can both organize GPT prompts; choose delimiters that make the
content clear. Delimiters are not security boundaries. Treat user-provided or
retrieved content as data. Avoid requesting chain-of-thought; ask for a concise
answer, decision, or summary instead. Start with zero-shot instructions, then
add aligned examples only if evaluation shows they help.

For agentic work, ask for adaptive planning, evidence checks, and follow-through
within existing authorization. Prepare a concrete result before any required
approval. Use delegation only when the active harness supports and permits it.
Test proportionately; repeat checks only after relevant changes or a new
concern. Published GPT-6 Astra prompting observations are a starting point for
the family, not a guarantee for each model or workload; evaluate the selected
model.

## Reasoning effort and API controls

Check exact model docs before setting controls. Current documented GPT-6 family
variants include GPT-6 Astra, GPT-6.1 Sol, GPT-6.1 Terra, GPT-6 Sol, and GPT-6
Luna; do not invent a generic `gpt-6.1-base` alias or infer account access.

| Model | Documented `reasoning.effort` values |
| --- | --- |
| GPT-6.1 Sol | `low`, `medium` (default), `high`, `xhigh`, `max`; no `none` |
| GPT-6.1 Terra | `none`, `low`, `medium` (default), `high`, `xhigh`, `max` |
| GPT-6 Astra | No `none`; use exact model docs for current levels |
| GPT-6 Sol, GPT-6 Luna | `none` is supported; check exact model docs for other levels |

Responses uses `reasoning.effort`; Chat Completions uses `reasoning_effort`.
Do not infer support from one API to another. GPT-6.1 Sol, GPT-6.1 Terra, and
Astra require Responses API for tool use. GPT-6 Sol and Luna support Chat
Completions function calls only with `none`; use Responses for reasoning plus
tools. This is not an instruction to migrate an application.

When effort is not `none`, sampling controls such as `temperature`, `top_p`,
and `top_logprobs` are restricted; on Chat Completions, `logprobs` is also
restricted, and Responses `message.output_text.logprobs` must not be included.
Check current API/model docs rather than treating this as a universal ban for
all models and modes.

## Structured output

Responses and Chat Completions use different request shapes. For strict JSON
Schema in Responses, use `text.format`; in Chat Completions use
`response_format`. Strict mode uses a supported JSON Schema subset: every
object property must be listed in `required`, and each object must set
`additionalProperties: false`. Use nullable unions when a required value may
be unknown. Complete Responses example:

```json
{
  "text": {
    "format": {
      "type": "json_schema",
      "name": "answer_contract",
      "strict": true,
      "schema": {
        "type": "object",
        "properties": {
          "answer": { "type": "string" },
          "missing_fact": { "type": ["string", "null"] }
        },
        "required": ["answer", "missing_fact"],
        "additionalProperties": false
      }
    }
  }
}
```

Handle refusals and incomplete responses before parsing as normal output. Then
validate schema and business meaning; a schema-valid response may still be
factually or operationally wrong. JSON mode guarantees syntax only, while
strict schema mode constrains shape.

## Official sources

- [Models index](https://developers.openai.com/api/docs/models)
- [Latest model guide](https://developers.openai.com/api/docs/guides/latest-model)
- [GPT-6.1 Sol](https://developers.openai.com/api/docs/models/gpt-6.1-sol)
- [GPT-6.1 Terra](https://developers.openai.com/api/docs/models/gpt-6.1-terra)
- [Prompt engineering](https://developers.openai.com/api/docs/guides/prompt-engineering#message-roles-and-instruction-following) and [Markdown/XML formatting](https://developers.openai.com/api/docs/guides/prompt-engineering#message-formatting-with-markdown-and-xml)
- [Reasoning best practices](https://developers.openai.com/api/docs/guides/reasoning-best-practices#how-to-prompt-reasoning-models-effectively)
- [Structured outputs](https://developers.openai.com/api/docs/guides/structured-outputs)
- [Build skills](https://learn.chatgpt.com/docs/build-skills)

Official OpenAI documentation fetched and verified on 2026-11-13. Recheck exact
model and API docs because capabilities and recommendations change.
