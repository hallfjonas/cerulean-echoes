---
name: panel-video
status: in-progress
created: 2026-11-20T18:48:28Z
updated: 2026-12-02T12:00:00Z
progress: 0%
prd: (none, scoped from the request "record the MIDI panel in parallel with the audio recording, toggle, export as video")
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: panel-video

## Overview

Record (sidebar switch, key R, or auto-perform with Record audio) makes SuperCollider write a WAV to
`recordings/<track>/`. This epic adds a toggle, **Record video**. With it on, the player also films the Live panel (the
track's controller view with spectrum and set view) while the audio records, and exports one **MP4** (panel picture
plus the recorded sound) next to the WAV. The result shows what the hands did and what it sounded like, for sharing and
for reviewing a set.

### Where it stands today (what the code does, 2026-12-02)

- SuperCollider is the only engine (Strudel is deprecated, see `DEPRECATION.md`). SC writes the WAV itself
  (`DiskOut`): `recording.mjs` opens it over OSC (`scLink.record.start`), `recorder-sc.mjs` is the page side (start,
  finish, level meter from `sc/events`). The sound never passes through the browser; `recorder.mjs` and
  `recorder-worklet.js` are not used by the player. `sc-migration` 005 is done.
- Record is an always-clickable switch (`record-arm.mjs`): on means "record whenever something plays". Auto-perform
  records from Start to the script's end plus 4 s. Sidecar `<name>.json` has `startedAt` (server wall clock), `seconds`,
  `endedBy`.
- The panel is one iframe, `#scPanel` (`sc/ui/index.html`, themes from `ui/sc-themes`, one panel per connected LC and
  Launchkey). The Live page shows it full size; Labs, Visuals and Settings hide it (`display: none`).
- The desktop app (`Cerulean Echoes.app`, WKWebView) has no screen or tab capture; the browser player (Chrome) does.
- `ffmpeg` is installed on the machine. Nothing records video; the README lists "video export" as postponed.

## Architecture Decisions

- **Live capture of the panel, not a re-render.** The page films its own panel: `getDisplayMedia({ preferCurrentTab })`
  cropped to `#scPanel` with Region Capture (`CropTarget.fromElement`), recorded with `MediaRecorder`. What the player
  sees is what the file shows, without teaching the panel a playback mode. The alternative (log the panel state,
  re-render offline in a headless browser) is the fallback if the remaining spike shows the live capture costs
  audio dropouts or cannot be aligned with the sound. It is task 006, only then.
- **Video rides on the audio recording.** No video-only recording. The WAV is the source of the sound in the MP4 and
  stays as it is (lossless, analysis tools read it).
- **The toggle is armed before Record.** Ticking it is the user gesture that opens Chrome's share prompt (pick "this
  tab"); the stream is held until the toggle is cleared, so Record and auto-perform start without a dialog.
- **Panel only, view locked.** The video shows the Live panel. While video recording runs, the page stays on Live
  (a hidden iframe films nothing). Visuals are not part of this epic.
- **One clock for sync: wall time on this machine.** The server's `startedAt` is taken before SC opens the file, and
  `record.start` answers when it is open; the page notes `Date.now()` at the first video chunk. The difference, minus
  the constant capture advance measured in the spike, is `offsetSeconds` in the sidecar. No audio worklet involved.
- **Server muxes.** The page uploads video chunks; on finish the server runs `ffmpeg` (x264 re-encode, audio AAC from the
  WAV, offset applied) and writes `<name>.mp4`. Raw capture is deleted after a successful mux. `ffmpeg` missing or
  failing keeps the raw capture and reports it; the WAV is never touched.
- **Names and guards unchanged.** Same folder, same name, same 2 GB free-space guard, `fromOwnPage` only; the page
  never names a file. `recordings/` stays outside git.
- **One heavy job at a time.** The mux runs niced after Stop, not while the capture runs.
- **Browser player only.** Region Capture needs Chrome. In the app window and other browsers the toggle is disabled
  with the reason. A native capture for the app is out of scope.

## Technical Approach

### Page (`panel-video.mjs`, new)
- `createPanelVideo({ panel })`: `arm()` (share prompt, crop target, keeps the stream), `disarm()`, `start(name)`,
  `stop()`. `MediaRecorder` with a timeslice of 1 s, chunks posted to the server in order.
- Codec: spike result is x264 re-encode on the server, so the page records whatever Chrome offers best
  (`video/mp4;codecs=avc1`, else WebM VP9). 30 fps, bitrate constant in the module.
- Sync mark: `Date.now()` at the first chunk, sent with finish.
- Ends on: Stop, track change, the user's "Stop sharing" (the recording continues as audio only and says so),
  `pagehide` (`recorder-sc.mjs` pattern: a beacon finish).

### Server (`recording.mjs`)
- `PUT /recording/<track>/<name>/video` appends a chunk; `POST …/finish` accepts `video: { startedAtMs, mime }`, runs the
  mux, returns the sidecar with `video: { file, width, height, fps, seconds, offsetSeconds }`.
- Sidecar fields are additive; old sidecars read as before. SC recordings only (`sc: true`).

### UI (`player.html`, `settings.mjs`)
- A "Record video" toggle beside Record (sidebar, page Live), also covering auto-perform "Record audio": one toggle for
  both. Saved with the other settings (group Recording), shown with the recording state, "encoding video …" until the
  MP4 exists. Labels short and English (CLAUDE.md).
- While it records: the page cannot leave Live (the page links say why).

## Implementation Strategy

