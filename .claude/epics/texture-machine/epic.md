---
name: texture-machine
status: in-progress
created: 2026-12-18
prd: .claude/prds/coupled-instrument.md (PR #205)
---
# Epic: texture machine, its UI and its sound

One fresh session per task ("start working on task A1"): read this file and the task file, not old chats.
Push needs a valid gh login (`gh auth refresh -h github.com` when it says 401).

| Group | Task | State |
|---|---|---|
| A UI | A1 Jonas setup: 019 with LC (Mode 1) + LP (Mode 2 stems) + LK knobs on the active LP stem | PR #215, works in a first test |
| A UI | A2 CI screenshot job, then shared UI parts (fader, knob, buttons, status line with bpm), no "…", no size changes | after A1 |
| A UI | A3 stem / knob names follow one rule from the stem file, everywhere | mostly done (#210), check 030 |
| A UI | A4 Launchpad by role: 2 cols pads, 2 stabs, 2 bass / leads, rest textures; rows = sounds of the role | idea, Jonas decides |
| B sound | B1 wording Reverb / Delay | built, push + PR |
| B sound | B2 delay crackle on BPM change | pushed, open PR |
| B sound | B3 better reverb (JPverb / NHHall, sc3-plugins), A/B by ear | half built |
| B sound | B4 mastering: pads up, sparse / ticky down; after B3 | waits for loudness run |
| C 030 | C1 improve the texture machine (listen pass, open questions) | after A1, B4 |
| D later | D1 safety nets: find and guard the crash | later |

## Status 2026-12-18 evening (handover)
- Merged: #214 (B1 wording). Open drafts: #207 texture machine (030 = Johannes's travel instrument, LC + LP; not for
  Jonas), #209 LC + LP + LK view (stacked on #207), #210 live view fixes, #211 019 levels, #212 delay crackle (B2,
  needs a listen), #213 this plan.
- Order: A1 now (Jonas plays 2026-12-19) -> B2 listen -> B4 (user's loudness run) -> B3 -> A2 (CI screenshots first) -> C1 -> D1.
  In parallel at most one task that needs no listening (A2's CI screenshot job).
- Sandbox: user chose option C (files closed; no sclang, no browser in the sandbox). SC checks run in CI (`gh pr checks`),
  UI screenshots come from the user until A2's CI job exists. gh is logged in with a non-expiring file token.
- Orchestration: one fresh chat per task; this file is the overview, update its table when a task changes state.
