# Changelog

## Unreleased

- Add Pi support: identify the active session from the JSONL file written since that Pi process started (or the one its command line names), and resume it with `pi --session <id>`.
- Add Pi-Bolt support: Pi-Bolt uses the same session folders and detection as Pi and resumes with `pi-bolt --session <id>`.

## 0.2.0 (2026-12-06)

- Leaves alone a pane that Rex starts a program in again itself (Program Resume, Rex 1.0 and later), so a conversation is never resumed twice. Rex 1.0 resumes Claude Code itself; Codex is still resumed by this tool.

## 0.1.1 (2026-11-24)

- Fix: when Rex stopped again while a restore was still running, such as a force quit right after a restart, the agents it hadn't finished were lost. The next restart now restores them too.

## 0.1.0 (2026-11-16)

First release.

- Records which Claude Code or Codex conversation runs in each Rex pane, when a pane's program changes and every 15 seconds.
- Finds Codex conversations from Codex's state database, with fallbacks to the command line and the tab title, so plain `codex` and `codex resume <name>` are covered.
- After the Rex server restarts, types the resume command into each pane once its shell prompt is ready, at most once per pane, within 120 seconds.
- Keeps agents recorded while the Rex server closes them as it stops.
- One folder per agent in `agents/`, each implementing the `Agent` protocol in `core/agent_protocol.lua`, so another agent can be added without touching the core. A broken agent is skipped with a warning; the others keep working.
- **Resume Agents** action for panes that weren't ready in time.
- `install.sh`: install (run again to rewrite) and `--uninstall`, with backups and a check of the result; or install by hand with `require("rex-agent-resume")`.
