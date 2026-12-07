# Design

System architecture and design rationale for the dotfiles repo.

## 1. Two Checkouts

The repo is never read in place.
Two clones of it play different roles:

| Checkout        | Path                                        | Role                                                                               |
| --------------- | ------------------------------------------- | ---------------------------------------------------------------------------------- |
| System checkout | `$DOTFILES_DIR` (`~/.local/share/dotfiles`) | What this machine deploys from. A plain clone of `main`; it only pulls.            |
| Dev clone       | `~/Projects/dotfiles`                       | A worktree project (`main/` plus one worktree per branch), where changes are made. |

Changes reach `main` only by pull request,
so the forge's required `pipeline / check` gates every one of them,
Renovate's included.
`update` fast-forwards the system checkout and deploys what changed.

The system checkout reaches the machine two ways:

- **One link.** `~/.config/mise` → `$DOTFILES_DIR/global`,
  so mise's global config is the checkout's `global/` directory.
  `bootstrap` creates it, and `doctor:repo` checks it.
- **Copies.** Every other file the repo authors is copied to where its app reads it,
  by the `[dotfile_groups]` and `[dotfiles]` tables in each app's module, `global/conf.d/<app>/mise.toml` (§8).

`~/.config` is not a repository.
It holds deployed copies beside app-written state, so it needs no ignore rules,
and the checkout holds only what we author,
so its `.gitignore` names only machine-local files.

**Why this approach:**

- The checkout is a pure source: nothing an app writes lands in it,
  so it always pulls cleanly.
- Apps find real files where they expect them, and an app that saves by replacing a file cannot break a deployment.
- A live edit to a deployed copy is drift that `doctor` reports, not a silent change to the repo.
- `global/` matches no project config filename, so mise never loads the global config as project config
  and the repo's pinned pipeline tools are never shadowed (§9).

## 2. Environment Variables

### XDG Base Directories

Set unconditionally in `~/.config/shell/env.sh` — always `$HOME/.config`, etc.

| Variable           | Value                |
| ------------------ | -------------------- |
| `XDG_CONFIG_HOME`  | `$HOME/.config`      |
| `XDG_CACHE_HOME`   | `$HOME/.cache`       |
| `XDG_DATA_HOME`    | `$HOME/.local/share` |
| `XDG_STATE_HOME`   | `$HOME/.local/state` |

### DOTFILES_DIR

`~/.config/shell/env.sh` sets `DOTFILES_DIR` to the system checkout, `$XDG_DATA_HOME/dotfiles`,
for the tasks that act on the checkout itself: `bootstrap`, `update`, and `doctor:repo`.
It is the only `DOTFILES_*` variable left:
the OS and the machine are mise's layers (§4, §5), not variables.
Hooks and wrappers never use it; they name `~/.config/mise/libexec/…`, through the link.

### Reference Repos

| Variable         | Default                | Purpose                              |
| ---------------- | ---------------------- | ------------------------------------ |
| `REF_REPOS_DIR`  | `$XDG_CACHE_HOME/ref`  | Upstream checkouts for source lookup |

Set conditionally in `~/.config/shell/env.sh` with `${REF_REPOS_DIR:-…}`,
so the environment can move it.
The tree is keyed by remote as `<host>/<owner>/<repo>`,
which makes the path derivable from a clone URL rather than a name someone picked,
so two projects sharing a name cannot collide.

It lives in cache rather than data
because every checkout is re-cloneable from its own `origin`:
there is no inventory to lose,
nothing is seeded,
and repos arrive on demand through `ref:get` when a question needs them.
That also keeps hundreds of megabytes of upstream git history out of Time Machine.

## 3. Shell Load Order

The shell config is three modules.
`shell` deploys the files both shells share to `~/.config/shell/`:

- **`~/.config/shell/env.sh`** — environment variables only
  (sourced by `.zshenv`, `.bash_profile`, and `~/.config/bash/env`)
- **`~/.config/shell/os.sh`** — the OS layer's Homebrew variables, sourced by `env.sh`
- **`~/.config/shell/path.sh`** — `PATH`, sourced by `env.sh` and again after `path_helper`
- **`~/.config/shell/interactive.sh`** — functions, pager/fzf config
  (sourced by both `.zshrc` and `.bashrc`)

