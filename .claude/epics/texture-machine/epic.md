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
| A UI | A1 Jonas setup: 019 with LC (Mode 1) + LP (Mode 2 stems) + LK knobs on the active LP stem | deadline 2026-12-19 |
| A UI | A2 CI screenshot job, then shared UI parts (fader, knob, buttons, status line with bpm), no "…", no size changes | after A1 |
| A UI | A3 stem / knob names follow one rule from the stem file, everywhere | mostly done (#210), check 030 |
| B sound | B1 wording Reverb / Delay | built, push + PR |
| B sound | B2 delay crackle on BPM change | pushed, open PR |
| B sound | B3 better reverb (JPverb / NHHall, sc3-plugins), A/B by ear | half built |
| B sound | B4 mastering: pads up, sparse / ticky down; after B3 | waits for loudness run |
| C 030 | C1 improve the texture machine (listen pass, open questions) | after A1, B4 |
| D later | D1 safety nets: find and guard the crash | later |
