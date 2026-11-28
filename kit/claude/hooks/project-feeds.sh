#!/usr/bin/env bash
# project-feeds.sh — one-way read of every project's summary, for the vault (OneVault).
#
#   project-feeds.sh [digest|full|check|table|decisions] [project ...]
#
#   digest  (default) each project's frontmatter and "Next big items"
#   full    whole summaries (the SessionStart hook: short summaries, so all of them fit)
#   check   one line per project: freshness, unpushed work, format problems
#   table   one Markdown table, a row per project from its frontmatter (status, not ranking)
#   full, digest and check also check the vault's own plan: a "This week" in TODO.md older than
#   ONEVAULT_PLAN_DAYS (7), and Active Focus rows (CLAUDE.md) older than their project's summary.
#   They also check that claude-ai-instructions.md has the same template as the summary command
#   (format, fields, headings): claude.ai projects can't be refreshed, so their copy drifts silently.
#   decisions  the vault's DECISIONS.md, then each project's docs/decisions.md on GitHub
#              (the decision lines only; never loaded at session start, read on request)
#
# Projects: .claude/project-feeds/registry.tsv. Format: the template inside
# .claude/project-feeds/summary-command.md (edit that file to change the format everywhere).
# Code projects are read from GitHub (origin/main, fetched here). Nothing here writes to a project.
# Written for macOS's bash 3.2 (no associative arrays, no mapfile, no `timeout`).

set -u

VAULT="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
FEEDS="$VAULT/.claude/project-feeds"
REGISTRY="$FEEDS/registry.tsv"
COMMAND="$FEEDS/summary-command.md"
SUMMARY_PATH="docs/PROJECT-SUMMARY.md"
DECISIONS_PATH="docs/decisions.md"
VAULT_DECISIONS="$VAULT/DECISIONS.md"
REF="origin/main"
FETCH_TIMEOUT="${ONEVAULT_FETCH_TIMEOUT:-10}"  # seconds, fetches run in parallel
STALE_DAYS="${ONEVAULT_STALE_DAYS:-14}"     # file feeds older than this are flagged
PLAN_DAYS="${ONEVAULT_PLAN_DAYS:-7}"        # a "This week" in TODO.md older than this is flagged

mode="digest"
case "${1:-}" in
  digest|full|check|table|decisions) mode="$1"; shift ;;
esac
wanted=" $* "
tab=$(printf '\t')

# ---------- helpers ----------