`zsh` deploys `~/.zshenv` and `~/.config/zsh/`;
`bash` deploys `~/.bash_profile`, `~/.bashrc`, and `~/.config/bash/env`.

### Bash Chain

```text
.bash_profile
├── source env.sh               (XDG, os.sh, PATH, BASH_ENV, SHELL_ENV)
├── source ~/.config/bash/env   (HISTFILE)
├── mkdir state/cache dirs
└── source .bashrc
    ├── [guard: exit if non-interactive]
    ├── source ~/.config/bash/env  (env.sh only if SHELL_ENV is unset)
    ├── mise activate bash
    ├── _cached_source: fnox, fzf, starship, zoxide
    ├── history, completions, options, keybindings
    └── source interactive.sh
```

### Zsh Chain

```text
.zshenv
├── source env.sh               (XDG, os.sh, PATH, BASH_ENV, SHELL_ENV)
├── export ZDOTDIR=~/.config/zsh
├── mkdir state/cache dirs
└── export HISTFILE

.zshrc  (loaded later by zsh via ZDOTDIR)
├── mise activate zsh
├── _cached_source: fnox, fzf, starship
├── history, completions, plugins
├── _cached_source: zoxide
├── options, keybindings
└── source interactive.sh
```

### Key Mechanisms

**`BASH_ENV`:** `env.sh` exports `BASH_ENV` pointing to `~/.config/bash/env`,
so every non-interactive bash started under either shell reads it.
That file sources `env.sh` only when `SHELL_ENV` is unset,
which `env.sh` exports as its last step,
so an inherited environment, and the `PATH` a mise task or activated shell set, is left as it is.

**`$ZDOTDIR/.zshenv`:** a zsh that inherits `ZDOTDIR` reads `~/.config/zsh/.zshenv` rather than `~/.zshenv`,
so the zsh module deploys the same file to both.

**`_cached_source`:** Regenerates activation scripts only when the binary is newer than the cached output.
Caches live at `$XDG_CACHE_HOME/{bash,zsh}/init/`.
Avoids subprocess overhead on every shell start.

## 4. OS-Specific Variations

| Concern              | macOS                                                           | Linux                          |
| -------------------- | --------------------------------------------------------------- | ------------------------------ |
| Homebrew prefix      | `/opt/homebrew` (Apple Silicon)                                 | `/home/linuxbrew/.linuxbrew`   |
| Hostname retrieval   | `scutil --get LocalHostName`                                    | `hostname`                     |
| Machine name setting | `scutil --set` (3 names: Computer, Local, Hostname)             | `hostnamectl set-hostname`     |
| App installation     | `macos-app:` or `brew-cask:` entries (→ `/Applications`)        | N/A                            |
| Font installation    | `brew-cask:font-*` entries (→ `~/Library/Fonts`)                | N/A                            |
| ACL handling         | Strips deny-delete ACLs before replacing dirs                   | N/A                            |
| App Store            | `"mas:<adam-id>"` entries in `[bootstrap.packages]`             | Skipped (manager unavailable)  |
| System packages      | `config.macos.toml` (auto-loaded) adds casks and App Store apps | `config.linux.toml` (none yet) |

Homebrew paths are hardcoded in `os.sh` to avoid a `brew shellenv` subprocess on every shell start.

`os.sh` is the shell module's OS layer:
`mise.macos.toml` deploys `os.macos.sh` to `~/.config/shell/os.sh`, and `mise.linux.toml` deploys `os.linux.sh`.
`env.sh` sources it, and `~/.config/shell/machine.sh` after everything else, when each is present;
no machine deploys a `machine.sh` yet.

## 5. Machine-Specific Variations

