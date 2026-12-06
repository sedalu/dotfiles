# Dotfiles

XDG-compliant dotfiles, deployed by mise from a checkout into `~/.config` and `$HOME`.

- **The dev clone** is `~/Projects/dotfiles`, a worktree project (`main/` plus one worktree per branch).
  All changes are made there, on a branch, and merged by pull request.
- **The system checkout** is `$DOTFILES_DIR` (`~/.local/share/dotfiles`), a plain clone of `main`.
  It only ever pulls; `~/.config/mise` links to its `global/`,
  and every other deployed file is a copy of one of its files.
  Never edit or commit there, and never edit a deployed copy under `~/.config`:
  `doctor` reports both as drift.

See [`docs/DESIGN.md`](../docs/DESIGN.md) for detailed system architecture and design rationale.

## Directory layout

| Directory       | Purpose                                                                                                                     |
| --------------- | --------------------------------------------------------------------------------------------------------------------------- |
| `shell/`        | Shared env (`env.sh`, `interactive.sh`) + bash/zsh dirs                                                                     |
| `global/`       | mise's global config (`~/.config/mise` links here): tools, packages, deployed files, global tasks, hooks, wrappers (`bin/`) |
| `git/`          | User-level git config and ignore                                                                                            |
| `ghostty/`      | Ghostty terminal config                                                                                                     |
| `helix/`        | Helix editor config and language servers                                                                                    |
| `gh/`           | Our keys of the GitHub CLI config (a merge edit)                                                                            |
| `bat/`          | Bat syntax highlighting config and themes                                                                                   |
| `claude/`       | Claude Code config: settings keys, hooks, statusline (copied into `~/.claude`)                                              |
| `fnox/`         | fnox secret management config (macOS Keychain)                                                                              |
| `lazygit/`      | Lazygit TUI config and Catppuccin theme                                                                                     |
| `lib/`          | Shell helper libraries + the macOS reset-catalog (`dotfiles/macos-settings.sh`)                                             |
| `ssh/`          | SSH config (copied to `~/.ssh/config`)                                                                                      |
| `bin/`          | Custom scripts (`extract`, `genpass`, `path`, `port`)                                                                       |
| `.config/`      | Project scope: the standards' units (hk pipeline, sidecars, verbs), `hk.d/project.pkl`, `mise/` pins, tasks                 |
| `starship.toml` | Starship prompt config                                                                                                      |

## Tooling: mise-first approach

When adding a new CLI tool or runtime:

1. **Prefer mise** — add it using `mise use --global <tool>`.
   Perform a fuzzy search for native support using `mise search <tool>`.
   If not found, it may be supported using the github or gitlab backends, the http backend, or a language backend.
   This includes many GUI apps and fonts.
2. **System libraries / build deps** —
   shared libraries and bootstrap tools (`openssl@4`, `pkgconf`, `bash`, `git`, `zsh`) go in `[bootstrap.packages]`.
   Machine-global packages live in `global/config.toml`;
   macOS-only packages in `global/config.macos.toml`;
   per-machine packages in `global/config.<machine>.toml`
   (loaded by `auto_env` and by the machine layer in the untracked `miserc.local.toml` — see `global/miserc.toml`).
   mise pours Homebrew bottles directly (no `brew` needed);
   install with `mise bootstrap packages install` (wired into `install:mise:system-packages`).
3. **GUI casks** —
   a Homebrew cask installs as a `brew-cask:` entry in `[bootstrap.packages]`
   (macOS-only → `global/config.macos.toml`), poured by mise without the `brew` CLI:
   mise copies `.app` bundles with `ditto` (preserving the code-signature seal),
   installs `pkg` casks via `sudo installer -pkg`,
   and links font casks straight into `~/Library/Fonts`.
   `ghostty`, `tailscale-app`, and `font-jetbrains-mono-nerd-font` install this way
   (the font route was broken in mise 2026.7.0 — `invalid font target '/$HOME/Library/Fonts/…'` —
   fixed in 2026.7.1).
   The Claude Code CLI is *not* one of these — it is a plain `[tools]` entry (`claude`),
   unrelated to the retired Claude desktop cask.
   A GUI app that ships a notarized `.app` in a DMG does *not* need a cask —
   install it as a `github:` tool with the `install-app` hook (see below),
   as cmux does in `config.macos.toml`.
   Prefer `github:` over `http:` — it resolves `latest` from the release list
   (`http:` cannot, so it strands the entry on a hardcoded version)
   and verifies artifact attestations and SLSA provenance.