expand_path() {   # ~/x -> $HOME/x; relative -> under the vault
  # shellcheck disable=SC2088  # matching a literal "~" from the registry is the point
  case "$1" in
    "~"|"~/"*) printf '%s\n' "$HOME${1#\~}" ;;
    /*)        printf '%s\n' "$1" ;;
    *)         printf '%s\n' "$VAULT/$1" ;;
  esac
}

with_timeout() {  # with_timeout SECS cmd ... ; returns 124 on timeout
  secs=$1; shift
  "$@" >/dev/null 2>&1 &
  pid=$!
  ticks=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$ticks" -ge $((secs * 10)) ]; then
      kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
      return 124
    fi
    sleep 0.1
    ticks=$((ticks + 1))
  done
  wait "$pid"
}

template() {      # template [FILE]: the markdown template inside FILE's ```markdown fence (default: the summary command)
  awk '/^```markdown/ { p = 1; next } p && /^```/ { exit } p { print }' "${1:-$COMMAND}" 2>/dev/null
}

frontmatter() {   # print the frontmatter block, delimiters included
  awk 'NR==1 { if ($0 != "---") exit; print; next } { print; if ($0 == "---") exit }'
}

fm_keys() {       # the frontmatter keys, one per line
  awk 'NR==1 { if ($0 != "---") exit; next } $0 == "---" { exit } { i = index($0, ":"); if (i) print substr($0, 1, i - 1) }'
}

fm_value() {      # fm_value KEY < text
  awk -v k="$1" '
    NR==1 { if ($0 != "---") exit; next }
    $0 == "---" { exit }
    { i = index($0, ":"); if (i && substr($0, 1, i - 1) == k) {
        v = substr($0, i + 1); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v); print v; exit } }'
}

section() {       # section "Next big items" < text : that "## ..." section, heading included
  awk -v n="## $1" '$0 == n { p = 1; print; next } p && /^## / { exit } p { print }'
}

days_since() {    # days_since YYYY-MM-DD (BSD date on macOS, GNU date elsewhere)
  s=$(date -j -f %Y-%m-%d "$1" +%s 2>/dev/null || date -d "$1" +%s 2>/dev/null) || return 1
  echo $(( ($(date +%s) - s) / 86400 ))
}

TEMPLATE=$(template)
REQ_KEYS=$(printf '%s\n' "$TEMPLATE" | fm_keys)
REQ_HEADINGS=$(printf '%s\n' "$TEMPLATE" | grep '^## ')
FORMAT=$(printf '%s\n' "$TEMPLATE" | fm_value format)
INSTRUCTIONS="$FEEDS/claude-ai-instructions.md"

instructions_drift() {  # how the claude.ai copy of the template differs from the contract, or nothing
  [ -f "$INSTRUCTIONS" ] && [ -n "$TEMPLATE" ] || return 0
  other=$(template "$INSTRUCTIONS")
  d=""
  f=$(printf '%s\n' "$other" | fm_value format)
  [ "$f" = "$FORMAT" ] || d="$d format:${f:-none}(expected $FORMAT)"
  keys=$(printf '%s\n' "$other" | fm_keys)
  heads=$(printf '%s\n' "$other" | grep '^## ')
  for k in $REQ_KEYS; do printf '%s\n' "$keys" | grep -qxF "$k" || d="$d missing:$k"; done
  for k in $keys; do printf '%s\n' "$REQ_KEYS" | grep -qxF "$k" || d="$d extra:$k"; done
  [ "$heads" = "$REQ_HEADINGS" ] || d="$d headings differ"
  printf '%s' "${d# }"
}

file_projects() {  # the registry's file feeds (claude.ai projects and others without a repo), comma-separated
  awk -F'\t' '$1 !~ /^#/ && $2 == "file" { printf "%s%s", (n++ ? ", " : ""), $1 }' "$REGISTRY"
}

validate() {      # format problems for the summary in $text, or nothing
  [ -n "$TEMPLATE" ] || { printf 'no template found in %s' "$COMMAND"; return; }
  problems=""
  f=$(printf '%s\n' "$text" | fm_value format)
  [ "$f" = "$FORMAT" ] || problems="$problems format:${f:-none}(expected $FORMAT)"
  for k in $REQ_KEYS; do
    [ -n "$(printf '%s\n' "$text" | fm_value "$k")" ] || problems="$problems missing:$k"
  done
  while IFS= read -r h; do
    [ -z "$h" ] || printf '%s\n' "$text" | grep -qxF "$h" || problems="$problems missing:\"$h\""
  done <<EOF
$REQ_HEADINGS
EOF
  printf '%s' "${problems# }"
}

# ---------- per-project read; sets text and fresh ----------

read_git() {      # read_git REPO FETCHSTATUS FLOW
  repo=$1
  text="" fresh="" note=""
  if ! git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
    fresh="repo not found at $repo"; return
  fi
  [ "$2" = ok ] || note="; fetch failed, showing GitHub as last fetched"
  if ! git -C "$repo" rev-parse --verify -q "$REF" >/dev/null; then
    fresh="no $REF in $repo$note"; return
  fi
  # local commits not on GitHub yet, for every flow (the vault flow returns early below)
  if git -C "$repo" rev-parse --verify -q main >/dev/null; then
    unpushed=$(git -C "$repo" rev-list --count "$REF..main")
    [ "$unpushed" -gt 0 ] && note="$note; $unpushed local commit(s) on main not pushed"
  fi
  if [ "${3:-}" = vault ]; then   # public repo: the summary lives in the vault, keyed to its commit
    vfile="$FEEDS/$name.md"
    if [ ! -f "$vfile" ]; then
      fresh="MISSING: no vault copy at .claude/project-feeds/$name.md (run /refresh $name)$note"; return
    fi
    text=$(cat "$vfile")
    c=$(printf '%s\n' "$text" | fm_value commit)
    upd=$(printf '%s\n' "$text" | fm_value updated)
    if [ -n "$c" ] && git -C "$repo" merge-base --is-ancestor "$c" "$REF" 2>/dev/null; then
      newer=$(git -C "$repo" rev-list --first-parent --count "$c..$REF")
      if [ "$newer" -eq 0 ]; then
        fresh="current: summary (vault copy) from $upd, nothing landed on GitHub since"
      else
        fresh="STALE: summary (vault copy) from $upd; $newer change(s) landed on GitHub since (run /refresh $name)"
      fi
    else
      fresh="STALE: vault copy's commit '${c:-none}' is not on $REF (run /refresh $name)"
    fi
    fresh="$fresh$note"; return
  fi
  if text=$(git -C "$repo" show "$REF:$SUMMARY_PATH" 2>/dev/null) && [ -n "$text" ]; then
    # first-parent: count what landed on main (commits and merged PRs) after the summary did
    last=$(git -C "$repo" log --first-parent -1 --format=%h "$REF" -- "$SUMMARY_PATH")
    lastdate=$(git -C "$repo" log -1 --format=%cs "$last")
    newer=$(git -C "$repo" rev-list --first-parent --count "$last..$REF")
    if [ "$newer" -eq 0 ]; then
      fresh="current: summary from $lastdate, nothing landed on GitHub since"
    else
      fresh="STALE: summary from $lastdate; $newer change(s) landed on GitHub since (run /refresh $name)"
    fi
  else
    fresh="MISSING: no $SUMMARY_PATH on GitHub (run /refresh $name)"
  fi
  fresh="$fresh$note"
}

read_file() {     # read_file PATH
  text="" fresh=""
  if [ ! -f "$1" ]; then fresh="MISSING: no feed file at $1"; return; fi
  text=$(cat "$1")
  upd=$(printf '%s\n' "$text" | fm_value updated)
  if age=$(days_since "$upd"); then
    if [ "$age" -gt "$STALE_DAYS" ]; then
      fresh="STALE: updated $upd, $age day(s) ago (paste a fresh summary from its claude.ai project)"
    else
      fresh="current: updated $upd, $age day(s) ago"
    fi
  else
    fresh="unknown age: no valid 'updated' date"
  fi
}

short_fresh() {  # the freshness line, shortened for a table cell (uses fresh and problems)
  case "$fresh" in
    current*) s="current" ;;
    STALE*)
      n=$(printf '%s\n' "$fresh" | sed -n 's/.*; \([0-9][0-9]*\) change(s) landed.*/\1/p')
      d=$(printf '%s\n' "$fresh" | sed -n 's/.*, \([0-9][0-9]*\) day(s) ago.*/\1/p')
      if [ -n "$n" ]; then s="STALE, $n change(s)"
      elif [ -n "$d" ]; then s="STALE, $d day(s)"
      else s="STALE"; fi ;;
    MISSING*) s="MISSING" ;;
    *) s=${fresh%%;*} ;;
  esac
  case "$fresh" in *"not pushed"*) s="$s; not pushed" ;; esac
  case "$fresh" in *"fetch failed"*) s="$s; fetch failed" ;; esac
  [ -n "$problems" ] && s="$s; FORMAT"
  printf '%s' "$s"
}

