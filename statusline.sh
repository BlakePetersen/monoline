#!/bin/bash

# Catppuccin Mocha status line for Claude Code, styled after btop.
#
# Design: one cohesive dark panel (like a btop box) where each metric is
# identified by a bright colored icon + value rather than by alternating
# segment backgrounds. A gradient fill-bar shows context-window pressure.
#
# Claude Code feeds this script a JSON object on stdin (model, workspace,
# output_style, cost, transcript_path, ...). It is re-run frequently, so
# every command here stays cheap.

input=$(cat)

# --- Catppuccin Mocha palette (r;g;b) -------------------------------------
BASE='30;30;46'
SURFACE0='49;50;68'
SURFACE1='69;71;90'
OVERLAY0='108;112;134'
TEXT='205;214;244'
SUBTEXT='166;173;200'
BLUE='137;180;250'
SAPPHIRE='116;199;236'
TEAL='148;226;213'
GREEN='166;227;161'
YELLOW='249;226;175'
PEACH='250;179;135'
MAROON='235;160;172'
RED='243;139;168'
MAUVE='203;166;247'
LAVENDER='180;190;254'
FLAMINGO='242;205;205'

RESET=$'\033[0m'
fg() { printf '\033[38;2;%sm' "$1"; }
bg() { printf '\033[48;2;%sm' "$1"; }

# Panel background for the whole bar (btop box interior).
PANEL="$BASE"
DIV=$(printf '%s %s│%s ' "$(bg "$PANEL")" "$(fg "$SURFACE1")" "$(bg "$PANEL")")

# icon_seg <icon-color> <icon> <text-color> <text>
icon_seg() {
  printf '%s%s%s %s%s' "$(bg "$PANEL")" "$(fg "$1")" "$2" "$(fg "$3")" "$4"
}

# --- Inputs ----------------------------------------------------------------
cwd=$(echo "$input"        | jq -r '.workspace.current_dir // .cwd // "."')
model=$(echo "$input"      | jq -r '.model.display_name // "Claude"')
style=$(echo "$input"      | jq -r '.output_style.name // ""')
transcript=$(echo "$input" | jq -r '.transcript_path // ""')
exceeds_200k=$(echo "$input" | jq -r '.exceeds_200k_tokens // false')
cost_usd=$(echo "$input"   | jq -r '.cost.total_cost_usd // 0')
lines_added=$(echo "$input"   | jq -r '.cost.total_lines_added // 0')
lines_removed=$(echo "$input" | jq -r '.cost.total_lines_removed // 0')

cd "$cwd" 2>/dev/null || true

# --- Context-window meter (compaction-aware) -------------------------------
# Claude Code auto-compacts before the hard 200k window. We measure usage
# against the COMPACTION threshold so 100% == compaction imminent, and draw a
# btop-style gradient fill bar.
WINDOW=200000
COMPACT_AT=160000        # auto-compact fires near here; this is the meter's full mark
BAR_CELLS=10