1. Finish the spike (001): SC track under load (dropouts via SC's own counters), flash-and-click offset against
   `record.start`, window resize and hidden tab.
2. Server (002) and page (003) are independent after 001.
3. Toggle and auto-perform (004) need both. Tests and docs (005) last. Task 006 (offline render) exists only if 001
   fails its gate.

## Task Breakdown Preview

1. **Spike (finish)** — the open items below; gate written into this epic. (first)
2. **Video upload and mux (server)** — endpoints, ffmpeg job, sidecar fields, raw capture cleanup, `check-recording`.
   (after 1; parallel with 3)
3. **Panel capture (page)** — `panel-video.mjs`: arm, crop, record, chunks, sync mark, end cases. (after 1; parallel
   with 2)
4. **Record video toggle** — switch, setting, human and auto-perform paths (tail included), view lock, status text,
   disabled states. (after 2 and 3)
5. **Tests and docs** — feature tests, README "Recording video", CLAUDE.md player paragraph, Help panel text. (after 4)
6. **Offline render (fallback)** — only if the spike fails. (after 1)

## Dependencies

- Internal: `recording.mjs`, `recorder-sc.mjs`, `record-arm.mjs`, `settings.mjs`, the panel (`sc/ui/index.html`).
- Tool: `ffmpeg` on the PATH (present). No new npm package (`tools/` has none).
- Done and no longer blocking: `ui/sc-themes`, `sc-migration` 005.

## Risks

- **CPU on the M2 Air (16 GB, shared).** Tab capture and encoding beside `scsynth`, `sclang` and a dense track can
  starve SC (audible dropouts in the WAV). Mitigation: the spike measures it on SC; 30 fps cap; mux after Stop.
- **Sync.** Browser video clock and SC's file start differ. Mitigation: one offset in the sidecar, measured with a
  flash-and-click test; the gate is within two frames (about 70 ms).
- **Chrome only.** The app window and other browsers get the toggle disabled.
- **Share prompt.** One prompt per page load; a closed share ends the video, not the audio.
- **Panel size changes mid-recording** (window resized). Mitigation: the mux scales to the first frame size and pads.
- **Tab in the background.** A hidden tab stops painting; the video freezes. Mitigation: a warning while recording.
- **Disk.** A 10 min MP4 at 1080p 30 fps is about 200 MB. Same guard as the audio; sizes shown after Stop.

## Open Questions

1. Live capture (this plan) or offline render (task 006) as the main path? Offline is exact in sync and costs nothing
   live, but needs a panel playback mode, a state log and a headless browser. Plan: live, unless the SC spike fails.
2. Fixed output size (1920×1080) or follow the window? Plan: follow the window, even dims, 1920 wide at most.
3. Skip the share prompt: document Chrome's `--auto-select-tab-capture-source-by-title`, or leave the prompt?

Decided: panel only (no Visuals); delete the raw capture after a good mux; SC is the only engine.

## Success Criteria (Technical)

- With Record video on, a human recording of 3 minutes on an SC track gives `<name>.wav`, `<name>.json` and
  `<name>.mp4`; the MP4 shows the panel (controls moving) with the sound, plays in a normal player.
- Same with an auto-perform run, ending 4 s after the script's last bar.
- Picture and sound differ by at most two frames in the flash-and-click test.
- No audible dropout in the WAV caused by video capture on a dense track (008, 017) on the M2 Air; the spike records
  the numbers.
- Toggle off: identical behaviour to today; `npm test` stays green.
- Closing the share prompt or "Stop sharing" leaves a valid WAV and a sidecar that says the video ended early.

## Estimated Effort

5 tasks (a sixth only on spike failure), about 2 working sessions. Critical path: 1 → 2 and 3 → 4 → 5. The spike
decides the schedule risk (cost and sync of live capture).

## Spike findings (task 001, 2026-11-20, partial; still valid on 2026-12-02)

Throwaway Chrome 157 (own profile, flags `--auto-accept-this-tab-capture`), driven over CDP; harness was not kept.

- **Crop works.** `CropTarget.fromElement(iframe)` + `cropTo` films only the panel iframe, about 30 fps. Output size is not controllable (1280×720 or 2560×1440 for a 640×360 iframe at DPR 2), so the mux must scale to even dims.
- **Codec.** `video/mp4;codecs=avc1` and WebM VP9 are both supported. The MP4 stream decodes with one warning at the first frame (`left block unavailable`); re-encoding with x264 `veryfast` is fast (8 s clip in 0.25 s) and removes it. Plan: re-encode, not copy.
- **Sync.** Panel events show up in the video 57-103 ms after the page's own clock (MP4: mean 84, sd 15; VP9: mean 65, sd 19). The audio mark (worklet start mapped through `getOutputTimestamp`) was accurate to about 15 ms. Gate: pass with a constant video advance of about 75 ms in the mux, leaving about ±30 ms (one frame). Not yet tested under load.
- **Cost, 008 on the removed Strudel engine, with auto-perform:** Chrome total CPU about 50% (audio recorder included) rises to about 67% with video capture, one run of 20 s per phase. `playoutStats` is not available, so dropouts were not measured, and the WAV check was not done.
- **Not done:** an SC track under load (008, 017), dropout check on the SC-written WAV, flash-and-click against `record.start`, resize and hidden tab. Task 001 stays open for these; the gate leans to PASS (live capture, tasks 002-005; task 006 not needed). The CPU number was measured with the audio worklet in Chrome, which SC does not use, so the real load is lower for Chrome and shifts to `scsynth`: measure there.
