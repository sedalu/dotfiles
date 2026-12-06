# dotfiles

XDG-based dotfiles, deployed by mise from a checkout at `$DOTFILES_DIR`
(`~/.local/share/dotfiles`) into `~/.config` and `$HOME`.

## Structure

| Directory       | Purpose                                                                   |
| --------------- | ------------------------------------------------------------------------- |
| `shell/`        | Bash and Zsh config (env, interactive, completions)                       |
| `global/`       | mise's global config, linked from `~/.config/mise`                        |
| `git/`          | Git config and ignore                                                     |
| `ghostty/`      | Ghostty terminal config                                                   |
| `helix/`        | Helix editor config                                                       |
| `gh/`           | Our keys of the GitHub CLI config                                         |
| `bat/`          | Bat syntax highlighting config                                            |
| `lazygit/`      | Lazygit TUI config                                                        |
| `claude/`       | Claude Code config: settings, hooks, statusline                           |
| `lib/`          | Shell helper libraries + the macOS reset-catalog                          |
| `fnox/`         | Secret management config (macOS Keychain)                                 |
| `ssh/`          | SSH config (copied to `~/.ssh/config`)                                    |
| `bin/`          | Custom scripts (`extract`, `genpass`, `path`, `port`)                     |
| `.config/`      | hk pipeline + linter sidecars (shellcheck, rumdl, …)                      |
| `starship.toml` | Starship prompt config                                                    |
| `docs/`         | [Design rationale](docs/DESIGN.md), dev standards, and the task reference |

## Setup

On a fresh machine, bootstrap everything with a single command:

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/<user>/dotfiles/main/.config/mise/tasks/bootstrap) \
    https://github.com/<user>/dotfiles.git
```

Or clone manually first, then run the bootstrap script (it skips the clone step if the repo already exists):

```sh
git clone https://github.com/<user>/dotfiles.git ~/.local/share/dotfiles
~/.local/share/dotfiles/.config/mise/tasks/bootstrap https://github.com/<user>/dotfiles.git
```

The bootstrap script clones the system checkout, links `~/.config/mise` to its `global/`,
installs mise, names the machine, deploys every file, installs tools and packages, and runs `doctor`.
Naming the machine selects its mise layer, `global/config.<machine>.toml`,
by writing `env = ["<machine>"]` to the untracked `~/.config/mise/miserc.local.toml`.
Open a new shell afterwards to pick up the environment.

### Making changes

The system checkout only pulls.
Work happens in a separate worktree project, and reaches `main` by pull request:

```sh
cd ~/Projects
mise run worktree:init ssh://git@forge.cloud.boldlygo.dev/seth/dotfiles.git
cd dotfiles/main && mise run worktree:branch <branch>
```

Once a pull request merges, `mise run update` pulls the system checkout and deploys the change.
A file edited in place under `~/.config` is drift: `doctor` reports it,
and `update` asks before overwriting it.

### Day-to-day

On an already-configured machine, use mise tasks:

```sh
mise run install      # install mise, system packages, deployed files, zsh plugins
mise run update       # pull, then update mise, system packages, zsh plugins, and deploy
mise run doctor       # run health checks
```

## Mise Tasks

| Task      | Description                                                                           |
| --------- | ------------------------------------------------------------------------------------- |
| `install` | Install dotfiles (system packages, deployed files, plugins)                           |
| `update`  | Update dotfiles (pull the system checkout, mise, system packages, zsh-plugins, apply) |
| `doctor`  | Run all dotfiles health checks                                                        |

See [`docs/TASKS.md`](docs/TASKS.md) for the complete, auto-generated reference of every task
(including the `worktree:` namespace);
regenerate it with `mise run generate:tasks`.

## Adding Packages

For CLI tools and runtimes, prefer `global/config.toml`:

```sh
mise use --global <tool>
```

For shared system libraries and build dependencies (e.g. `openssl@4`, `pkgconf`),
use `[bootstrap.packages]` in `global/config.toml` — mise pours Homebrew bottles directly.
macOS-only packages (including the `mas` CLI) go in `global/config.macos.toml`;
per-machine packages in `global/config.<machine>.toml` (both auto-loaded — see `global/miserc.toml`):

```sh
mise bootstrap packages install
```

GUI apps that ship a notarized `.app` in a DMG (e.g. Obsidian, Steam) install via mise —
a `github:`/`http:` tool in `global/config.<machine>.toml` with the `install-app` hook
(mounts the DMG, copies the `.app` to `~/Applications`).
Homebrew casks install as `brew-cask:` entries in `[bootstrap.packages]`
(macOS-only → `global/config.macos.toml`), poured by mise without the `brew` CLI:
mise copies `.app` bundles with `ditto`
and installs `pkg` casks via `sudo installer`.

Mac App Store apps are `mas:<adam-id>` entries in `[bootstrap.packages]`
(universal → `global/config.macos.toml`, machine-specific → `config.<machine>.toml`),
each carrying the app's name as a trailing comment since the key is only digits.
Find an id with `mas search <name>` and confirm it still resolves with `mas info <id>`.

## macOS Settings

Scalar `defaults write` preferences live in `[bootstrap.macos.defaults]`
(`global/config.toml`, per-machine in `global/config.<machine>.toml`); apply and verify with mise:

```sh
mise run install:macos   # apply preferences + reset-catalog
mise run doctor:macos    # check for drift
```

Keys kept at their macOS default (`defaults delete`) and the app-restart map stay in `lib/dotfiles/macos-settings.sh`;
settings with no `defaults` equivalent are documented in [`docs/macos-manual.md`](docs/macos-manual.md).

## Linting & Git Hooks

[hk](https://hk.jdx.dev) orchestrates formatting, linting, and secret scanning.
The pipeline comes from the [standards](https://forge.cloud.boldlygo.dev/boldlygo/standards)' units,
pinned in `.config/mise/config.toml` and written into `.config/` by `mise install`;
the repo's own steps and exclusions are in `.config/hk.d/project.pkl`.

```sh
mise run lint       # lint the staged set, non-destructive
mise run fix        # fix the staged set
mise run lint:all   # lint the whole tree
mise run check      # every check CI runs, drift from the standards included
```

Git hooks delegate to hk via `git/config`:
`pre-commit` formats and lints staged files, and `pre-push` runs the secret scan.
No hook fires on clone, checkout, merge, or rewrite.
Export `HK=0` to bypass a hook.

Formatters and linters only touch files we own (app-managed and generated files are excluded),
but secret scanning (`gitleaks`, in `git` mode) covers every committed line.
See [`docs/DESIGN.md`](docs/DESIGN.md#10-linting-formatting--secret-scanning-hk) for the full design.

## Login Shell

The login shell is declared in `[bootstrap.user].login_shell`
(`global/config.macos.toml` — Homebrew zsh, `/opt/homebrew/bin/zsh`), applied and verified with mise:

```sh
mise run install:login-shell   # register in /etc/shells (sudo) + chsh
mise run doctor:login-shell    # check for drift
```

The first apply prompts once for `sudo` to add the shell to `/etc/shells`; afterwards it converges to a no-op.
Open a new login shell for the change to take effect.
