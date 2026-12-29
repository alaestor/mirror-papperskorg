# Reference Nix snippets showing how `context-guard.py` was integrated across
# the dotfiles flake (not evaluated directly; kept for archival reference).
#
# Architecture:
#   1. Shared packaging and Codex managed hook config in `flake.lib.agents`
#      (modules/mechanisms/libagents/libagents.nix)
#   2. System-level `/etc/codex/config.toml` installation on both the host and
#      the agent microVM guest (hosts/apc/system.nix)
#   3. Claude Code Home Manager hooks, statusLine, and `guard` wrapper selector
#      (modules/features/slop/claude-code.nix)
#   4. Codex Home Manager default-disabled `hooks.state` and per-session `guard`
#      selector override (modules/features/slop/codex.nix)

# ---------------------------------------------------------------------------
# 1. Shared library (modules/mechanisms/libagents/libagents.nix)
# ---------------------------------------------------------------------------
# contextGuard =
#   pkgs:
#   pkgs.writers.writePython3Bin "agent-context-guard" {
#     flakeIgnore = [ "E501" ];
#   } (self.data.read "agents/context-guard.py");
#
# # Keys identify only the guard handlers in `/etc/codex/config.toml` so
# # per-session `-c hooks.state={...}` overrides leave unrelated hooks alone.
# codexGuardHookKeys = map (event: "/etc/codex/config.toml:${event}:0:0") [
#   "post_tool_use"
#   "stop"
#   "session_start"
#   "pre_compact"
# ];
#
# codexHookConfig =
#   pkgs:
#   let
#     guard = "${lib.getExe (contextGuard pkgs)} codex";
#     event = name: ''
#       [[hooks.${name}]]
#       matcher = ""
#       [[hooks.${name}.hooks]]
#       type = "command"
#       command = "${guard}"
#     '';
#   in
#   pkgs.writeText "codex-managed-hooks.toml" ''
#     ${event "PostToolUse"}
#     ${event "Stop"}
#     ${event "SessionStart"}
#     ${event "PreCompact"}
#     [[hooks.UserPromptSubmit]]
#     matcher = ""
#     [[hooks.UserPromptSubmit.hooks]]
#     type = "command"
#     command = "${lib.getExe (codexDirectiveHook pkgs)}"
#     additionalContextLimit = 200000
#   '';

# ---------------------------------------------------------------------------
# 2. Host + agent-vm wiring (hosts/apc/system.nix)
# ---------------------------------------------------------------------------
# # Managed hooks under `/etc/codex/config.toml` run without an interactive
# # `/hooks` trust prompt (a Nix-managed user config is read-only).
# environment.etc."codex/config.toml".source = agents.codexHookConfig pkgs;
# agent-vm.guestEtc."codex/config.toml" = agents.codexHookConfig pkgs;

# ---------------------------------------------------------------------------
# 3. Claude Code Home Manager integration (modules/features/slop/claude-code.nix)
# ---------------------------------------------------------------------------
# guardCommand = [
#   {
#     type = "command";
#     command = "${lib.getExe (agents.contextGuard pkgs)} claude";
#   }
# ];
#
# # Wrapper selector (`cc` / `cc-native`):
# #   case arm:   guard) context_guard=1 ;;
# #   default:    context_guard=0
# #   launch:
# #     if (( context_guard )); then
# #       claude_args+=( --autocompact 1M )
# #     fi
# #     export AGENT_CONTEXT_GUARD="$context_guard"
# #     export CC_CONTEXT_LIMIT="$context_limit"
#
# programs.claude-code.settings = {
#   statusLine = {
#     type = "command";
#     command = "${lib.getExe (agents.contextGuard pkgs)} statusline";
#   };
#   hooks = {
#     PostToolUse = [ { hooks = guardCommand; } ];
#     Stop = [ { hooks = guardCommand; } ];
#     SessionStart = [ { hooks = guardCommand; } ];
#     PreCompact = [
#       {
#         matcher = "auto";
#         hooks = guardCommand;
#       }
#     ];
#   };
# };

# ---------------------------------------------------------------------------
# 4. Codex Home Manager integration (modules/features/slop/codex.nix)
# ---------------------------------------------------------------------------
# # Default-disabled in user config.toml:
# programs.codex.settings.hooks.state = builtins.listToAttrs (
#   map (key: {
#     name = key;
#     value.enabled = false;
#   }) agents.codexGuardHookKeys
# );
#
# # Wrapper selector (`cx` / `cx-native`):
# #   case arm:   guard) context_guard=true ;;
# #   default:    context_guard=false
# #   launch:
# #     guard_state=${
# #       lib.escapeShellArg (
# #         "hooks.state={"
# #         + lib.concatMapStringsSep ", " (
# #           key: "${builtins.toJSON key}={enabled=GUARD_ENABLED}"
# #         ) agents.codexGuardHookKeys
# #         + "}"
# #       )
# #     }
# #     codex_args+=( -c "''${guard_state//GUARD_ENABLED/$context_guard}" )