context_meter() {
  local used="" pct g_color label
  if [ -n "$transcript" ] && [ -f "$transcript" ]; then
    # newest assistant usage line; cache tokens count toward live context
    used=$(tail -r "$transcript" 2>/dev/null \
      | jq -rc 'select(.message.usage != null) | .message.usage
                | (.input_tokens // 0) + (.cache_read_input_tokens // 0)
                  + (.cache_creation_input_tokens // 0)' 2>/dev/null \
      | head -1)
  fi
  if [ -z "$used" ] || ! [ "$used" -ge 0 ] 2>/dev/null; then
    [ "$exceeds_200k" = "true" ] || { echo ""; return; }
    used=$WINDOW
  fi

  # percent of the compaction budget (can exceed 100 as compaction nears)
  pct=$(( used * 100 / COMPACT_AT ))
  [ "$pct" -gt 100 ] && pct=100

  # gradient: green -> yellow -> peach -> red as the bar fills
  local filled=$(( pct * BAR_CELLS / 100 ))
  [ "$filled" -gt "$BAR_CELLS" ] && filled=$BAR_CELLS
  local bar="" i cell_color
  for ((i = 0; i < BAR_CELLS; i++)); do
    if [ "$i" -lt "$filled" ]; then
      local p=$(( i * 100 / BAR_CELLS ))
      if   [ "$p" -lt 50 ]; then cell_color="$GREEN"
      elif [ "$p" -lt 70 ]; then cell_color="$YELLOW"
      elif [ "$p" -lt 85 ]; then cell_color="$PEACH"
      else                       cell_color="$RED"; fi
      bar+="$(fg "$cell_color")█"
    else
      bar+="$(fg "$SURFACE1")─"
    fi
  done

  # headline color tracks pressure; flag the compaction zone explicitly
  if   [ "$pct" -ge 90 ]; then g_color="$RED";    label="compact!"
  elif [ "$pct" -ge 75 ]; then g_color="$PEACH";  label="${pct}%"
  elif [ "$pct" -ge 50 ]; then g_color="$YELLOW"; label="${pct}%"
  else                         g_color="$GREEN";  label="${pct}%"; fi

  local k=$(( used / 1000 ))
  printf '%s%s󰍛 %s%s %s%s%s %s%dk%s' \
    "$(bg "$PANEL")" "$(fg "$MAUVE")" \
    "$(bg "$PANEL")" "$bar" \
    "$(fg "$g_color")" "$label" \
    "$(bg "$PANEL")" "$(fg "$SUBTEXT")" "$k" "$(bg "$PANEL")"
}

# --- Git -------------------------------------------------------------------
git_seg() {
  git rev-parse --git-dir >/dev/null 2>&1 || { echo ""; return; }
  export GIT_OPTIONAL_LOCKS=0
  local branch
  branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)
  [ -n "$branch" ] || { echo ""; return; }

  local gs staged unstaged untracked conflicts stashes ab ahead behind
  gs=$(git status --porcelain --branch 2>/dev/null)
  staged=$(echo "$gs"    | grep -c '^[AMDRC]')
  unstaged=$(echo "$gs"  | grep -c '^.[MD]')
  untracked=$(echo "$gs" | grep -c '^??')
  conflicts=$(git diff --name-only --diff-filter=U 2>/dev/null | wc -l | tr -d ' ')
  stashes=$(git stash list 2>/dev/null | wc -l | tr -d ' ')
  ab=$(echo "$gs" | head -1 | grep -o '\[.*\]')
  ahead=$(echo  "$ab" | grep -o 'ahead [0-9]*'  | awk '{print $2}')
  behind=$(echo "$ab" | grep -o 'behind [0-9]*' | awk '{print $2}')

  # branch icon color signals overall tree health at a glance
  local icon_color
  if   [ "$conflicts" -gt 0 ]; then icon_color="$RED"
  elif [ "$staged" -gt 0 ] || [ "$unstaged" -gt 0 ] || [ "$untracked" -gt 0 ]; then
    icon_color="$YELLOW"
  else icon_color="$GREEN"; fi

  local out
  out=$(printf '%s%s %s%s%s' "$(bg "$PANEL")" "$(fg "$icon_color")" \
        "$(fg "$TEXT")" "$branch" "$(bg "$PANEL")")
  # per-state counters, each in its own color so they're glance-able
  [ -n "$behind" ] && [ "$behind" -gt 0 ] && out+=$(printf ' %s⇣%s' "$(fg "$SAPPHIRE")" "$behind")
  [ -n "$ahead" ]  && [ "$ahead" -gt 0 ]  && out+=$(printf ' %s⇡%s' "$(fg "$SAPPHIRE")" "$ahead")
  [ "$stashes" -gt 0 ]   && out+=$(printf ' %s*%s'  "$(fg "$MAUVE")"  "$stashes")
  [ "$conflicts" -gt 0 ] && out+=$(printf ' %s%s'  "$(fg "$RED")"    "$conflicts")
  [ "$staged" -gt 0 ]    && out+=$(printf ' %s+%s'  "$(fg "$GREEN")"  "$staged")
  [ "$unstaged" -gt 0 ]  && out+=$(printf ' %s!%s'  "$(fg "$PEACH")"  "$unstaged")
  [ "$untracked" -gt 0 ] && out+=$(printf ' %s?%s'  "$(fg "$OVERLAY0")" "$untracked")
  printf '%s' "$out"
}

# --- Assemble --------------------------------------------------------------
parts=()
parts+=("$(icon_seg "$MAUVE" $'󰚩' "$TEXT" "$model")")

# Directory: in a linked worktree, flag it with a fork glyph (flamingo) and
# show the owning repo so the worktree's origin is unambiguous.
git_dir=$(git rev-parse --git-dir 2>/dev/null)
common_dir=$(git rev-parse --git-common-dir 2>/dev/null)
if [ -n "$common_dir" ] && [ "$git_dir" != "$common_dir" ]; then
  repo=$(basename "$(cd "$common_dir/.." 2>/dev/null && pwd)")
  parts+=("$(icon_seg "$FLAMINGO" $'' "$TEXT" "$repo/$(basename "$cwd")")")
else
  parts+=("$(icon_seg "$BLUE" $'' "$TEXT" "$(basename "$cwd")")")
fi

g=$(git_seg);        [ -n "$g" ] && parts+=("$g")

if [ -n "$style" ] && [ "$style" != "null" ] && [ "$style" != "default" ]; then
  parts+=("$(icon_seg "$TEAL" $'' "$SUBTEXT" "$style")")
fi

c=$(context_meter);  [ -n "$c" ] && parts+=("$c")

cost_txt=$(printf '$%.2f' "$cost_usd")
cost_seg=$(printf '%s%s󰒲 %s%s' "$(bg "$PANEL")" "$(fg "$YELLOW")" "$(fg "$TEXT")" "$cost_txt")
[ "$lines_added" -gt 0 ] 2>/dev/null   && cost_seg+=$(printf ' %s+%s' "$(fg "$GREEN")" "$lines_added")
[ "$lines_removed" -gt 0 ] 2>/dev/null && cost_seg+=$(printf ' %s-%s' "$(fg "$RED")" "$lines_removed")
parts+=("$cost_seg")

# join with divider, wrap in panel bg + leading/trailing pad
out=""
for ((i = 0; i < ${#parts[@]}; i++)); do
  [ "$i" -gt 0 ] && out+="$DIV"
  out+="${parts[$i]}"
done
printf '%s %s %s' "$(bg "$PANEL")" "$out" "$RESET"
