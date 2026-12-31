# shellcheck shell=bash
# What init:standards and check:standards do with a unit's files and pins — see docs/distribution.md.

pins_config="$MISE_PROJECT_ROOT/.config/mise/config.toml"
pins_moved=()
pins_lock=""

# unit_fragment UNIT: print the path of a unit's mise fragment, relative to the repo.
unit_fragment() {
	# base's sorts before every other, so mise loads it first.
	[ "$1" = base ] && set -- _base
	echo ".config/mise/conf.d/$1.toml"
}

# fragment_tools FILE: print each tool a mise config lists, one per line.
# An entry is a line under [tools], or a table of its own.
fragment_tools() {
	awk '
		/^\[/ { here = $0 == "[tools]" }
		/^\[tools\./ { sub(/^\[tools\."?/, ""); sub(/"?\][^]]*$/, ""); print; next }
		here && /^["a-zA-Z0-9]/ { sub(/ *= .*/, ""); gsub(/"/, ""); print }' "$1"
}

# fragment_entry FILE TOOL: print a tool's whole entry, as the file has it.
fragment_entry() {
	awk -v tool="$2" '
		/^\[/ { here = $0 == "[tools]"; table = $0 == "[tools." tool "]" || $0 == "[tools.\"" tool "\"]" }
		/^(#|$)/ { table = 0 }
		table || here && (index($0, tool " = ") == 1 || index($0, "\"" tool "\" = ") == 1)' "$1"
}

# config_get FILE KEY: print a mise config's value, or nothing when it has none.
# mise exits alike for a key that is missing and for a failure,
# and a failure taken for a missing pin would add the pin a second time.
config_get() {
	local err status=0
	err=$(mktemp)
	mise config get --file "$1" "$2" 2>"$err" || status=$?
	if [ "$status" != 0 ] && grep -qF "Key not found" "$err"; then
		status=0
	elif [ "$status" != 0 ]; then
		echo "init:standards: cannot read $2 in $1" >&2
		cat "$err" >&2
	fi
	rm "$err"
	return "$status"
}

# tool_version FILE TOOL: print the version a mise config pins a tool at, or nothing.
tool_version() {
	local version
	version=$(config_get "$1" "tools.\"$2\".version") || return
	[ -n "$version" ] || version=$(config_get "$1" "tools.\"$2\"") || return
	printf '%s' "$version"
}

# tool_version_set FILE TOOL VERSION: move a tool a mise config pins, changing nothing else in the file.
# mise config set drops the comment above an entry that is a version alone.
tool_version_set() {
	local have moved
	have=$(tool_version "$1" "$2")
	if ! moved=$(awk -v tool="$2" -v have="\"$have\"" -v version="\"$3\"" '
		/^\[/ { here = $0 == "[tools]"; table = $0 == "[tools." tool "]" || $0 == "[tools.\"" tool "\"]" }
		!done && (table && /^version *=/ || here && (index($0, tool " = ") == 1 || index($0, "\"" tool "\" = ") == 1)) {
			at = index($0, have)
			if (at) {
				$0 = substr($0, 1, at - 1) version substr($0, at + length(have))
				done = 1
			}
		}
		{ print }
		END { exit !done }' "$1"); then
		echo "init:standards: cannot move $2 from $have to $3 in $1; edit it by hand" >&2
		return 1
	fi
	printf '%s\n' "$moved" >"$1"
}

# exact VERSION: succeed when it names one version, rather than latest or a prefix's.
exact() {
	[[ $1 =~ ^v?[0-9]+(\.[0-9]+)+$ ]]
}

# fragment_newer REPO UNIT: print each tool a repo's copy of a fragment has at a newer version than the unit's.
# Renovate moves a fragment's versions in a repo as it does config.toml's,
# so a newer one is no drift.
fragment_newer() {
	local tool have need
	while read -r tool; do
		have=$(tool_version "$1" "$tool")
		need=$(tool_version "$2" "$tool")
		if exact "$have" && ! version_at_least "$need" "$have"; then
			echo "$tool"
		fi
	done < <(fragment_tools "$2")
}

# files_copy DIRECTORY: copy a unit's files into the repo, keeping the newer versions its fragment has there.
files_copy() {
	local work fragment repo tool version
	work=$(mktemp -d)
	cp -R "$1/." "$work/"
	for fragment in "$work"/.config/mise/conf.d/*.toml; do
		repo=$MISE_PROJECT_ROOT/${fragment#"$work/"}
		[ -e "$repo" ] || continue
		while read -r tool; do
			version=$(tool_version "$repo" "$tool")
			tool_version_set "$fragment" "$tool" "$version"
		done < <(fragment_newer "$repo" "$fragment")
	done
	cp -R "$work/." "$MISE_PROJECT_ROOT/"
	rm -rf "$work"
}

# pin_entry FRAGMENT TOOL: copy a tool's entry to the repo's config when it has none,
# or raise the one it has to the fragment's version, leaving its other fields alone.
# A pin that names no exact version, such as latest or a prefix, is the repo's choice and stays.
# A tool it adds or raises joins pins_moved.
pin_entry() {
	local have need entry merged
	have=$(tool_version "$pins_config" "$2")
	need=$(tool_version "$1" "$2")
	if [ -n "$have" ]; then
		if ! exact "$have" || version_at_least "$have" "$need"; then
			return
		fi
		tool_version_set "$pins_config" "$2" "$need"
	else
		entry=$(fragment_entry "$1" "$2")
		if [[ $entry == \[* ]]; then
			printf '\n%s\n' "$entry" >>"$pins_config"
		elif grep -qxF '[tools]' "$pins_config"; then
			merged=$(ENTRY=$entry awk '{ print } $0 == "[tools]" { print ENVIRON["ENTRY"] }' "$pins_config")
			printf '%s\n' "$merged" >"$pins_config"
		else
			printf '\n[tools]\n%s\n' "$entry" >>"$pins_config"
		fi
	fi
	pins_moved+=("$2")
}

# pin_depends TOOL NEED...: add to a pin's depends each tool it lacks.
pin_depends() {
	local tool=$1 need all
	shift
	all=$(config_get "$pins_config" "tools.\"$tool\".depends")
	all=${all//[][\" $'\n']/}
	local had=$all
	for need in "$@"; do
		[[ ,$all, == *",$need,"* ]] || all+="${all:+,}$need"
	done
	[ "$all" != "$had" ] || return 0
	mise config set --file "$pins_config" "tools.\"$tool\".depends" "$all" --type list
}

# pins_release: let go of the repo's pin lock, so a unit installed from here can take it.
pins_release() {
	rmdir "$pins_lock"
	pins_lock=""
	trap - EXIT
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
