# shellcheck shell=bash
# lib/dotfiles/hostname.sh — hostname and machine-layer utilities

# get_hostname — returns the short hostname for this machine.
# On macOS, uses scutil --get LocalHostName (avoids the .local FQDN).
# On Linux, uses hostname.
get_hostname() {
	if [[ "$(uname -s)" == "Darwin" ]]; then
		scutil --get LocalHostName 2>/dev/null || hostname
	else
		hostname
	fi
}

normalize_hostname() {
	printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9-' '-' | sed 's/--*/-/g;s/^-//;s/-$//'
}

# get_machine — prints the machine layer mise selects on this machine, or nothing.
# It is the env that `mise -E <machine> bootstrap --save-env` wrote to miserc.local.toml.
get_machine() {
	local file="${XDG_CONFIG_HOME:-$HOME/.config}/mise/miserc.local.toml"
	[[ -f "$file" ]] || return 0
	mise config get --file "$file" env 2>/dev/null | tr -d '[]" '
}