The machine layer is mise's, not the shell's.
`~/.config/mise/miserc.local.toml`, untracked, holds `env = ["<machine>"]`,
so mise loads `global/config.<machine>.toml` on top of the base and OS layers,
in every context — cron, launchd, and `env -i` included.
`auto_env = true` in `global/miserc.toml` loads the OS layer, `config.<os>.toml` (e.g. `config.macos.toml`).
The `[bootstrap.packages]`, `[dotfiles]`, and `[bootstrap.settings.macos]` tables all union across whichever files load —
the native equivalent of the old `Brewfile.${MACHINE}`, `symlinks.${MACHINE}.sh`, and `settings.${MACHINE}.sh` sidecars.

The layer is chosen once, by the `machine` task,
which sets the OS hostname and runs `mise -E <machine> bootstrap --save-env --only files`
to write `miserc.local.toml`.
Nothing derives the machine name from the hostname at runtime;
`doctor:machine` only checks that the two agree.

### Hostname Normalization

Defined in `lib/dotfiles/hostname.sh:normalize_hostname`,
which the `machine` task applies to the name it is given:

1. Lowercase
2. Non-alphanumeric characters → hyphens
3. Collapse consecutive hyphens
4. Strip leading/trailing hyphens

Example: `My-MacBook Pro (2)` → `my-macbook-pro-2`

Example: `config.caladan.toml` adds `~/Downloads` → iCloud Drive Downloads to `[dotfiles]`,
the Obsidian GUI app to `[bootstrap.packages]`,
caladan's preferences (24-hour clock, menu-bar clock options, …) to `[bootstrap.settings.macos.defaults]`,
FileVault to `[bootstrap.settings.macos.expect]`,
and its hostname, through a `pre-packages` hook that runs `~/.config/mise/libexec/hostname set caladan`
and a `[doctor.checks.hostname]` entry that runs `hostname check caladan`.

## 6. Shell-Specific Variations

### Separate Directories

| Shell | Config dir          | Cache dir               | State dir               |
| ----- | ------------------- | ----------------------- | ----------------------- |
| Bash  | `~/.config/bash/`   | `$XDG_CACHE_HOME/bash/` | `$XDG_STATE_HOME/bash/` |
| Zsh   | `~/.config/zsh/`    | `$XDG_CACHE_HOME/zsh/`  | `$XDG_STATE_HOME/zsh/`  |

### Per-Shell Directories

Created by `lib/dotfiles/dirs.sh` and verified by `doctor:dirs`:

- `$XDG_DATA_HOME/bash/completions` — bash completion scripts
- `$XDG_STATE_HOME/bash` — bash history
- `$XDG_STATE_HOME/zsh` — zsh history
- `$XDG_CACHE_HOME/zsh/init` — cached activation scripts
- `$XDG_DATA_HOME/zsh/site-functions` — zsh site functions

### Activation Caches

`_cached_source` writes per-shell extensions:
`*.bash` in `$XDG_CACHE_HOME/bash/init/`, `*.zsh` in `$XDG_CACHE_HOME/zsh/init/`.

## 7. Library-Driven Configuration

The `lib/dotfiles/` directory contains shared definitions sourced by multiple tasks.
This ensures install tasks create exactly what doctor tasks verify — same definitions, different operations.

| Library file  | Defines                                             | Used by                   |
| ------------- | --------------------------------------------------- | ------------------------- |
| `dirs.sh`     | XDG directories to create/verify                    | install:dirs, doctor:dirs |
| `hostname.sh` | `get_hostname`, `normalize_hostname`, `get_machine` | machine, doctor:machine   |

Go's environment file, formerly defined here via `go.sh` and written by `go env -w`,
is now a declarative `[dotfiles]` template (§8) —
so `go` reads it natively in every context, not just mise-activated shells.

macOS configuration is split by what mise can express:

- **Preferences** (`defaults write` values) are declared in `[bootstrap.settings.macos]`
  (`global/config.macos.toml` + per-machine `config.${MACHINE}.toml`)
  and written by the defaults step of `mise bootstrap`;
  `mise bootstrap macos defaults status --missing` verifies them.
- **Reset catalog** — keys kept at their macOS default via `defaults delete`, plus the `killall_targets` restart map —
  is `global/conf.d/macos/reset.sh`, because mise can express neither an absent key nor an app restart.
  Arrays and dictionaries are not the dividing line —
  mise has converted those recursively since 2026.9.3.
  It is synced from macos-defaults.com by `generate:macos`.
