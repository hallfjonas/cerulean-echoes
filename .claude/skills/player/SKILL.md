---
name: player
description: Start the player by opening Cerulean Echoes.app of the current checkout or of a given branch's worktree. One player only, on port 8766, in the app's own window, never in a browser. Use for "start the player", "open the player", "player for branch epic/sound-lab". Argument, optional - a branch (default the current checkout).
---

# Launch the player

Arguments: `$ARGUMENTS`: a branch (default: the current checkout). There is no port argument: one player runs at a
time, on port 8766, in the app's window. Never start `tools/trajectory/server.mjs` by hand and never open the player
in a browser.

## 1. Pick the directory
- No branch, or the branch is the one checked out here: the repo root.
- Otherwise find a worktree on that branch: `git worktree list --porcelain`, match `branch refs/heads/<branch>`; use its
  path. Skip entries marked `prunable`.
- No worktree has it: `git fetch origin <branch>` if it is not local, then
  `git worktree add .claude/worktrees/<branch with / replaced by ->  <branch>`. Never switch the branch of the main
  checkout and never touch uncommitted work. If the branch does not exist locally or on origin, stop and say so.

## 2. Check what runs
`curl -s -m 2 http://localhost:8766/identity` names the running player (version, branch, commit, folder). If the folder
is the directory from step 1, the app is already showing it: say so and stop. If another folder's player answers, do
not quit it yourself: the app asks the user whether to open that one or quit it and start this one.

## 3. Open the app
`open -n "<dir>/Cerulean Echoes.app"` (quote the path, it has a space; `-n` so a copy from another folder opens its own
window instead of focusing the running one). The app starts the server of its own folder, shows the player and stops
the server when it quits (`tools/launcher/launch.sh`, log `~/Library/Logs/cerulean-echoes.log`).

Report in one line: directory, branch. If the app reports a missing Node.js or SuperCollider, relay its message.
