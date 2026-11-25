# Harness evaluation

Use this reference when changing the harness or investigating a recurring failure,
not as a routine benchmark or a claim of model efficacy. Choose representative
walkthroughs of the changed decisions and handoffs, including missing evidence,
unchanged consumers or writers, recurrence, drift and continuation as relevant.
Record the input, observed decision, applicable rule and any unresolved case.
Walkthroughs establish policy coherence, not measured model performance.

For an actual evaluation, define the task population, comparison and observation
window before drawing conclusions. Track escaped defects or false PASS, recurring
invariants, unsupported evidence, reviewer accuracy and finding disposition against
human-calibrated judgments, and rounds, elapsed time and cost. Record denominators,
source and method, relevant model/configuration, exclusions, and unknowns; do not
infer quality or savings from a small or unrepresentative sample. Preserve findings
and literal verdicts in durable accessible reports. Compare changes only when
conditions and measurements support the comparison.

[OpenAI evaluation best practices](https://developers.openai.com/api/docs/guides/evaluation-best-practices)
discusses evaluating stages and calibrating automated judgments with human feedback;
the walkthroughs, metrics and routing here are project choices. The
[agent improvement loop](https://developers.openai.com/cookbook/examples/agents_sdk/agent_improvement_loop)
illustrates using evaluation feedback iteratively, not a guaranteed result.