cell() {          # a table cell: "-" when empty, pipes escaped
  printf '%s' "${1:--}" | sed 's/|/\\|/g'
}

# ---------- the vault's own plan ----------

row_date() {      # row_date PROJECT : newest date in its Active Focus row(s); "none" if no date; nothing if no row
  [ -f "$VAULT/CLAUDE.md" ] || return 0
  awk -v n="$1" '
    function norm(x) { x = tolower(x); gsub(/[^a-z0-9]/, "", x); return x }
    /^## / { af = ($0 ~ /^## Active Focus/); next }
    af && /^\|/ && $0 !~ /^\|[-: |]+$/ {
      split($0, c, "|"); item = norm(c[2])
      if (item == "" || item == "item" || !index(item, norm(n))) next
      found = 1; line = $0
      while (match(line, /[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]/)) {
        d = substr(line, RSTART, RLENGTH); if (d > max) max = d; line = substr(line, RSTART + RLENGTH) }
    }
    END { if (found) print (max == "" ? "none" : max) }' "$VAULT/CLAUDE.md"
}

week_check() {    # a problem with TODO.md's "This week", or nothing
  t="$VAULT/TODO.md"
  [ -f "$t" ] || { echo "no TODO.md in the vault (plan the week)"; return; }
  h=$(grep -m1 '^## This week' "$t")
  [ -n "$h" ] || { echo "no \"This week\" section in TODO.md (plan the week)"; return; }
  wd=$(printf '%s\n' "$h" | sed -n 's/.*\([0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]\).*/\1/p')
  [ -n "$wd" ] || { echo "\"This week\" in TODO.md has no date (plan the week)"; return; }
  wage=$(days_since "$wd") || return 0
  [ "$wage" -gt "$PLAN_DAYS" ] && echo "\"This week\" in TODO.md is from $wd, $wage day(s) ago (plan the week)"
  return 0
}

