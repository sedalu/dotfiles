# Dotfiles

XDG-compliant dotfiles, deployed by mise from a checkout into `~/.config` and `$HOME`.

- **The dev clone** is `~/Projects/dotfiles`, a worktree project (`main/` plus one worktree per branch).
  All changes are made there, on a branch, and merged by pull request.
- **The system checkout** is `$DOTFILES_DIR` (`~/.local/share/dotfiles`), a plain clone of `main`.
  It only ever pulls; `~/.config/mise` links to its `global/`,
  and every other deployed file is a copy of one of its files.
  Never edit or commit there, and never edit a deployed copy under `~/.config`:
  `dotfiles:doctor` reports both as drift.

See [`docs/DESIGN.md`](../docs/DESIGN.md) for detailed system architecture and design rationale.

## Directory layout

| Directory              | Purpose                                                                                                        |
| ---------------------- | -------------------------------------------------------------------------------------------------------------- |
| `global/`              | mise's global config (`~/.config/mise` links here): tools, packages, global tasks, wrappers (`bin/`)           |
| `global/conf.d/<app>/` | One module per app: its files, and the `[dotfiles]` or `[dotfile_groups]` that deploy them, in its `mise.toml` |
| `global/libexec/`      | Executables that hooks, wrappers, and tasks call, always as `~/.config/mise/libexec/…`                         |
| `lib/`                 | The repo's own diagnostics, which `mise doctor project` runs                                                   |
| `.config/`             | Project scope: the standards' units (hk pipeline, sidecars, verbs), `hk.d/project.pkl`, `mise/` pins, tasks    |

