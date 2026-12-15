# shellcheck shell=bash
# What every unit's init:standards task does — see docs/distribution.md.
# A unit's tools are pinned in the repo's own .config/mise/config.toml,
# so the repo owns each version, and Renovate bumps it there.
# A unit names only the lowest version its files need,
# and its task raises the repo's pin to it.
# Each edit goes through mise's own config commands,
# which keep the file's formatting and comments.

pins_config="$MISE_PROJECT_ROOT/.config/mise/config.toml"
pins_changed=0
pins_lock=""

# standards_copy UNIT: copy UNIT's files from its install directory into the repo.
# The pin's postinstall names that directory; run as a task, it is found through the pin.
# It holds the pin lock, since another task's mise lock reads every config file,
# and fails if one changes while it runs.
standards_copy() {
	pins_hold
	local unit=${MISE_TOOL_INSTALL_PATH:-$(mise where "packslip:forge.cloud.boldlygo.dev/boldlygo/standards/$1")}
	cp -R "$unit/files/." "$MISE_PROJECT_ROOT/"
}

# standards_retire PATH...: remove files, relative to the repo, that the unit no longer ships,
# since the copy adds and overwrites but never removes.
# It holds the pin lock, as the copy does.
standards_retire() {
	pins_hold
	local path
	for path in "$@"; do
		rm -f "$MISE_PROJECT_ROOT/$path"
	done
}

# pins_hold: take the repo's pin lock, once per task, and hold it until the task ends.
# mise runs the units' postinstalls side by side:
# each rewrites files under .config/ and reads and rewrites config.toml and mise.lock,
# and mise lock fails if any config file changes while it runs.
pins_hold() {
	[ -z "$pins_lock" ] || return 0
	local lock tries=0
	lock=$(git -C "$MISE_PROJECT_ROOT" rev-parse --path-format=absolute --git-path standards-pins.lock)
	until mkdir "$lock" 2>/dev/null; do
		tries=$((tries + 1))
		if [ "$tries" -ge 600 ]; then
			echo "init:standards: $lock is held; remove it if no mise install is running" >&2
			exit 1
		fi
		sleep 0.1
	done
	pins_lock=$lock
	trap 'rmdir "$pins_lock"' EXIT
}

# version_at_least HAVE NEED: succeed when HAVE is NEED or newer,
# comparing the dotted numbers part by part, a leading v aside.
version_at_least() {
	awk -v have="${1#v}" -v need="${2#v}" 'BEGIN {
		hn = split(have, h, ".")
		nn = split(need, n, ".")
		for (i = 1; i <= (hn > nn ? hn : nn); i++) {
			if (h[i] + 0 > n[i] + 0) exit 0
			if (h[i] + 0 < n[i] + 0) exit 1
		}
		exit 0
	}'
}

# pin_at_least TOOL VERSION: pin TOOL at VERSION in the repo's config
# when the repo does not pin it, or pins an older version.
# A pin with options keeps them, and only its version moves.
# A pin that names no exact version, such as latest or a prefix, is the repo's choice and stays.
pin_at_least() {
	pins_hold
	local key="tools.\"$1\"" have
	if have=$(mise config get --file "$pins_config" "$key.version" 2>/dev/null); then
		key="$key.version"
	elif ! have=$(mise config get --file "$pins_config" "$key" 2>/dev/null); then
		have=""
	fi
	if [ -n "$have" ]; then
		[[ $have =~ ^v?[0-9]+(\.[0-9]+)+$ ]] || return 0
		version_at_least "$have" "$2" && return 0
	fi
	mise config set --file "$pins_config" "$key" "$2"
	pins_changed=1
}

# pinned TOOL: succeed when the repo's config pins TOOL.
pinned() {
	pins_hold
	mise config get --file "$pins_config" "tools.\"$1\"" >/dev/null 2>&1
}

# pin_option TOOL OPTION VALUE: set one of TOOL's options in the repo's config.
pin_option() {
	pins_hold
	mise config set --file "$pins_config" "tools.\"$1\".$2" "$3"
	pins_changed=1
}

# pin_option_get TOOL OPTION: print one of TOOL's options, or nothing.
pin_option_get() {
	pins_hold
	mise config get --file "$pins_config" "tools.\"$1\".$2" 2>/dev/null || true
}

# pin_lazy TOOL [BIN]: make the repo's pin on TOOL lazy,
# so a job installs it only once a task runs it — see tooling.md.
# A tool outside mise's registry names its command, BIN, since mise knows only a registry tool's.
# Any shape of pin takes the option: a string, an inline table, or a table of its own.
# A pin with lazy already set keeps it, false included, which is the repo's choice,
# and so does one with lazy_bins.
pin_lazy() {
	pins_hold
	local tool=$1 bin=${2:-}
	pinned "$tool" || return 0
	[ -z "$(pin_option_get "$tool" lazy)" ] || return 0
	mise config set --file "$pins_config" "tools.\"$tool\".lazy" true --type bool
	if [ -n "$bin" ] && [ -z "$(pin_option_get "$tool" lazy_bins)" ]; then
		mise config set --file "$pins_config" "tools.\"$tool\".lazy_bins" "$bin" --type list
	fi
	pins_tidy "$tool"
	pins_changed=1
}

# pins_tidy TOOL: close the gap mise config set leaves before the comma
# when it adds a key to TOOL's inline table, which tombi will not format.
pins_tidy() {
	local tidied
	tidied=$(awk -v tool="$1" '
		index($0, tool " = {") == 1 || index($0, "\"" tool "\" = {") == 1 { gsub(/ ,/, ",") }
		{ print }' "$pins_config")
	printf '%s\n' "$tidied" >"$pins_config"
}

# pins_done: lock what the task changed.
# Installing is left to the next mise install,
# since this runs inside one, which a nested install would wait on.
pins_done() {
	[ "$pins_changed" = 0 ] || mise lock
}
