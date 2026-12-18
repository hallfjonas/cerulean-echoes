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

Morning briefing: the user reads it over coffee in VS Code and wants to act, not read. Two files:

1. `.claude/overnight/2026-12-19/BRIEFING.md` (at most one screen), in this order:
   - **Summary**: three lines: what is ready, what failed, how long the user needs this morning.
   - **Your actions**, ordered by value, each one line with a time estimate and a direct link (PR, or a local file):
     - **listen**: each WAV pair with what to listen for in a few words (e.g. "BPM sweep at 0:12-0:20: crackle on
       main, none on #212?");
     - **look**: each before / after screenshot pair;
     - **decide**: each question with your recommended answer first, so a "yes" is enough;
     - **merge order**: which PRs are ready, in which order (stacked branches first to last).
   - **Status table**: one row per task: id, PR, ✅ ready / ⚠️ draft, needs you / ❌ failed / ⏭ skipped, one-phrase note.
   - **Numbers**: crackle count main vs #212; reverb CPU and tail; soak test result; test totals.
   Plain words, explain any audio or tooling term in a few words; no reviewer logs, no narration.
2. `.claude/overnight/2026-12-19/REPORT.md`: the details behind each row (reviewer findings and fixes, test totals and
   slowest files, what is unverified, overlaps with open PRs #208, #210, #166, #213, the process check). The briefing
   links into it; the user reads it only when a row needs it.

Media: download every WAV and PNG the briefing names into `.claude/overnight/2026-12-19/media/` (gitignored, add a
`.gitignore` with `*` there), named `<task>-<what>.wav|png` (e.g. `c3-crackle-main.wav`, `c3-crackle-pr212.wav`), so
the links open in VS Code's preview. Commit BRIEFING.md and REPORT.md on the branch `docs/overnight-plan` and push it.
End your final message with the BRIEFING.md text.
