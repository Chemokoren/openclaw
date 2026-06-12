#!/usr/bin/env bash
set -euo pipefail

UPSTREAM_REMOTE="${UPSTREAM_REMOTE:-upstream}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/openclaw/openclaw.git}"
FORK_REMOTE="${FORK_REMOTE:-fork}"
FORK_URL="${FORK_URL:-git@github.com:Chemokoren/openclaw.git}"
BRANCH="${BRANCH:-main}"

die() {
  printf 'update.sh: %s\n' "$*" >&2
  exit 1
}

run() {
  printf '+'
  printf ' %q' "$@"
  printf '\n'
  "$@"
}

ensure_remote() {
  local name="$1"
  local url="$2"

  if git remote get-url "$name" >/dev/null 2>&1; then
    run git remote set-url "$name" "$url"
  else
    run git remote add "$name" "$url"
  fi
}

git rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
  die "run this from inside the OpenClaw git checkout"

current_branch="$(git branch --show-current)"
if [[ "$current_branch" != "$BRANCH" ]]; then
  die "current branch is '$current_branch'; switch to '$BRANCH' first"
fi

if [[ -n "$(git status --porcelain -- . ':!update.sh')" ]]; then
  die "local changes found; commit, stash, or discard them before updating"
fi

ensure_remote "$UPSTREAM_REMOTE" "$UPSTREAM_URL"
ensure_remote "$FORK_REMOTE" "$FORK_URL"

run git fetch --prune "$UPSTREAM_REMOTE" "$BRANCH"
run git fetch --prune "$FORK_REMOTE" "$BRANCH"
run git merge --ff-only "$UPSTREAM_REMOTE/$BRANCH"
run git push "$FORK_REMOTE" "HEAD:$BRANCH"

printf '\nUpdated %s from %s/%s and pushed to %s:%s.\n' \
  "$BRANCH" "$UPSTREAM_REMOTE" "$BRANCH" "$FORK_URL" "$BRANCH"
