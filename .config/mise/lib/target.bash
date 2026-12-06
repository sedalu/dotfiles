# shellcheck shell=bash
# A target names one artifact, and never a path:
# every entry under dist/ for it starts <target>_, the fields after it separated by _.
# Every task that turns a target into a path checks it here first,
# since a dependency can receive the target before the verb that named it runs.

# is_target NAME: succeed when NAME cannot reach outside dist/,
# cannot run into the fields after it, and cannot be read as a kind's extension.
is_target() {
	case "$1" in
	"" | -* | */* | *.* | *_*) return 1 ;;
	esac
}

# require_target TASK NAME: exit naming TASK unless NAME is a target.
require_target() {
	is_target "$2" || {
		echo "$1: '$2' is not a target name: one artifact name, with no '/', '.', or '_'" >&2
		exit 1
	}
}

# host_platform: print the <os>_<arch> this host builds for, in Go's names,
# such as linux_amd64 or darwin_arm64.
host_platform() {
	local os arch
	case "$(uname -s)" in
	Linux) os=linux ;;
	Darwin) os=darwin ;;
	*)
		echo "no platform name for the OS $(uname -s)" >&2
		return 1
		;;
	esac
	case "$(uname -m)" in
	x86_64 | amd64) arch=amd64 ;;
	aarch64 | arm64) arch=arm64 ;;
	*)
		echo "no platform name for the architecture $(uname -m)" >&2
		return 1
		;;
	esac
	echo "${os}_$arch"
}