The modules are `bat`, `bin` (`extract`, `genpass`, `path`, `port`, …), `claude` (copied into `~/.claude`),
`dlv`, `dotfiles` (the system checkout's health checks; it deploys nothing), `fnox`, `gh` (our keys only, a merge edit), `ghostty`, `git`, `glow`, `go`, `helix`, `lazygit`, `macos` (the reset catalog `~/.config/mise/libexec/macos-defaults` reads; it deploys nothing), `ssh`, `starship`, and `xdg` (`user-dirs.dirs`, and on macOS `~/Downloads` linked to iCloud Drive).
A module that deploys a whole directory is a copy group with `exclude = ["/mise*.toml"]`,
so its own declarations stay out of the target.

## Tooling: mise-first approach

When adding a new CLI tool or runtime:

1. **Prefer mise** — add it using `mise use --global <tool>`.
   Perform a fuzzy search for native support using `mise search <tool>`.
   If not found, it may be supported using the github or gitlab backends, the http backend, or a language backend.
   Prefer `github:` over `http:` — it resolves `latest` from the release list
   (`http:` cannot, so it strands the entry on a hardcoded version)
   and verifies artifact attestations and SLSA provenance.
   A tool with no files goes in `global/config.toml`'s `[tools]`, where `mise use --global` writes it;
   a tool that deploys files goes in its module, `global/conf.d/<app>/mise.toml`;
   a macOS-only tool in `global/config.macos.toml`, or its module's `mise.macos.toml`.
   Every version is `latest`.
2. **System packages** —
   shells, git, and shared libraries (`bash`, `git`, `zsh`, `openssl@4`, `pkgconf`) go in `[bootstrap.packages]`,
   unprefixed, in a base file: `global/config.toml` or the app's module.
   An unprefixed key installs through the distribution's manager on Linux and Homebrew on macOS;
   a differently named package lists its name under `names`.
   Never put a prefixed `brew:` entry in a base or Linux file:
   on Linux it would create `/home/linuxbrew` with `sudo`.
   macOS-only packages go in `global/config.macos.toml`,
   per-machine packages in `global/config.<machine>.toml`.
   mise pours Homebrew bottles itself, and the Macs have no `brew` installed:
   `/opt/homebrew` holds only what mise put there, so never install Homebrew or run `brew`.
   `mise bootstrap packages prune` removes a package whose entry is gone.
3. **GUI apps** —
   a `macos-app:` entry backed by its official cask (`cask = "<token>"`), as SetShot is:
   mise installs only the app bundle into `/Applications` and never writes to the Homebrew prefix.
   mise refuses a cask that also installs binaries, an installer package, fonts, or install scripts, and names the reason;
   only then is the app a `brew-cask:` entry, as `ghostty`, `obsidian`, and `tailscale-app` are.
   Fonts are `brew-cask:font-*` entries, linked into `~/Library/Fonts` with no hook,
   as the JetBrains Mono Nerd Font is.
   The Claude Code CLI is *not* one of these — it is a plain `[tools]` entry (`claude`) in the claude module.
4. **Mac App Store apps** —
   a `mas:<adam-id>` entry in `[bootstrap.packages]`
   (universal apps → `global/config.macos.toml`, machine-specific → `config.<machine>.toml`).
   Find the ID with `mas search <name>`,
   confirm it still resolves with `mas info <id>` — delisted IDs stay installable-looking in `mas list`
   but fail on a fresh machine —
   and record the app's name as a trailing comment, since the key itself is only digits.
   No version pins: the App Store only ever serves current.
   The `mas` CLI is `brew:mas` in `config.macos.toml`,
   so it installs in the packages step, before the `mas:` entries that need it.

If the tool supports shell completions,
give it a `postinstall` hook that calls `~/.config/mise/libexec/completions`
to generate bash and zsh completions.
The global `postuninstall` hook in `global/config.toml` removes them once the tool's last version is gone.

## Conventions

- **XDG compliance** — configs go in their proper `XDG_CONFIG_HOME` subdirectory.
  Never pollute `$HOME` with dotfiles.
- **Deployed files** — declared in mise's `[dotfile_groups]` and `[dotfiles]` tables
  (`global/config.toml`, per-machine in `config.<machine>.toml`),
  applied by the dotfiles step of `mise bootstrap`
  and checked by `dotfiles:doctor` (`mise bootstrap status --missing`).
  Copy is the default mode; an app directory is a copy group,
  and a file the app also writes is a merge edit that owns only our keys.
- **macOS defaults** — preferences go in `[bootstrap.settings.macos]`
  (`global/config.macos.toml`, per-machine in `config.<machine>.toml`),
  written by the defaults step of `mise bootstrap`.
  A key carries no comment; what it controls is a row in `docs/macos-preferences.md`.
  Keys you want kept at the macOS default (`defaults delete`)
  and the `killall_targets` restart map are in `global/conf.d/macos/reset.sh`,
  which `~/.config/mise/libexec/macos-defaults` applies from the `pre-defaults` and `post-defaults` hooks;
  settings with no `defaults` equivalent are documented in `docs/macos-manual.md`.
  mise can't express absent keys or app restarts,
  so those never go in the TOML.
  Arrays and dictionaries it can express,
  and it converts them recursively;
  binary plist blobs (the Dock's `persistent-apps`) it still cannot.
- **Login shell** — declared in `[bootstrap.user].login_shell` in `global/config.toml`
  as the bare name `zsh`, which mise resolves to Homebrew's zsh on macOS and the distribution's on Linux.
  Applied by the user step of `mise bootstrap`
  (registers it in `/etc/shells` via a one-time sudo, then `chsh`)
  and checked by `dotfiles:doctor` (`mise bootstrap status --missing`).
- **Host state** — a machine file names itself with a `pre-packages` hook running `~/.config/mise/libexec/hostname set <machine>`,
  paired with a `[doctor.checks.hostname]` entry running `hostname check <machine>`,
  and declares what mise can check but not set (FileVault) in `[bootstrap.settings.macos.expect]`.
- **Commit messages** — conventional commits: `type(scope): description`
  (e.g., `feat(mise): add ripgrep`, `fix(zsh): override HISTFILE`).
- **Shell config split** — three modules.
  `shell` deploys `~/.config/shell/`: `env.sh` holds environment variables
  (sourced by `~/.zshenv`, `~/.bash_profile`, and `~/.config/bash/env`),
  `os.sh` comes from its OS layer,
  and `interactive.sh` holds functions and interactive setup
  (sourced by `.zshrc` and `.bashrc`).
  `zsh` deploys `~/.zshenv` and `~/.config/zsh/`, the `ZDOTDIR`;
  `bash` deploys `~/.bash_profile`, `~/.bashrc`, and `~/.config/bash/env`, the `BASH_ENV`.
  Module source files carry no leading dot: `zshrc`, not `.zshrc`.
- **Performance** — expensive shell activations (fnox, fzf, starship, zoxide) are cached.
  Homebrew paths are hardcoded in `os.sh`, since no `brew` is installed to run `brew shellenv`.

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

- **`.config/hk.d/project.pkl`** — `notOurs` (the zsh module's sources, since shfmt/shellcheck can't read zsh).
- **`.typos.toml`** — the spelling allow-list.
- **`.config/mise/config.toml`** — the unit pins and the tools they pin.
- **`.config/miserc.toml`** — no unit ships one; it keeps a checkout's `global/` modules out of project discovery.

Run the pipeline through its tasks, never `hk` directly:
`lint` and `fix` take the staged set, `lint:all` and `fix:all` the whole tree,
`lint:pr` and `fix:pr` the diff against the default branch.
`check` runs every check CI runs.
Git hooks are the keys `hk install --global` writes, in the global git config `~/.config/git/config`,
which the git module declares in `[bootstrap.settings.git]` in `global/conf.d/git/mise.toml`,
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

A machine is applied by `mise bootstrap` itself.
Its tasks are global, in `global/tasks/`, each under a prefix no project uses
(see [`docs/DESIGN.md`](../docs/DESIGN.md) §9);
the repo's own tasks are in `.config/mise/tasks/`, a project scope available only inside a checkout.
Key tasks:

| Task                | Scope   | Purpose                                                                      |
| ------------------- | ------- | ---------------------------------------------------------------------------- |
| `dotfiles:update`   | global  | Update mise, the system checkout, and every tool and package, then apply     |
| `dotfiles:doctor`   | global  | Check this machine: both `status --missing` commands, `mise doctor project`  |
| `dotfiles:sync`     | global  | Settle, capture, propose, and (with `--apply`) apply; the sync agent runs it |
| `generate:tasks`    | project | Regenerate `docs/TASKS.md` from task Usage specs                             |
| `generate:hk-hooks` | project | Regenerate the git module's hk hook keys from `hk install --global`          |
| `check` / `fix`     | project | Lint or format the staged set (`:all`, `:pr` for other scopes)               |

A check `status` cannot see is a `[doctor.checks]` entry in the module it concerns,
and the probe it runs, if any, is in `global/libexec/`.

User-facing tasks carry a `#MISE description`;
a task taking arguments declares them with `#USAGE arg`/`flag` and reads them as `$usage_<name>`;
internal subtasks set `#MISE hide=true` so only top-level tasks surface in `mise tasks` and the generated reference.
`docs/TASKS.md` is the full auto-generated listing — regenerate it with `generate:tasks`, never by hand.
