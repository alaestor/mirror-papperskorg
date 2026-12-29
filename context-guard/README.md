# context-guard

Archived from the NixOS dotfiles flake (`data/agents/context-guard.py`).

An opt-in, harness-neutral hook script (`cc guard` / `cx guard`) that watched Claude Code and Codex transcripts and nudged the agent to write a `.agents/session/<timestamp>-<topic>.md` handoff past 83% of the context window, then halted the turn once the handoff existed and blocked automatic compaction (`PreCompact`). It also doubled as Claude Code's `statusLine` command so the countdown indicator shared `THRESHOLD_FRACTION` with the guard.

Retired in favor of normal vendor compaction (with Claude Code's standalone status line extracted separately).

## Files

- `context-guard.py` — the Python hook / status-line script.
- `integration.nix` — reference Nix snippets showing how it was packaged in `flake.lib.agents`, installed as managed `/etc/codex/config.toml` hooks (host + microVM guest), and wired into the Claude Code and Codex Home Manager modules and wrapper selectors.
- `agent-context-guard.nix` — the Nix check Derivation testing Claude/Codex transcript accounting, handoff detection, halting, and status-line math.