selected() { [ "$wanted" = "  " ] || case "$wanted" in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

# ---------- main ----------

if [ ! -f "$REGISTRY" ]; then
  echo "project-feeds: no registry at $REGISTRY"; exit 0
fi

# 1. fetch every selected git project in parallel
STATUS_DIR=$(mktemp -d "${TMPDIR:-/tmp}/project-feeds.XXXXXX")
trap 'rm -rf "$STATUS_DIR"' EXIT
while IFS="$tab" read -r name type loc _flow || [ -n "${name:-}" ]; do
  case "$name" in ''|'#'*) continue ;; esac
  if [ "$type" != git ] || ! selected "$name"; then continue; fi
  repo=$(expand_path "$loc")
  ( GIT_TERMINAL_PROMPT=0 with_timeout "$FETCH_TIMEOUT" git -C "$repo" fetch --quiet origin \
      && echo ok > "$STATUS_DIR/$name" || echo failed > "$STATUS_DIR/$name" ) &
done < "$REGISTRY"
wait

# 2. read and print
if [ "$mode" = "decisions" ]; then
  echo "# Decisions, $(date +%Y-%m-%d)"
  echo "One line each: date · tags · decision · why · where. Vault: DECISIONS.md. Projects: $DECISIONS_PATH on $REF."
  echo
  if [ "$wanted" = "  " ] || selected vault; then
    echo "## vault"
    if [ -f "$VAULT_DECISIONS" ]; then grep '^- ' "$VAULT_DECISIONS" || echo "(no decisions yet)"
    else echo "(no DECISIONS.md in the vault)"; fi
    echo
  fi
  [ "$wanted" = " vault " ] && exit 0
  nolog=""
fi

if [ "$mode" = "table" ]; then
  echo "# Projects at a glance, $(date +%Y-%m-%d)"
  echo "Status from each summary's frontmatter. The ranking is the vault's (Active Focus in CLAUDE.md), not this table's."
  echo
  echo "| Project | Status | Stage | Next action | Blocked on | Freshness |"
  echo "|---|---|---|---|---|---|"
fi

if [ "$mode" != "check" ] && [ "$mode" != "decisions" ] && [ "$mode" != "table" ]; then
  echo "# Project feeds (read-only), $(date +%Y-%m-%d)"
  echo "Summaries are written in each project, in the format set by .claude/project-feeds/summary-command.md. Full text: /projects [name]. Regenerate: /refresh [name|all]."
  echo
fi

found=0
plan=""
while IFS="$tab" read -r name type loc flow || [ -n "${name:-}" ]; do
  case "$name" in ''|'#'*) continue ;; esac
  selected "$name" || continue
  found=1
  loc=$(expand_path "$loc")
  if [ "$mode" = "decisions" ]; then
    [ "$type" = git ] || continue
    lines=$(git -C "$loc" show "$REF:$DECISIONS_PATH" 2>/dev/null | grep '^- ')
    if [ -z "$lines" ]; then nolog="$nolog $name"; continue; fi
    echo "## $name"
    [ "$(cat "$STATUS_DIR/$name" 2>/dev/null)" = ok ] || echo "(fetch failed, showing GitHub as last fetched)"
    printf '%s\n' "$lines"
    echo
    continue
  fi
  case "$type" in
    git)  read_git "$loc" "$(cat "$STATUS_DIR/$name" 2>/dev/null || echo failed)" "${flow:-}" ;;
    file) read_file "$loc" ;;
    *)    text=""; fresh="unknown type '$type' in registry" ;;
  esac

  problems=""
  [ -n "$text" ] && problems=$(validate)

  if [ -n "$text" ]; then   # is the vault's Active Focus row behind this project's summary?
    su=$(printf '%s\n' "$text" | fm_value updated)
    rd=$(row_date "$name")
    if [ -n "$su" ] && [ -n "$rd" ] && [ "$rd" != none ] && [ "$su" \> "$rd" ]; then
      plan="${plan}Active Focus row for $name is older than its summary (row's newest date $rd, summary from $su): compare them
