# monoline

A vibrant, glance-able [Claude Code](https://claude.com/claude-code) status line —
[Catppuccin Mocha](https://github.com/catppuccin/catppuccin) palette, styled after
[btop](https://github.com/aristocratos/btop).

```
 󰚩 Opus 4.8 │  monodex │  main !1 ?3 │  learning │ 󰍛 ██████──── 60% 96k │ 󰒲 $0.42 +120 -18
```

One cohesive dark panel where each metric is identified by a bright colored icon,
not by alternating backgrounds. A gradient fill-bar shows context-window pressure
so you can see compaction coming.

## Segments

| Segment | Shows |
|---|---|
| 󰚩 **Model** | Active model display name |
|  **Directory** | Current dir. In a git worktree, turns flamingo and shows `repo/worktree-dir` |
|  **Git** | Branch (icon color = tree health) + per-state counters: `⇡⇣` ahead/behind, `*` stash, `` conflicts, `+` staged, `!` unstaged, `?` untracked |
|  **Output style** | Active Claude Code output style (hidden when `default`) |
| 󰍛 **Context** | Compaction-aware gradient meter + `%` + tokens used. `compact!` in red when imminent. Hidden until a transcript exists |
| 󰒲 **Cost** | Session cost + lines added/removed |

## Requirements

- A terminal with a **Nerd Font** (for the powerline/material glyphs). Ghostty's
  bundled JetBrains Mono works out of the box.
- **24-bit true color** terminal support.
- [`jq`](https://jqlang.github.io/jq/) — `brew install jq`
- macOS: the context meter uses `tail -r`. On Linux, swap it for `tac` (see below).

## Install

```sh
git clone https://github.com/BlakePetersen/monoline.git
cd monoline
./install.sh
```

Open a new Claude Code prompt to see it. The installer copies `statusline.sh`
to `~/.claude/statusline-command.sh` and merges a `statusLine` block into
`~/.claude/settings.json` without touching your other settings.

### Syncing edits

The repo and the live `~/.claude/statusline-command.sh` are independent copies.
The two directions:

| Direction | Command |
|---|---|
| repo → live (deploy a change) | `./install.sh` |
| live → repo (capture an in-place edit) | `./sync.sh` |

`sync.sh` is a no-op when the two are already identical, so it's safe to run
before every commit.

## Tuning

Edit the constants near the top of `statusline.sh`:

| Constant | Default | Meaning |
|---|---|---|
| `COMPACT_AT` | `160000` | Token count the context meter treats as "full" (auto-compaction threshold). 100% = compaction imminent |
| `WINDOW` | `200000` | Hard context-window size (fallback when `exceeds_200k_tokens` is set) |
| `BAR_CELLS` | `10` | Width of the context meter bar |

### Linux

The context meter reads the newest transcript line with the BSD-only `tail -r`.
On Linux, replace `tail -r "$transcript"` with `tac "$transcript"`.

## License

MIT
