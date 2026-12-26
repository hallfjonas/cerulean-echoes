#!/bin/bash
# ce [branch]: switch the repo to a branch, get its latest commits and open Cerulean Echoes.app (macOS).
#   ce            the latest origin/main (checked out without a local branch: "detached")
#   ce <branch>   git checkout <branch>, then git pull
#   ce --install  put the command on the PATH; run once from the repo: bash tools/launcher/ce.sh --install
# A running Cerulean Echoes is quit first, but only once git is done: when git fails, it plays on.
# --install writes a copy that knows the repo's folder, so ce also works while a branch without this file is checked out.
set -u

repo=""   # filled in by --install
self="$0"
fail() { echo "ce: $*" >&2; exit 1; }

install_ce() {
  local dir target
  repo="$(cd "$(dirname "$self")/../.." && pwd -P)"
  [ -d "$repo/Cerulean Echoes.app" ] || fail "run --install from the repo: bash tools/launcher/ce.sh --install"
  for dir in "$HOME/.local/bin" "$HOME/bin" /opt/homebrew/bin /usr/local/bin; do
    case ":$PATH:" in *":$dir:"*) ;; *) continue ;; esac
    [ -d "$dir" ] && [ -w "$dir" ] || continue
    target="$dir/ce"
    if [ -e "$target" ] && ! grep -q 'Cerulean Echoes.app' "$target"; then fail "$target is another program, nothing installed"; fi
    { echo '#!/bin/bash'; printf 'installed_repo=%q\n' "$repo"; sed -e 1d -e 's/^repo="".*/repo="$installed_repo"/' "$self"; } > "$target" &&
      chmod +x "$target" || fail "could not write $target"
    echo "installed $target (repo $repo)"
    return
  done
  fail "no writable folder on the PATH (tried ~/.local/bin, ~/bin, /opt/homebrew/bin, /usr/local/bin)"
}

# the same polite quit as the Dock's: the app stops its server and SuperCollider, which takes a few seconds
quit_app() {
  local pid
  pgrep -x CeruleanEchoes >/dev/null || return 0
  echo "quitting Cerulean Echoes …"
  for pid in $(pgrep -x CeruleanEchoes); do
    osascript -l JavaScript -e "ObjC.import('AppKit'); \$.NSRunningApplication.runningApplicationWithProcessIdentifier($pid).terminate" >/dev/null
  done
  for _ in $(seq 1 100); do pgrep -x CeruleanEchoes >/dev/null || return 0; sleep 0.2; done
  fail "Cerulean Echoes did not quit within 20 seconds. Quit it yourself, then run ce again."
}

# in a function, so bash has read all of it before git may replace this file
main() {
  case "${1:-}" in
    --install) install_ce; return ;;
    -*) echo "usage: ce [branch]   (setup: bash tools/launcher/ce.sh --install)" >&2; exit 2 ;;
  esac
  [ $# -le 1 ] || fail "one branch at most"
  [ -n "$repo" ] || repo="$(cd "$(dirname "$self")/../.." && pwd -P)"
  cd "$repo" || fail "the repo is gone: $repo"
  git fetch origin || exit 1
  if [ -z "${1:-}" ]; then
    git -c advice.detachedHead=false checkout origin/main -- || exit 1
  else
    git checkout "$1" -- || exit 1
    # a branch that is only on this Mac has nothing to pull
    if git rev-parse -q --verify '@{upstream}' >/dev/null 2>&1; then git pull --ff-only || exit 1; fi
  fi
  quit_app
  open -n "$repo/Cerulean Echoes.app"
}
main "$@"; exit