- **Manual-only settings** with no `defaults` equivalent (Tips, Mail, Spotlight categories)
  are documented in `docs/macos-manual.md`.

| Config file                     | Defines                                                 | Used by                                                   |
| ------------------------------- | ------------------------------------------------------- | --------------------------------------------------------- |
| `[bootstrap.settings.macos]`    | `defaults write` preferences (OS layer + per-machine)   | `mise bootstrap`, install:macos, doctor:macos             |
| `global/conf.d/macos/reset.sh`  | `defaults delete` reset catalog + `killall_targets` map | `~/.config/mise/libexec/macos-defaults`, generate:macos   |
| `global/libexec/macos-defaults` | `plan`, `finish`, `check`, and `list` over the catalog  | the defaults hooks, `[doctor.checks]`, tasks              |
| `[bootstrap.user].login_shell`  | Login shell (`zsh`), in the base                        | `mise bootstrap`, install:login-shell, doctor:login-shell |

`config.macos.toml` runs `macos-defaults` from two hooks around the defaults step.
`plan`, the `pre-defaults` hook, records the domains mise's `status` reports as unset or differing —
exactly the ones the step is about to write.
`finish`, the `post-defaults` hook, deletes each catalog key that is set,
adds its domain,
then restarts Dock, Finder, or SystemUIServer when a recorded domain maps to one, since launchd relaunches them,
and asks you to quit and reopen any other mapped app that is running,
since a quit app stays quit and loses its unsaved work.
`install:macos` runs the same three commands, and `doctor:macos` gates on `status --missing`,
then on `macos-defaults check`, which the `[doctor.checks.macos-reset]` entry also runs.
The catalog has no per-machine sidecar: a machine's own keys go in its `[bootstrap.settings.macos]`.
Symlinks are likewise declared in `[dotfiles]` (see §8).

The **login shell** is a separate `[bootstrap.user]` concern, declared in the base `config.toml`
as the bare name `login_shell = "zsh"`.
mise resolves it after the packages step — Homebrew's zsh on macOS, the distribution's on Linux —
then registers it in `/etc/shells` (a one-time `sudo` append) and `chsh`'s the account.
`install:login-shell` wraps `apply`; `doctor:login-shell` gates on `status --missing`.

## 8. Deployed Files

Files are declared in mise's `[dotfile_groups]` and `[dotfiles]` tables and applied by `mise dotfiles apply`.
Each app is a module, `global/conf.d/<app>/`, holding its files and, in its `mise.toml`, the entries that deploy them;
mise loads every module's `mise.toml` as part of the global config,
and its OS and machine files (`mise.macos.toml`, `mise.<machine>.toml`) with the matching layer.
Per-machine entries in `config.${MACHINE}.toml` union with the rest (see §5).
`settings.dotfiles.default_mode` is `copy`,
and `settings.dotfiles.root` is `{{ mise_config_dir }}/conf.d`,
so a group's `root` defaults to its own module,
and a relative entry `source` resolves from the declaring file's folder.
A module's copy group excludes `/mise*.toml`, so its own declarations stay out of the target.

### Declared Files

| Target                                                                                            | Method                                               |
| ------------------------------------------------------------------------------------------------- | ---------------------------------------------------- |
| `~/.config/<app>/` for `bat`, `bin`, `dlv`, `ghostty`, `git`, `glow`, `helix`, `lazygit`, `shell` | a copy group per directory                           |
| `~/.claude/`                                                                                      | the `claude` copy group                              |
| `~/.claude/settings.json`                                                                         | a merge edit in that group: only our keys            |
| `~/.config/gh/config.yml`                                                                         | a merge edit: only our keys                          |
| `~/.config/starship.toml`, `~/.config/user-dirs.dirs`, `~/.config/fnox/config.toml`               | a copy each                                          |
| `~/.bash_profile`, `~/.bashrc`, `~/.zshenv`, and the rest of the `bash` and `zsh` modules         | a copy each                                          |
| `~/.config/shell/os.sh`                                                                           | a copy from the OS layer                             |
| Legacy paths a relocated tool or shell used to write, such as `~/.lesshst`                        | `absent`                                             |
| `~/.config/git/config`                                                                            | seeded empty; our keys in `[bootstrap.settings.git]` |
| `~/.gitconfig`                                                                                    | `absent`                                             |
| `~/.ssh/config`                                                                                   | a block edit, `0600`; `~/.ssh` is `0700`             |
| `~/.config/go/env`                                                                                | a template of `conf.d/go/env.tmpl`                   |

