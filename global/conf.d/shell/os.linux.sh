# shellcheck shell=bash
# ~/.config/shell/os.sh on Linux, deployed from the shell module's mise.linux.toml.
# Sourced by env.sh before it builds PATH.

# Homebrew is optional on Linux, where the distribution's manager installs packages.
if [[ -d /home/linuxbrew/.linuxbrew ]]; then
	export HOMEBREW_PREFIX="/home/linuxbrew/.linuxbrew"
	export HOMEBREW_CELLAR="/home/linuxbrew/.linuxbrew/Cellar"
	export HOMEBREW_REPOSITORY="/home/linuxbrew/.linuxbrew/Homebrew"
	export MANPATH="/home/linuxbrew/.linuxbrew/share/man${MANPATH+:$MANPATH}:"
	export INFOPATH="/home/linuxbrew/.linuxbrew/share/info:${INFOPATH:-}"
fi