4. **Mac App Store apps** —
   a `mas:<adam-id>` entry in `[bootstrap.packages]`
   (universal apps → `global/config.macos.toml`, machine-specific → `config.<machine>.toml`).
   Find the ID with `mas search <name>`,
   confirm it still resolves with `mas info <id>` — delisted IDs stay installable-looking in `mas list`
   but fail on a fresh machine —
   and record the app's name as a trailing comment, since the key itself is only digits.
   No version pins: the App Store only ever serves current.
   The `mas` CLI backing these entries is a `[tools]` entry in `config.macos.toml`;
   mise resolves it through the toolset rather than `PATH` (2026.7.16),
   and `task.run_auto_install` installs it before `install:mise:system-packages` runs.
   A bare `mise bootstrap` applies `[bootstrap.packages]` long before `[tools]`,
   so always drive package installs through the task, not that command.

Most tools live in `global/config.toml`.

If the tool supports shell completions,
add a `postinstall` hook in `global/config.toml` that calls `global/hooks/completions`
to generate bash and zsh completions.

If installing a macOS GUI app,
add a `postinstall` hook in `global/config.toml` that calls `global/hooks/install-app`
to move the .app to `~/Applications`.

If installing a font available as a Homebrew cask,
declare it as a `brew-cask:font-*` entry in `[bootstrap.packages]`
(macOS-only → `global/config.macos.toml`) — mise links it into `~/Library/Fonts` itself, no hook needed.
This is how the JetBrains Mono Nerd Font installs.
For a font with no Homebrew cask,
fall back to a `github:`/`http:` tool with a `postinstall` hook in `global/config.toml`
that calls `global/hooks/install-fonts` to move the font files to the user's font store.

## Conventions

- **XDG compliance** — configs go in their proper `XDG_CONFIG_HOME` subdirectory.
  Never pollute `$HOME` with dotfiles.
- **Deployed files** — declared in mise's `[dotfile_groups]` and `[dotfiles]` tables
  (`global/config.toml`, per-machine in `config.<machine>.toml`),
  applied by `install:dotfiles` (`mise dotfiles apply`)
  and checked by `doctor:dotfiles` (`mise dotfiles status --missing`).
  Copy is the default mode; an app directory is a copy group,
  and a file the app also writes is a merge edit that owns only our keys.
