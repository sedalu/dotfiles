# shellcheck shell=bash
# ~/.config/shell/os.sh on macOS, deployed from the shell module's mise.macos.toml.
# Sourced by env.sh before it builds PATH.

export HOMEBREW_PREFIX="/opt/homebrew"
export HOMEBREW_CELLAR="/opt/homebrew/Cellar"
export HOMEBREW_REPOSITORY="/opt/homebrew"
export MANPATH="/opt/homebrew/share/man${MANPATH+:$MANPATH}:"
export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"
