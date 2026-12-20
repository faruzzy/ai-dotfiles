# ai-dotfiles

Personal config for Claude Code, Codex, and Antigravity (`agy`): global instructions, skills, and settings, symlinked into `~/.claude`, `~/.codex`, and `~/.gemini`.

```bash
./install.sh --dry-run   # show what would change
./install.sh             # apply (idempotent; backups go to ~/.ai-dotfiles-backup/)
```

## What goes where

| In this repo | Installed as | How |
|---|---|---|
| `global/AGENTS.md` | `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/config/AGENTS.md` | symlink (one file for all tools) |
| `skills/<name>/` | `~/.claude/skills/<name>`, `~/.codex/skills/<name>`, `~/.gemini/config/skills/<name>` | symlink per skill |
| `claude/settings.json` | `~/.claude/settings.json` | symlink |
| `codex/ai-dotfiles.rules` | `~/.codex/rules/ai-dotfiles.rules` | symlink |
| `codex/config.base.toml` | keys inside `~/.codex/config.toml` | merged, because the Codex app owns that file |
| `agy/settings.base.json` | keys & permission lists inside `~/.gemini/antigravity-cli/settings.json` | merged, because `settings.json` holds machine-specific `trustedWorkspaces` and local approvals |
| `mcp/servers.txt` | Claude Code (user scope), Codex, and Antigravity MCP config | `claude mcp add` / `codex mcp add` / `agy mcp add`, skipped if already registered |

## Skills

| Skill | Use it for |
|---|---|
| `grilling` / `/grill-me` | Interview me in rounds, with a recommended answer for each question, before planning |
| `spec-driven-development` | Write a spec before a new project or significant feature |
| `planning-and-task-breakdown` | Turn a spec into ordered, verifiable tasks / milestones |
| `incremental-implementation` | Build in thin slices, verifying each one |
| `tdd` | Red → green, testing at agreed seams |
| `diagnosing-bugs` | Build a failing feedback loop before hypothesising |
| `file-upstream` | Report a dependency bug upstream: minimal repro, check HEAD and existing reports, draft an issue or small PR for me to submit |
| `/blast-radius` | What a change could break beyond the diff, with the one fact it's safe because of proven by running code |
| `source-driven-development` | Check official docs for the installed version before coding |
| `shipping-and-launch` | Pre-deploy checklist, staged rollout, rollback plan |
| `wizard` | Generate an interactive script for steps only I can do (AWS console, secrets) |
| `red-team` | Adversarial review that questions the premise first; "ship it" is a valid verdict |
| `accretion-bouncer` | Audit a diff for bloat (helpers, conversion passes, cleanup loops) and find the reframing that deletes it; trims on request. Idea from [paulirish/skills](https://github.com/paulirish/skills) |
| `/reckoning` | Read-only audit of an overgrown repo: hotspots, a design from scratch to compare against, policy questions, then a ranked list of moves for me to pick. Idea from [paulirish/skills](https://github.com/paulirish/skills) |
| `fallow` | TS/JS check for unused code, circular imports, duplication; `audit` after edits |
| `socratic-tutor` | "Teach me X": diagnostic, skill map, one question at a time, until mastery; progress saved per topic |
| `rederive` | Learn a codebase (mine or open source) by re-deriving its design decisions through Socratic questions |
| `/debug-coach` | Coach me to a bug's root cause with evidence and contradicted theories instead of the answer; difficulty adapts from a learning log |
| `/handoff` | Summarise the session for a fresh agent |
| `/understand-change` | Walk me through a PR or this session's changes until I can explain them: checklist, explain-back, quizzes |
| `writing-for-agents` | Editing skills, CLAUDE.md, AGENTS.md (including this repo) |

Sources, pinned commits, and local modifications: [VENDORED.md](VENDORED.md).

## Adding a skill

Drop a directory with a `SKILL.md` into `skills/`, add a row to `VENDORED.md` if it came from elsewhere, and re-run `./install.sh`. Deleting a skill here and re-running removes its stale links.

`npx skills add -g` installs into `~/.agents/skills` on this machine only. To share such a skill, copy it into `skills/`, record it in `VENDORED.md`, then `npx skills remove -g <name>` before re-running `./install.sh`. Codex also reads `~/.agents/skills`, so keeping both copies shows the skill twice.

## License

MIT ([LICENSE](LICENSE)). Vendored skills keep their upstream licenses, in [LICENSES/](LICENSES/).
