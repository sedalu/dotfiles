# dotfiles

XDG-based dotfiles, deployed by mise from a checkout at `$DOTFILES_DIR`
(`~/.local/share/dotfiles`) into `~/.config` and `$HOME`.

## Structure

| Directory              | Purpose                                                                   |
| ---------------------- | ------------------------------------------------------------------------- |
| `global/`              | mise's global config, linked from `~/.config/mise`                        |
| `global/conf.d/<app>/` | One module per app: its files and the declarations that deploy them       |
| `global/libexec/`      | Executables that hooks, wrappers, and tasks call                          |
| `lib/`                 | The repo's own diagnostics, which `mise doctor project` runs              |
| `.config/`             | hk pipeline + linter sidecars (shellcheck, rumdl, …)                      |
| `docs/`                | [Design rationale](docs/DESIGN.md), dev standards, and the task reference |

## Setup

On a fresh machine, install mise and let it bootstrap everything:

```sh
curl -fsSL https://mise.run | sh
MISE_IGNORED_CONFIG_PATHS="$HOME/.local/share/dotfiles/.config" \
  ~/.local/bin/mise -E <machine> bootstrap \
  --from https://forge.cloud.boldlygo.dev/seth/dotfiles.git \
  --from-dir ~/.local/share/dotfiles \
  --config-dir global \
  --save-env --upgrade --yes
```

- `curl -fsSL https://mise.run | sh` installs mise to `~/.local/bin/mise`,
  which is not on `PATH` until the next login, hence the full path after it.
- `MISE_IGNORED_CONFIG_PATHS` keeps the checkout's own `.config/` out of the run.
  mise applies from inside the checkout, which it trusts,
  so it would otherwise load `.config/mise/config.toml`:
  the repo's tooling (the hk pipeline, its linters, the test VM),
  which belongs in the dev clone and CI, never on a machine.
  Later runs start from `$HOME`, so only this one needs it.
- `-E <machine>` names the machine's layer, `global/config.<machine>.toml`.
  Leave it out on a machine that has none.
- `--from` is the repository to clone.
  The first clone comes from the forge over HTTPS,
  since a fresh machine has no SSH key yet;
  the repository is private, so git asks for your forge username and password.
  If the forge is down, clone the public GitHub mirror instead:
  `--from https://github.com/sedalu/dotfiles.git`.
- `--from-dir` is where the clone goes: the system checkout, `$DOTFILES_DIR`.
- `--config-dir global` links `~/.config/mise` to the checkout's `global/`,
  so the checkout's `global/` is mise's global config from then on.
- `--save-env` writes the `-E` environment to `~/.config/mise/miserc.local.toml`,
  so every later run applies the same layer without it.
  It needs `-E`; leave both out together.
- `--upgrade` upgrades packages the machine already has, as well as installing missing ones.
  A fresh machine has none, but a used one may hold an old Homebrew git, which hk's hooks outgrow.
- `--yes` applies without asking for each part.

If `~/.config/mise` already holds a config, mise refuses to link over it:
move it aside first, with `mv ~/.config/mise ~/.config/mise.bak`.

mise then applies every part in its own order:
packages, deployed files, preferences, the login shell, and tools.

Then, by hand:

1. Register `~/.ssh/id_ed25519.pub` with the forge and with GitHub.
2. After cloning from the GitHub mirror, point `origin` at the forge:
   `git -C ~/.local/share/dotfiles remote set-url origin git@forge.cloud.boldlygo.dev:seth/dotfiles.git`.
   A clone from the forge needs no change:
   the git config mise has just written sends its HTTPS address over SSH.
   The first `ssh` to the forge asks you to trust its host key;
   compare its fingerprint with one from a machine that already trusts it
   (`ssh-keygen -lF forge.cloud.boldlygo.dev`).
3. Store the forge token with `fnox set --profile forge FORGEJO_TOKEN`,
   and add `secrets` to the `env` in `~/.config/mise/miserc.local.toml`, which turns the sync agent on.
   On macOS, give `~/.local/bin/mise` Full Disk Access
   (System Settings > Privacy & Security > Full Disk Access, **+**, then ⌘⇧G):
   the agent's apply writes preferences inside sandboxed apps' containers,
   which a launchd agent cannot otherwise read or write.
4. Run `mise run dotfiles:doctor`, which fails until every step above is done.

Open a new shell afterwards to pick up the environment.

### Making changes

The system checkout only pulls.
Work happens in a separate worktree project, and reaches `main` by pull request:

```sh
cd ~/Projects
mise run worktree:init ssh://git@forge.cloud.boldlygo.dev/seth/dotfiles.git
cd dotfiles/main && mise run worktree:branch <branch>
```