A group copies its directory under the target and records what it deployed,
so `mise dot apply --prune` removes a file that leaves the directory,
and a file the app writes beside ours is never touched.
The fnox module's `config.toml` is a single entry because `~/.config/fnox` also holds this machine's age keys.

A file an app also writes is never tracked whole.
Its source holds only our keys, and a merge edit asserts them on every apply:
keys the app adds are not drift,
and an app that rewrites the file loses nothing of ours past the next apply.
A merge never deletes, so a key dropped from the source stays in the target until it is removed by hand.
gh's `hosts.yml` is the app's own and is not tracked at all.

`~/.config/go/env` is a template, substituting XDG paths into Go's `GOPATH`/`GOMODCACHE`/`GOCACHE` env file.

Per-machine (`config.caladan.toml`): `~/Downloads` → iCloud Drive Downloads,
a symlink to a non-repo source.

### Apply & Conflict Resolution

`.config/mise/tasks/install/dotfiles` drives the apply:

1. **Backup pre-flight, for symlinks only.** A symlink cannot replace a real file or directory,
   and plain `rm` can't remove a macOS deny-delete directory (e.g. a pristine `~/Downloads`).
   For every `symlink` entry whose target is a real path,
   the task strips any deny-delete ACL and moves it to `.bak`, preserving the user's data.
2. **Apply.** `mise dotfiles apply --yes`.
   A copy that conflicts with an unmanaged file stops the apply and is listed, rather than overwritten.

`doctor:dotfiles` gates on `mise dotfiles status --missing`,
which exits non-zero on any drift (missing, source missing, or differs).
A copy edited in place differs:
the change belongs in the dev clone, and the next `update` asks before overwriting it.

## 9. Mise Task Orchestration

All automation runs through `mise run` with tasks in `.config/mise/tasks/`.

These live in a **project-local** mise scope, not the global config dir.
Tasks under `global/tasks/` are visible from every directory on the machine,
since `global/` is mise's global config dir.
`.config/mise/tasks/` — one of mise's default file-task dirs, discovered by walking up from the cwd —
scopes the dotfiles tasks to a checkout without leaking into the global task namespace.
They read repo files from `$MISE_PROJECT_ROOT`, the checkout they run in,
so a dev clone's tasks check its own branch.
mise won't load a non-global config until it's trusted,
and nothing here configures that: `mise run` trusts its active config unconditionally at startup,
so the first task a fresh machine runs records the grant in mise's own trust store.
A `trusted_config_paths` entry would be worse than redundant —
it is checked ahead of the persisted ignore list,
so it blanket-trusts whatever later lands under the path, outranking a deliberate `mise trust --ignore`.
The `worktree:*` and `ref:*` tasks deliberately stay global under `global/tasks/` — they operate on any repo, not just this one.

The pipeline's pins never collide with the global config.
`global/` matches none of mise's project config filenames,
so from inside a checkout mise loads `global/` only as the global config,
ranked below the project's `.config/mise/config.toml`.
`doctor:pins` asserts that every pin resolves from the project config,
so a regression fails a health check instead of going unnoticed.

### Worktree Projects

The `worktree:*` tasks build and drive the sibling-checkout layout
that the standards repo's [`git.md`](https://forge.cloud.boldlygo.dev/boldlygo/standards/src/branch/main/git.md) describes: `main/` is a normal clone holding the git directory,
and each branch is a linked worktree beside it.

