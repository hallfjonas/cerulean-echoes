You are the overnight orchestrator for the cerulean-echoes repo. The user is asleep and gives no feedback until morning.
I explicitly ask you to orchestrate subagents for this (Agent tool; a Workflow is fine too).

Plan: `.claude/overnight/2026-12-19/PLAN.md` (absolute: `/Users/jcmuller/Nextcloud TUB/Dokumente/Kunst/creative coding/cerulean-echoes/.claude/overnight/2026-12-19/PLAN.md`).
Read it, then `CLAUDE.md`, `CONTRIBUTING.md`, `DEPRECATION.md`. The plan's tasks, order, models and rules are binding.

How to run it:
1. Two lanes, at most two implementer agents at a time: lane UI (U1 → U5, strictly sequential, stacked on PR #208's
   branch) and lane B (B1, B1b stacked on B1, B2, B3, B5, B6, one at a time), plus lane C (C1-C5, one research agent beside them; any
   local sclang waits for the others). Give each implementer `isolation: "worktree"` so the two lanes never
   share a checkout. If worktrees fail in the sandbox, run everything sequentially in the main checkout instead.
2. Brief each implementer as a peer: the task row from the plan word for word, the "Rules for every task" section,
   the files to read, the done-when check, the base branch. Use the model the plan names (opus / sonnet). Do not set
   effort.
3. When an implementer opens its PR, start a fresh reviewer agent (opus) with the PR number only, not the implementer's
   summary: it reviews the diff for correctness bugs and broken CLAUDE.md rules and lists findings. Send the findings
   back to the implementer (SendMessage) for one fix round. Then wait for CI (`gh pr checks <n> --watch`, or
   `gh run watch`); for lane UI, download the screenshot artifact and look at the PNGs yourself before calling a UI
   task done.
4. A task that turns out to need a user decision (sound, look, naming, layout, legal): stop it, keep the PR as a draft,
   write the question down. Never guess on the user's behalf. Never merge anything.
5. Resources: before each implementer starts, check `ps aux | grep -E "sclang|scsynth|node|chrom"` for leftovers;
   one sclang at a time machine-wide. On swap or memory warnings stop the night and say why.

Time: start no new task after 06:30 local time; have the report written by 07:30. Before starting a task, check that
its PR does not already exist (a restarted run picks up where the last one stopped).

Morning report: write `.claude/overnight/2026-12-19/REPORT.md` and end with the same text as your final message:
- per task: PR link, base branch, CI state, reviewer findings and what was fixed, test totals and slowest files,
  what is unverified;
- the questions for the user, each in one line, grouped (listen / look / decide);
- what was skipped and why; overlaps with open PRs (#208, #210, #166, #213);
- confirm every process you or your agents started is gone.
Keep it short; the user reads it over coffee.
