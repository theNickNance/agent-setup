# Agent Config Setup

Nick's personal agent setup for Claude Code, Codex, OpenCode, and Gemini (Antigravity).

It holds one global rules file and one list of shared skills. `install.sh` links both into each provider, so every agent works from the same instructions.

This repo is personal setup only. The Benali software factory keeps its own rules in the workspace's `AGENTS.md` files and in `benali-factory`, and the factory skills check those themselves (Linear PLAT-199). Don't put factory rules here.

## Repository shape

```text
AGENTS.md          # The global rules, for every provider
providers.conf     # Where each provider reads global rules and skills
skills.list        # Skills linked into every provider's skills folder
install.sh         # Links everything; `doctor` checks it
skills/            # Workflow skills: source material for projects, never global
templates/         # design_system.md, linked into Claude, Codex, and OpenCode
profiles/          # Project AGENTS.md starters (generic, nextjs-webapp)
platforms/         # Provider-specific extras (Codex config, OpenCode commands)
docs/              # Machine setup and workspace context
```

## Install

```bash
./install.sh            # link every provider
./install.sh gemini     # link one provider
./install.sh --dry-run  # show what would change
./install.sh doctor     # check every link; changes nothing
```

`install.sh` links instead of copying. A link can't drift: editing `~/.claude/CLAUDE.md` edits `AGENTS.md` here, so commit that change in this repo.

If a regular file sits where a link should go, `install.sh` moves it to `<name>.bak-<time>` first. It never touches a real folder in a skill link's place. `doctor` reports it as `BLOCKED` instead.

## Providers

`providers.conf` is the only place that knows each provider's paths:

| Provider | Global rules | Skills |
|---|---|---|
| Claude | `~/.claude/CLAUDE.md` | `~/.claude/skills` |
| Codex | `~/.codex/AGENTS.md` | `~/.agents/skills` |
| OpenCode | `~/.config/opencode/AGENTS.md` | none |
| Gemini | `~/.gemini/GEMINI.md` | `~/.gemini/config/skills` |

These paths were checked with canary files on 2026-12-16 (Linear PLAT-194). If a provider moves its paths, change its row and run `./install.sh`.

Agent Desk runs Gemini in a private home folder. Desk carries `~/.gemini/GEMINI.md` and `~/.gemini/config/skills` into that folder itself (Linear DESK-129), so this repo only targets the standard paths.

Codex also gets a config line, `project_doc_fallback_filenames = ["CLAUDE.md"]`, so it reads repos that still keep only a CLAUDE.md. Remove it from `platforms/codex/config.snippet.toml` and `install.sh` once no repo keeps a CLAUDE.md (Linear PLAT-196).

## Skills

`skills.list` names each shared skill and its source folder. To share a skill:

1. Add a line to `skills.list` with the skill's name and its source folder.
2. Run `./install.sh`.

`doctor` lists each entry in a provider's skills folder that `skills.list` doesn't manage, so a skill installed by hand doesn't go unnoticed.

The skills under `skills/` here (`/plan`, `/tasks`, `/adr`, `/review`, `/tdd`, `/init-docs`, `/design-ingest`, `/managing-up`) are workflow source material for projects. They're deliberately not installed globally. `doctor` reports a global skill that shares one of their names.

## Project profiles

Profiles copy a starter `AGENTS.md`, plus companion files, into a project. The project then owns and edits that copy.

```bash
./install.sh list
./install.sh profile nextjs-webapp ~/code/my-app
```

Profiles install `AGENTS.md` only. Claude Code reads `AGENTS.md` when a folder has no `CLAUDE.md` (since 2.1.277), so projects keep no `CLAUDE.md`.

## Benali workspace

Clone and bootstrap the full Benali workspace (meta-repo plus every leaf repo):

```bash
./install.sh workspace                # default target: ~/Projects/Benali
./install.sh workspace ~/code/Benali
```

Requires `gh auth login` (private repos). It's safe to re-run: an existing workspace is detected and the clone is skipped, and `bootstrap.sh` skips existing leaf repos.

See `docs/machine-setup.md` for the full new-machine sequence.