The layout is load-bearing. mise shares trust across a repo's worktrees —
a config inside a linked worktree inherits the trust of the equivalent path in the main checkout —
but only when the shared git directory is literally named `.git`.
A bare repository has no main checkout to inherit from,
so under the `.bare/` layout these tasks used to build,
every worktree was a fresh, untrusted config root.
`worktree:init` converts such a layout in place when run inside one.

The root of such a project is not itself a repo, so git tooling cannot open there —
which is where you land after `cd`-ing to a project.
`global/bin/lazygit` closes that gap: outside a repo it walks up to the enclosing project
and offers its worktrees, and everywhere else it hands straight off to the real binary.
`global/libexec/worktree.sh` holds the discovery both it and the `worktree:*` tasks share.

The dotfiles dev clone, `~/Projects/dotfiles`, is one of those projects.
The system checkout is not: it is a plain clone that only pulls,
and no work happens in it (§1).

### Install Dependencies

```text
install
├── dirs             (parallel)
├── mise             (parallel)
│   └── system-packages  (mise bootstrap packages install)
├── macos            (parallel, darwin only)
├── login-shell      (parallel, macOS only via config)
├── dotfiles         (parallel)
├── zsh-plugins      (parallel)
└── ssh              (depends: dotfiles)
```

### Update Dependencies

```text
update               (pulls the system checkout first: `git pull --ff-only`; applies dotfiles last, attended)
├── mise             (also runs `mise bootstrap packages install` and `upgrade`)
├── macos            (parallel, darwin only)
└── zsh-plugins      (parallel)
```

`update` runs on every machine, so it never writes to the repo.
It pulls, upgrades the workstation toolchain with `mise upgrade --global` —
which runs as if outside any project, so the project's config and lockfile are neither read nor changed —
and installs the pipeline's pins at the versions the committed lockfile records.
That install sets `MISE_IGNORED_CONFIG_PATHS` to the global config dir:
`mise install` has no scope flag,
and run from a checkout it would otherwise install the global tools too,
under the project's `lockfile = true`,
which can leave global lockfiles (`global/mise.lock`, `global/locks/`) behind.
If it bumped the pins itself,
each machine would rewrite the lockfile at a different moment with a different result,
and the machines and CI would stop agreeing on the versions the lockfile exists to fix.

Renovate is the pins' one writer (`.forgejo/renovate.json5`):
it opens a pull request per bump,
the required check runs `check`'s steps against the new tools,
and every machine's next `update` pulls the merged result.

### Doctor Dependencies

```text
doctor
├── tools
├── mise             (depends: tools; also checks `mise bootstrap packages status --missing`)
├── repo             (depends: tools)
│   └── dotfiles     (depends: repo)
├── dirs
│   ├── completions  (depends: dirs)
│   └── zsh-plugins  (depends: dirs)
├── macos            (parallel, darwin only)
├── login-shell      (parallel, macOS only via config)
├── ssh              (parallel)
├── machine          (parallel)
└── mas              (parallel, darwin only)
```

### Bootstrap

Full fresh-machine sequence (`.config/mise/tasks/bootstrap`):

1. Clone the repo to `$DOTFILES_DIR`
2. Source `env.sh` directly from the checkout
3. Link `~/.config/mise` to `$DOTFILES_DIR/global`
4. Install mise if missing, and trust the checkout's project config
5. Run `machine` (interactive hostname setup, and the machine layer)
6. Run `install`
7. Run `doctor` to verify

## 10. Linting, Formatting & Secret Scanning (hk)

