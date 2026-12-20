# shellcheck shell=bash
# ~/.config/shell/env.sh, deployed from the shell module.
# Shared environment variables — sourced by ~/.zshenv, ~/.bash_profile, and ~/.config/bash/env.
# Requires bash or zsh (uses [[ ]] syntax).
# Does NOT contain: HISTFILE, ZDOTDIR, interactive config, activations.

# --- XDG Base Directories ---------------

export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"

# --- XDG User Directories ---------------

if [[ -f "$XDG_CONFIG_HOME/user-dirs.dirs" ]]; then
	# shellcheck source=SCRIPTDIR/../xdg/user-dirs.dirs
	source "$XDG_CONFIG_HOME/user-dirs.dirs"
	export XDG_DESKTOP_DIR
	export XDG_DOWNLOAD_DIR
	export XDG_TEMPLATES_DIR
	export XDG_PUBLICSHARE_DIR
	export XDG_DOCUMENTS_DIR
	export XDG_MUSIC_DIR
	export XDG_PICTURES_DIR
	export XDG_VIDEOS_DIR
	export XDG_PROJECTS_DIR
fi

# --- OS layer ---------------------------
# Homebrew's prefix, where mise pours bottles, written out: there is no `brew` to run `brew shellenv`.
# Deployed from the shell module's mise.macos.toml or mise.linux.toml.

if [[ -f "$XDG_CONFIG_HOME/shell/os.sh" ]]; then
	# shellcheck source=SCRIPTDIR/os.macos.sh
	source "$XDG_CONFIG_HOME/shell/os.sh"
fi

# --- PATH -------------------------------
# Factored into path.sh so login shells can re-apply it after path_helper (see path.sh header).

# shellcheck source=SCRIPTDIR/path.sh
source "$XDG_CONFIG_HOME/shell/path.sh"

# Non-interactive bash reads its environment through BASH_ENV.
export BASH_ENV="$XDG_CONFIG_HOME/bash/env"

# --- Dotfiles ---------------------------

# The checkout this machine deploys from; ~/.config holds copies of its files.
export DOTFILES_DIR="$XDG_DATA_HOME/dotfiles"

# --- Reference repos --------------------

# Upstream checkouts cloned on demand for source browsing,
# keyed by remote as <host>/<owner>/<repo>.
# Cache, not data:
# every checkout is re-cloneable from its own origin,
# so nothing here is worth backing up.
export REF_REPOS_DIR="${REF_REPOS_DIR:-$XDG_CACHE_HOME/ref}"

# --- Editor -----------------------------

export EDITOR="$XDG_DATA_HOME/mise/shims/hx"
export VISUAL="$EDITOR"

# --- Less -------------------------------

export LESS='-R --quit-if-one-screen --no-init --ignore-case --LONG-PROMPT --RAW-CONTROL-CHARS'
export LESSHISTFILE="$XDG_STATE_HOME/less_history"

# --- Tools ------------------------------

# Cargo
export CARGO_HOME="$XDG_DATA_HOME/cargo"

# Rustup — toolchain store; mise's rust installs are symlinks to cargo/bin
# (rustup proxies), so they resolve toolchains here at runtime.
export RUSTUP_HOME="$XDG_DATA_HOME/rustup"

# Go — GOPATH, GOMODCACHE, and GOCACHE live in the env file at $GOENV,
# rendered from the go module's env.tmpl by mise [dotfiles] (see global/conf.d/go/mise.toml).
# GOENV must be set here so Go finds that file before reading it.
export GOENV="$XDG_CONFIG_HOME/go/env"

# Bun
export BUN_INSTALL="$XDG_DATA_HOME/bun"

# Docker — the config dir is machine state
# (current context, context metadata, mise-symlinked cli-plugins),
# not portable config, so it lives in state.
export DOCKER_CONFIG="$XDG_STATE_HOME/docker"

# npm — no native XDG support.
# Cache is regenerable;
# userconfig (.npmrc) is real config but npm writes auth tokens there,
# so it's deny-by-default in .gitignore.
export NPM_CONFIG_CACHE="$XDG_CACHE_HOME/npm"
export NPM_CONFIG_USERCONFIG="$XDG_CONFIG_HOME/npm/npmrc"
# Packages from the homelab OpenArtifact's npm proxy, which keeps a copy of each,
# for npm and for the aube that installs mise's npm: tools;
# off the home network it is reached over the tailnet.
export NPM_CONFIG_REGISTRY="https://artifacts.cloud.boldlygo.dev/repos/npmjs/"
# Silence npm's update-notifier banner.
# mise installs npm tools with its embedded aube,
# so npm's self-update nag is pure noise.
export NO_UPDATE_NOTIFIER=1

# Vim — relocate viminfo to state (helix is $EDITOR; no vimrc in use).
export VIMINIT="set viminfofile=$XDG_STATE_HOME/vim/viminfo"

# --- Machine layer ----------------------
# Deployed from a module's mise.<machine>.toml when that machine needs one.

if [[ -f "$XDG_CONFIG_HOME/shell/machine.sh" ]]; then
	# shellcheck source=/dev/null  # no machine declares one yet
	source "$XDG_CONFIG_HOME/shell/machine.sh"
fi

# --- Loaded -----------------------------
# Set last, so it marks a complete environment:
# ~/.config/bash/env leaves an inherited one as it is.
export SHELL_ENV="$XDG_CONFIG_HOME/shell/env.sh"
