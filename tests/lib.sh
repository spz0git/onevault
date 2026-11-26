# shellcheck shell=bash
# lib.sh — build a throwaway vault and project repos, for tests/run.sh and demo/run.sh.
#
# Everything lives under one temp folder: a fake HOME with ~/Vault and ~/Projects, and a
# bare "origin" repo per project standing in for GitHub. No network, no real GitHub.

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SH="${TEST_BASH:-bash}"   # the bash that runs the kit's scripts (CI: /bin/bash 3.2 on macOS)
command -v "$SH" >/dev/null || { echo "TEST_BASH: no such shell: $SH"; exit 2; }
TODAY=$(date +%Y-%m-%d)

sandbox() {       # sets T, HOME, VAULT; isolates git from the user's own config
  T=$(mktemp -d "${TMPDIR:-/tmp}/onevault-test.XXXXXX")
  export HOME="$T/home"
  export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$T/gitconfig"
  git config --global user.name "Test Owner"
  git config --global user.email "owner@example.com"
  git config --global init.defaultBranch main
  git config --global commit.gpgsign false
  git config --global advice.detachedHead false
  unset CLAUDE_CODE_REMOTE CLAUDECODE
  VAULT="$HOME/Vault"
  export CLAUDE_PROJECT_DIR="$VAULT"
  mkdir -p "$VAULT/.claude" "$HOME/Projects" "$T/origin" "$T/bin"
  cp -R "$ROOT/kit/claude/hooks" "$ROOT/kit/claude/commands" "$ROOT/kit/claude/project-feeds" "$VAULT/.claude/"
  cp "$ROOT/kit/DECISIONS.md" "$ROOT/kit/TODO.md" "$VAULT/"
  grep '^#' "$ROOT/kit/claude/project-feeds/registry.tsv" > "$VAULT/.claude/project-feeds/registry.tsv"
}

cleanup_sandbox() { [ -n "${T:-}" ] && rm -rf "$T"; }

register() {      # register NAME TYPE LOCATION FLOW
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$4" >> "$VAULT/.claude/project-feeds/registry.tsv"
}

stamp() {         # stamp FILE COMMIT DATE : the summary with its commit and updated fields set
  sed -e "s/^commit: .*/commit: $2/" -e "s/^updated: .*/updated: $3/" "$1"
}

commit_file() {   # commit_file REPO PATH TEXT MESSAGE
  mkdir -p "$(dirname "$1/$2")"
  printf '%s\n' "$3" > "$1/$2"
  git -C "$1" add "$2" && git -C "$1" commit -q -m "$4"
}

project() {       # project NAME FLOW [SUMMARY_FILE] : origin + clone at ~/Projects/NAME, registered
  name=$1 flow=$2 summary=${3:-}
  origin="$T/origin/$name.git" clone="$HOME/Projects/$name"
  git init -q --bare "$origin"
  git clone -q "$origin" "$clone" 2>/dev/null
  commit_file "$clone" README.md "# $name" "Start $name"
  commit_file "$clone" src/app.txt "v1" "First feature"
  if [ -n "$summary" ]; then
    head=$(git -C "$clone" rev-parse --short HEAD)
    if [ "$flow" = vault ]; then
      stamp "$summary" "$head" "$TODAY" > "$VAULT/.claude/project-feeds/$name.md"
    else
      commit_file "$clone" docs/PROJECT-SUMMARY.md "$(stamp "$summary" "$head" "$TODAY")" "docs: project summary"
    fi
  fi
  git -C "$clone" push -q -u origin main 2>/dev/null
  # shellcheck disable=SC2088  # the registry holds a literal ~/ path, as a real one does
  register "$name" git "~/Projects/$name" "$flow"
}

land() {          # land NAME : one more commit on GitHub's main (pushed from the clone)
  clone="$HOME/Projects/$1"
  commit_file "$clone" src/app.txt "$(date +%s)$RANDOM" "Another change"
  git -C "$clone" push -q origin main 2>/dev/null
}

file_feed() {     # file_feed NAME SUMMARY_FILE DATE
  stamp "$2" - "$3" > "$VAULT/.claude/project-feeds/$1.md"
  register "$1" file ".claude/project-feeds/$1.md" -
}

stubs() {         # a fake `claude` and `gh` for run-summary.sh, in $T/bin
  cat > "$T/bin/claude" <<'EOF'
#!/usr/bin/env bash
# Fake headless Claude: writes $STUB_SUMMARY as docs/PROJECT-SUMMARY.md, stamped like /summary would
# (STUB_SUMMARY=keep leaves the existing summary as it is). Logs what it saw to $STUB_LOG.
[ -n "${STUB_SUMMARY:-}" ] || { echo "no STUB_SUMMARY"; exit 1; }
{ [ -e .claude/commands/summary.md ] && echo "command file: yes" || echo "command file: no"
  printf 'prompt: %s\n' "$2"; } > "$STUB_LOG"
[ "$STUB_SUMMARY" = keep ] && { echo "summary already current"; exit 0; }
mkdir -p docs
sed -e "s/^commit: .*/commit: $(git rev-parse --short HEAD)/" -e "s/^updated: .*/updated: $(date +%Y-%m-%d)/" \
  "$STUB_SUMMARY" > docs/PROJECT-SUMMARY.md
echo "stage: $(awk -F': ' '$1 == "stage" { print $2; exit }' docs/PROJECT-SUMMARY.md)"
EOF
  cat > "$T/bin/gh" <<'EOF'
#!/usr/bin/env bash
# Fake gh: "pr create" prints a URL; "pr merge" fast-forwards origin's main to this worktree's HEAD.
case "$1 $2" in
  "pr create") echo "https://github.com/example/project/pull/7" ;;
  "pr merge")  git push -q origin HEAD:main ;;
  *) echo "fake gh: unsupported: $*" >&2; exit 1 ;;
esac
EOF
  chmod +x "$T/bin/claude" "$T/bin/gh"
  export CLAUDE_BIN="$T/bin/claude" GH_BIN="$T/bin/gh" STUB_LOG="$T/claude.log"
}

feeds()   { "$SH" "$VAULT/.claude/hooks/project-feeds.sh" "$@" 2>&1; }
summary() { "$SH" "$VAULT/.claude/hooks/run-summary.sh" "$@" 2>&1; }
cloud()   { "$SH" "$VAULT/.claude/hooks/cloud-repos.sh" "$@" 2>&1; }
