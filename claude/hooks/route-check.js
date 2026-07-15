#!/usr/bin/env node
// UserPromptSubmit router: nudges Claude to pick one deliberate execution path
// before it starts, instead of defaulting to "just start typing code".
// Skips slash commands (you already routed) and very short prompts.
//
// Paths 1–2 reference optional plugins (GSD, everything-claude-code — see
// docs/dependencies.md). The hook is harmless without them: it's advisory
// prompt text, and Claude falls through to the paths that exist. Trim or
// extend the list to match what you actually have installed.
let d = '';
process.stdin.on('data', c => (d += c));
process.stdin.on('end', () => {
  let p = '';
  try { p = JSON.parse(d).prompt || ''; } catch {}
  const t = p.trim();
  if (t.startsWith('/') || t.length < 20) process.exit(0);

  const ctx = [
    'Routing check (silent, one beat before acting): decide the best execution path for this request, then commit to it.',
    '1. Structured project work (build/plan/execute/review a feature or phase) -> GSD skills (/gsd-plan-phase, /gsd-execute-phase, /gsd-quick, /gsd-debug, ...) if installed.',
    '2. Coding discipline -> everything-claude-code workflows if installed: /tdd (test-first feature), /plan (design before code), /code-review, /e2e; or its agents (planner, architect, code-reviewer, security-reviewer, tdd-guide).',
    '3. Knowledge capture (decision made, bug solved, doc-worthy fact, session start/end) -> brain vault skills (/brain, /checkpoint, /log-bug, /decision) per ~/brain/CLAUDE.md.',
    '4. Research or multi-file questions -> subagents that bring back only the conclusion; deep topics -> a research workflow.',
    '5. None of the above -> just answer or do it directly. Trivial or conversational requests never need a workflow.',
    'If a numbered path names a tool that is not installed, skip that path. Pick at most one. Do not narrate this check; only mention it if you invoke a workflow, and say which one and why in one line.'
  ].join('\n');

  console.log(JSON.stringify({
    hookSpecificOutput: { hookEventName: 'UserPromptSubmit', additionalContext: ctx }
  }));
});