- **macOS defaults** — scalar `defaults write` preferences go in `[bootstrap.macos.defaults]`
  (`global/config.toml`, per-machine in `config.<machine>.toml`).
  Keys you want kept at the macOS default (`defaults delete`)
  and the `killall_targets` restart map stay in `lib/dotfiles/macos-settings.sh`;
  settings with no `defaults` equivalent are documented in `docs/macos-manual.md`.
  mise can't express absent keys or app restarts,
  so those never go in the TOML.
  Arrays and dictionaries it can express,
  and it converts them recursively;
  binary plist blobs (the Dock's `persistent-apps`) it still cannot.
- **Login shell** — declared in `[bootstrap.user].login_shell`
  (`global/config.macos.toml`; Homebrew zsh, macOS-only since the path is arch-specific).
  Applied by `install:login-shell`
  (`mise bootstrap user apply`: registers it in `/etc/shells` via a one-time sudo, then `chsh`)
  and checked by `doctor:login-shell` (`status --missing`).
  Both skip when no `[bootstrap.user]` entry loads.
- **Commit messages** — conventional commits: `type(scope): description`
  (e.g., `feat(mise): add ripgrep`, `fix(zsh): override HISTFILE`).
- **Shell config split** — `shell/env.sh` holds environment variables
  (sourced by both `.zshenv` and `bash_env`).
  `shell/interactive.sh` holds aliases, functions, and interactive setup
  (sourced by `.zshrc` and `.bashrc`).
  Bash- and zsh-specific files live under `shell/bash/` and `shell/zsh/`.
- **Performance** — expensive shell activations (direnv, fzf, starship, zoxide) are cached.
  Homebrew paths are hardcoded in `env.sh` to avoid `brew shellenv` overhead.

## Code quality (hk)

[hk](https://hk.jdx.dev) runs the formatters, linters, and secret scanning.
The pipeline is the standards' units, taken by pin and never edited here:
`.config/mise/config.toml` pins each unit as a `packslip:` tool,
and `mise install` writes its files —
`.config/hk.pkl`, `.config/hk.d/<type>.pkl`, the sidecars under `.config/`,
the verbs in `.config/mise/conf.d/_base.toml`, and `.forgejo/workflows/`.
`check:standards` fails while a committed copy differs from its unit,
so a change to a unit's file is made in the standards repo.
Run `mise lock && mise install` after moving a pin, and commit what it wrote.

The repo's own entries go only where the standards' `setup.md` reserves:

- **`.config/hk.d/project.pkl`** — `notOurs` (`cmux/`, `obsidian/`, and `shell/zsh/`, since shfmt/shellcheck can't read zsh).
- **`.typos.toml`** — the spelling allow-list.
- **`.config/mise/config.toml`** — the unit pins and the tools they pin.
- **`.config/miserc.toml`** — no unit ships one; it keeps a checkout's `global/` modules out of project discovery.

Run the pipeline through its tasks, never `hk` directly:
`lint` and `fix` take the staged set, `lint:all` and `fix:all` the whole tree,
`lint:pr` and `fix:pr` the diff against the default branch.
`check` runs every check CI runs.
Git hooks are the keys `hk install --global` writes, declared in `git/config`,
for `commit-msg`, `pre-commit`, `pre-push`, and `prepare-commit-msg` only:
never add one that fires on clone, checkout, merge, or rewrite,
since hk runs whatever `hk.pkl` the repo carries, unasked.
Export `HK=0` to bypass.

- **Secret scanning scans everything.**
  `gitleaks` runs in `git` mode (reads committed blobs),
  so it covers every committed line.
- **shellcheck overrides go at the call site, not the rcfile.**
  `# shellcheck source=SCRIPTDIR/…` (or `=/dev/null`) before each `source`,
  a `#!/usr/bin/env bash` shebang atop each extensionless sourced file
  (hk picks files up by extension or shebang, so it is how the shell steps find them),
  `# shellcheck shell=bash` atop sourced `.sh` files that use bash,
  and targeted `# shellcheck disable=` with a reason.

See [`docs/DESIGN.md`](../docs/DESIGN.md) §10 for the full rationale.

## Sensitive files

Never commit secrets.
Use `.gitignore` to exclude them.

Secrets are managed at runtime through `fnox` (macOS Keychain),
and `gitleaks` (via hk) blocks committed/pushed secrets — see [Code quality (hk)](#code-quality-hk).

## Mise tasks

Automation uses `mise run` with tasks defined in `.config/mise/tasks/` —
a project-local mise scope, available inside a checkout but not globally
(see [`docs/DESIGN.md`](../docs/DESIGN.md) §9).
The global `worktree:*` and `ref:*` tasks stay in `global/tasks/`.
Key tasks:

| Task             | Purpose                                                                               |
| ---------------- | ------------------------------------------------------------------------------------- |
| `install`        | Install dotfiles (system packages, deployed files, plugins)                           |
| `update`         | Update dotfiles (pull the system checkout, mise, system packages, zsh-plugins, apply) |
| `doctor`         | Run all dotfiles health checks                                                        |
| `generate:tasks` | Regenerate `docs/TASKS.md` from task Usage specs                                      |
| `check` / `fix`  | Lint or format the staged set (`:all`, `:pr` for other scopes)                        |

User-facing tasks carry a `#MISE description`;
a task taking arguments declares them with `#USAGE arg`/`flag` and reads them as `$usage_<name>`;
internal subtasks set `#MISE hide=true` so only top-level tasks surface in `mise tasks` and the generated reference.
`docs/TASKS.md` is the full auto-generated listing — regenerate it with `generate:tasks`, never by hand.