[hk](https://hk.jdx.dev) drives all code quality,
through the [standards](https://forge.cloud.boldlygo.dev/boldlygo/standards)' units, taken by pin, unedited.
`.config/mise/config.toml` pins `base`, `pipeline`, `toml`, `markdown`, `yaml`, `json`, and `shell` as `packslip:` tools,
and each pin's `postinstall` writes its unit's files into the repo:
`.config/hk.pkl` and a module per file type under `.config/hk.d/`,
the tools' sidecars under `.config/`,
the verbs in `.config/mise/conf.d/_base.toml`,
and the workflows under `.forgejo/workflows/`.
The same file pins every tool the units run, with a lockfile beside it.
That is the project scope: the workstation toolchain this repo *ships* lives in `global/`
and is a different thing entirely.
`check:standards`, part of `check`, fails while a committed file differs from the unit that installed it,
so a change to one of them is made in the standards, never here.
See the standards' `setup.md` and `docs/distribution.md` for how the units are laid out and updated.

### The Repo's Own Entries

What is this repo's own goes only in the files `setup.md` reserves for it:

| File                       | Holds                                |
| -------------------------- | ------------------------------------ |
| `.config/mise/config.toml` | The unit pins and the tools they pin |
| `.config/hk.d/project.pkl` | `notOurs`                            |
| `.typos.toml`              | The spelling allow-list              |
| `.gitignore`               | The repo's own ignores               |

`notOurs` holds what another app writes, `global/conf.d/cmux/`,
and the zsh sources, which neither shfmt nor shellcheck reads.
The shell unit's steps find a script by its extension or its shebang,
so the extensionless bash sources, sourced rather than run, carry a bash shebang too;
without the executable bit, mise does not take one under a task directory for a task.
`docs/TASKS.md` and `global/conf.d/macos/reset.sh` are generated by tasks this repo owns,
so they are linted like any other file,
and each generator leaves its output passing.

### Secrets See Everything

The guards and the secret scanner deliberately skip the `exclude` list —
a leaked credential must be caught wherever it lands.
`gitleaks` runs in **`git` mode** (`gitleaks git`, reading blobs from history) rather than the builtin `dir` mode.
`gitleaks dir` walks the filesystem:
it ignores `.gitignore` and, given many path args, falls back to scanning `.`,
which would drag in whatever untracked files sit in a working tree.
`git` mode is structurally blind to gitignored/untracked/symlinked files while scanning every committed line —
and is faster (~100 ms over full history).

### shellcheck Directives at the Call Site

`shellcheckrc` carries a single setting — `external-sources=true` —
because that is the one directive shellcheck rejects inside a file (SC1144),
and it is required so `# shellcheck source=` directives resolve across files.
Everything else is a *local* directive at the point it applies, keeping each check live everywhere else:

| Finding                           | Fix                                                                                                                                                             |
| --------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| SC1090/SC1091 (sourced path)      | `# shellcheck source=SCRIPTDIR/…` (in-repo — doubles as a cross-file analysis hint) or `=/dev/null` (dynamic/external) before each `source`                     |
| SC2148 (no shebang)               | `#!/usr/bin/env bash` atop each extensionless sourced file, so hk's shell steps find it too; `# shellcheck shell=bash` atop a sourced `.sh` file that uses bash |
| SC2154 / SC2034 / SC2016 / SC2329 | targeted `# shellcheck disable=` with a documented reason                                                                                                       |

`source=` paths resolve against the *caller's* CWD (the repo root under hk),
so the robust form is the `SCRIPTDIR` token, which shellcheck expands to each script's own directory.

### Git Hooks

The global git config, `~/.config/git/config`, holds exactly the keys `hk install --global` writes, declared in the git module's `[bootstrap.settings.git]`,
for `commit-msg`, `pre-commit`, `pre-push`, and `prepare-commit-msg`,
each running `~/.local/bin/mise x hk -- hk run <event> --from-hook`,
gated on `${HK:-1}` (export `HK=0` to bypass).
No hook fires when code arrives —
on clone, checkout, merge, or rewrite —
since hk evaluates whatever `hk.pkl` the repo it fires in carries, and asks no trust first.
`pre-commit` runs guards, formatters, and linters on the staged set, with `stage = false` and `fail_on_fix = true`:
a fix lands in the working tree and *blocks* the commit rather than being staged into it,
so nothing reaches a commit that was not read and staged by hand;
`commit-msg` enforces conventional commits;
`pre-push` runs the secret scan.

Outside the hooks the pipeline is entered through the base unit's tasks, never `hk` directly:
`lint` and `fix` take the staged set,
`lint:all` and `fix:all` the whole tree,
and `lint:pr`/`fix:pr` the diff against the default branch.
`check` runs every check CI runs,
and CI runs each of its steps as a step of its own —
the same tasks, so what a check does is decided once rather than restated per caller.
