#!/usr/bin/env bash
# Give Claude Code's Bash tool the mise environment of the directory it stands in,
# as `mise activate` gives an interactive shell.
#
# The Bash tool never draws a prompt, so mise's hook never runs there:
# its PATH stays what it was when the session started,
# and a repo's tool pins, its `[env]`, and its `_.path` directories never arrive.
#
# Claude Code runs $CLAUDE_ENV_FILE as shell code before each Bash command,
# in the directory the command starts in.
# So the file holds no environment, only the line that computes one there and then:
# an environment written by the hook would follow the hook's idea of the directory,
# and Claude Code can move the shell back without telling it,
# as it does when a `cd` leaves the session's working directories.
# Each command starts from Claude Code's own environment,
# so a directory left behind leaves nothing of its own on PATH.
#
# A `cd` reaches the commands after it, not the rest of its own command line,
# since the line runs before the command does.
#
# It runs on SessionStart alone: the line follows every `cd` by itself,
# so CwdChanged has nothing to add.

# No `-e`: a hook that fails must leave the session working, with mise's environment or without it.
set -uo pipefail

[ -n "${CLAUDE_ENV_FILE:-}" ] || exit 0

# Single quotes: the line is expanded when a command runs, not now.
# shellcheck disable=SC2016
printf '%s\n' 'eval "$(mise env --shell bash 2>/dev/null)"' >"$CLAUDE_ENV_FILE"
exit 0