"
    fi
  fi

  if [ "$mode" = "table" ]; then
    v() { printf '%s\n' "$text" | fm_value "$1"; }
    printf '| %s | %s | %s | %s | %s | %s |\n' "$(cell "$name")" "$(cell "$(v status)")" "$(cell "$(v stage)")" \
      "$(cell "$(v next_action)")" "$(cell "$(v blocked_on)")" "$(cell "$(short_fresh)")"
    continue
  fi

  if [ "$mode" = "check" ]; then
    line="$name: $fresh"
    [ -n "$problems" ] && line="$line | FORMAT: $problems"
    echo "$line"
    continue
  fi

  status=$(printf '%s\n' "$text" | fm_value status)
  stage=$(printf '%s\n' "$text" | fm_value stage)
  echo "## $name${status:+ ($status)}${stage:+: $stage}"
  echo "freshness: $fresh"
  [ -n "$problems" ] && echo "FORMAT PROBLEMS: $problems (run /refresh $name)"
  if [ -n "$text" ]; then
    echo
    if [ "$mode" = "full" ]; then
      printf '%s\n' "$text"
    else
      printf '%s\n' "$text" | frontmatter
      echo
      printf '%s\n' "$text" | section "Next big items"
    fi
  fi
  echo
done < "$REGISTRY"

[ "$mode" = "decisions" ] && [ -n "${nolog:-}" ] && echo "No decision log yet:$nolog"

case "$mode" in full|digest|check)   # the vault's own plan; the week only when no names were given
  [ "$wanted" = "  " ] && w=$(week_check) && [ -n "$w" ] && plan="$w
$plan"
  if [ "$mode" = check ]; then
    if [ -n "$plan" ]; then printf '%s' "$plan" | sed 's/^/vault plan: STALE: /'
    elif [ "$wanted" = "  " ]; then echo "vault plan: current"; fi
  elif [ -n "$plan" ]; then
    echo "## Vault plan"
    printf '%s' "$plan" | sed 's/^/STALE: /'
    echo "Bring the plan up to date before planning (see \"Project feeds\" in CLAUDE.md)."
    echo
  elif [ "$wanted" = "  " ]; then
    echo "## Vault plan"
    echo "current: \"This week\" is recent and no Active Focus row is older than its project's summary"
    echo
  fi
;; esac

case "$mode" in full|digest|check)   # the claude.ai copy of the template; only when no names were given
  if [ "$wanted" = "  " ] && [ -f "$INSTRUCTIONS" ]; then
    drift=$(instructions_drift)
    fp=$(file_projects)
    if [ -n "$drift" ]; then
      where="any claude.ai project you add"
      [ -n "$fp" ] && where="these projects: $fp"
      msg="OUT OF DATE: $drift. Update .claude/project-feeds/claude-ai-instructions.md to match summary-command.md, then paste it into $where."
      if [ "$mode" = check ]; then echo "claude.ai template: $msg"
      else echo "## claude.ai template"; echo "$msg"; echo; fi
    elif [ "$mode" = check ]; then
      echo "claude.ai template: current (matches summary-command.md)"
    fi
  fi
;; esac

if [ "$found" -eq 0 ] && ! { [ "$mode" = "decisions" ] && selected vault; }; then
  if [ "$wanted" = "  " ]; then echo "project-feeds: registry has no projects"
  else echo "project-feeds: no project named:$wanted(see $REGISTRY)"; fi
fi
exit 0