Once a pull request merges, `mise run dotfiles:update` pulls the system checkout and applies the change.
A file edited in place under `~/.config` is drift: `dotfiles:doctor` reports it,
and `dotfiles:update` asks before overwriting it.
On a machine with the sync agent, `dotfiles:sync` proposes such an edit instead:
it opens a pull request from `sync/<machine>`, and once that closes, merged or not, the machine follows `main`.

### Day-to-day

Both tasks are global, so they run from any directory:

```sh
mise run dotfiles:update   # update mise, pull the system checkout, upgrade every tool and package, and apply
mise run dotfiles:doctor   # check this machine against its declarations
mise bootstrap             # apply what is declared, without updating anything
```

`dotfiles:doctor` runs `mise bootstrap status --missing`, `mise bootstrap settings status --missing`,
and `mise doctor project`, which runs every `[doctor.checks]` entry the global config declares.

## Mise Tasks

| Task              | Description                                                                      |
| ----------------- | -------------------------------------------------------------------------------- |
| `dotfiles:update` | Update mise, the system checkout, and every tool and package, then apply         |
| `dotfiles:doctor` | Check this machine against its declarations                                      |
| `dotfiles:sync`   | Settle, capture, and propose this machine's changes; apply `main` with `--apply` |

See [`docs/TASKS.md`](docs/TASKS.md) for the complete, auto-generated reference of every task
(including the `worktree:` and `ref:` namespaces);
regenerate it with `mise run generate:tasks`.

## Adding Packages

For CLI tools and runtimes, prefer `global/config.toml`,
the file `mise use --global` writes to:

```sh
mise use --global <tool>
```

A tool that deploys files goes in its module, `global/conf.d/<app>/mise.toml`,
and a macOS-only tool in `global/config.macos.toml`.
Every version is `latest`.

Shells, git, and shared libraries such as `openssl@4` and `pkgconf` are `[bootstrap.packages]` entries.
A key with no manager prefix installs through the distribution's manager on Linux and Homebrew on macOS,
so it goes in a base file:
`global/config.toml`, or the app's module.
macOS-only packages, including `brew:mas`, go in `global/config.macos.toml`,
and per-machine packages in `global/config.<machine>.toml`:

```sh
mise bootstrap packages apply
```

A GUI app is a `macos-app:` entry backed by its official cask, as SetShot is,
so mise installs only the app bundle into `/Applications` and never writes to the Homebrew prefix.
mise refuses a cask that also installs binaries, an installer package, fonts, or install scripts, and names the reason;
only then is the app a `brew-cask:` entry, as Ghostty, Obsidian, and Tailscale are.

Mac App Store apps are `mas:<adam-id>` entries in `[bootstrap.packages]`
(universal → `global/config.macos.toml`, machine-specific → `config.<machine>.toml`),
each carrying the app's name as a trailing comment since the key is only digits.
Find an id with `mas search <name>` and confirm it still resolves with `mas info <id>`.

## macOS Settings

Preferences live in `[bootstrap.settings.macos]`
(`global/config.macos.toml`, per-machine in `global/config.<machine>.toml`),
and `mise bootstrap` writes them in its defaults step:

```sh
mise bootstrap --only macos-defaults   # apply preferences + reset catalog
mise run dotfiles:doctor               # check for drift
```

Keys kept at their macOS default (`defaults delete`) and the map from domain to app are in `global/conf.d/macos/reset.sh`,
which the `pre-defaults` and `post-defaults` hooks apply through `~/.config/mise/libexec/macos-defaults`;
settings with no `defaults` equivalent are documented in [`docs/macos-manual.md`](docs/macos-manual.md).
A machine file also declares what mise can check but not set, such as FileVault, in `[bootstrap.settings.macos.expect]`,
and names itself with a `pre-packages` hook that runs `~/.config/mise/libexec/hostname`.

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

Git hooks delegate to hk through the global git config, `~/.config/git/config`, whose keys the git module declares in `[bootstrap.settings.git]`:
`pre-commit` formats and lints staged files, and `pre-push` runs the secret scan.
No hook fires on clone, checkout, merge, or rewrite.
Export `HK=0` to bypass a hook.

Formatters and linters only touch files we own (app-managed and generated files are excluded),
but secret scanning (`gitleaks`, in `git` mode) covers every committed line.
See [`docs/DESIGN.md`](docs/DESIGN.md#10-linting-formatting--secret-scanning-hk) for the full design.

## Login Shell

The login shell is declared in `[bootstrap.user].login_shell` in `global/config.toml`.
It is the bare name `zsh`, which mise resolves to Homebrew's zsh on macOS and the distribution's on Linux.
It is applied and verified with mise:

```sh
mise bootstrap user apply   # register in /etc/shells (sudo) + chsh
mise bootstrap user status  # check for drift
```

The first apply prompts once for `sudo` to add the shell to `/etc/shells`; afterwards it converges to a no-op.
Open a new login shell for the change to take effect.
