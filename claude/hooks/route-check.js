#!/usr/bin/env node
// UserPromptSubmit router: nudges Claude to pick one deliberate execution path
// before it starts, instead of defaulting to "just start typing code".
// Skips slash commands (you already routed) and very short prompts.
//
// This is intentionally tool-agnostic. If you install a planning/execution
// plugin (see docs/dependencies.md), extend the list below to name its commands.
let d = '';
process.stdin.on('data', c => (d += c));
process.stdin.on('end', () => {
  let p = '';
  try { p = JSON.parse(d).prompt || ''; } catch {}
  const t = p.trim();
  if (t.startsWith('/') || t.length < 20) process.exit(0);

  const ctx = [
    'Routing check (silent, one beat before acting): decide the best execution path for this request, then commit to it.',
    '1. Structured build/plan/execute/review work -> plan first, then implement in small, verified steps (write a test or a check before the code where it helps).',
    '2. Knowledge capture (a decision made, a bug solved, a doc-worthy fact, session start/end) -> write it into the brain vault (/brain, /checkpoint, /log-bug, /decision, /doc).',
    '3. Research or multi-file questions -> fan out with subagents and bring back only the conclusion, not the raw file dumps.',
    '4. None of the above -> just answer or do it directly. Trivial or conversational requests never need a workflow.',
    'Pick at most one path. Do not narrate this check; mention it only if you invoke a workflow, and then in one line.'
  ].join('\n');

  console.log(JSON.stringify({
    hookSpecificOutput: { hookEventName: 'UserPromptSubmit', additionalContext: ctx }
  }));
});
