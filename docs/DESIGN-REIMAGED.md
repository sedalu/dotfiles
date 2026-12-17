# Design, reimagined

A greenfield design for this dotfiles repo,
built on what mise does natively as of 2026.12.4
and on the boldlygo standards as of their `base-v0.3.0` unit.
It describes the target system, not a path to it from the current repo;
[`MIGRATION.md`](MIGRATION.md) is that path.

The repo has two subjects,
and §4–§12 each cover one of them:

|                 | The deployed configuration                           | The repo's own tooling                                   |
| --------------- | ---------------------------------------------------- | -------------------------------------------------------- |
| What it is      | `global/`: what every machine runs                   | Everything else: what lints, checks, and builds the repo |
| Where it runs   | On each machine, through `~/.config/mise`            | In the dev clone and in CI                               |
| Tool versions   | `latest`, with no lockfile                           | Exact pins, locked                                       |
| What moves them | Each machine, on every sync (§9)                     | Renovate pull requests                                   |
| The standards   | Ships the machine setup they ask for (hk, fnox, git) | Takes their units by pin, unedited                       |
| Sections        | §4–§11                                               | §12                                                      |

Neither subject reaches into the other.
Renovate finds nothing to move under `global/`,
and nothing a machine does when it upgrades writes to the repo.

## 1. Goals

1. **One command provisions a machine.**
   A clean machine becomes fully configured from a single command,
   and a health check proves it.
2. **Declare once, converge, detect drift.**
   Applying is idempotent,
   and the health check reads the same declarations the apply wrote from.
3. **Machines keep themselves current, and report back.**
   Each machine applies new commits on `main` on its own when it is safe to,
   and turns what changed on the machine into a pull request,
   so the repo and every machine converge without anyone remembering to.
4. **mise is the control plane.**
   Tools, packages, apps, files, preferences, the git and SSH config, services, the login shell, and tasks are mise declarations.
   Custom code exists only for a gap mise cannot express, and §13 names every one.
5. **XDG-clean `$HOME`.**
   Nothing lives in `$HOME` that a tool can be told to put elsewhere,
   and each relocated path is classified by its data: config, data, state, or cache.
6. **Layered variation: base → OS → machine.**
   Targets are Apple Silicon macOS and Linux desktops.
   A shared machine, such as the family Mac mini, is configured through its admin account alone (§6).
   The Linux distribution is not yet chosen.
7. **zsh is the interactive shell; bash runs scripts.**
   Both get the environment and the tools,
   interactive or not.
8. **No secret is ever committed.**
   fnox holds secrets, and gitleaks scans every committed line.
9. **App-owned files are never fought.**
   The repo holds only what we author,
   including just our keys of a file an app also writes.
10. **The repo meets the boldlygo standards.**
    Its own tooling takes the standards' units by pin and passes `check:standards` (§12).
    The configuration it deploys sets each machine up as the standards ask —
    `hk install --global`'s hooks, fnox for secrets, the git defaults —
    and otherwise answers to the machine that uses it.
    Its versions track `latest` (goal 11),
    as `tooling.md`'s one exception has a personal global config do.
11. **Machines run the latest; the repo's tooling is pinned.**
    Every tool and package a machine installs is declared at `latest`,
    and each machine upgrades itself on every sync (§9).
    Machines may briefly differ in what they run, and nothing records it,
    because nothing is built from a workstation.
    The repo's own tooling is the opposite:
    exact pins in a lockfile, moved only by Renovate pull requests.
12. **Cross-project tooling ships here.**
    Global `worktree:*` and `ref:*` tasks, and the Claude Code configuration.
13. **Fewer symlinks.**
    A direction, not a rule:
    a link is used where it is the right tool, and nowhere by default.

Servers, VMs, and containers are out of scope.
The homelab org manages those with the same mise vocabulary,
as `boldlygo/images` already does for container images,
and is where mise's pull mode and `bootstrap remote` belong (§9).

## 2. Principles

- **The checkout is the source; the machine is the output.**
  Deployed files are copies, so nothing on the machine depends on the checkout's working tree
  except mise's own config directory.
- **Layers are files, not conditionals.**
  Which files load decides what applies to a machine.
  An entry for one OS goes in that OS's file,
  not behind an `os` filter in a shared one.
- **An app's declarations live beside its files.**
  One folder per app holds its tools, packages, deployed files, hooks, and health checks.
- **Apply and check share one declaration.**
  `mise bootstrap` applies,
  and `mise bootstrap status --missing` checks the same tables,
  with `mise bootstrap settings status --missing` for the settings it does not yet cover.
  A step mise cannot check is paired with a `[doctor.checks]` entry that can.
- **Hooks are idempotent and cheap.**
  mise runs every hook on every bootstrap,
  so each one tests before it changes anything.
- **Automation never overwrites what a person changed, until a review decides it.**
  An unattended run captures a change made on the machine and proposes it before it applies anything,
  and stops rather than overwrite it.
  Once the proposal closes, merged or not, `main` wins on that machine.
- **mise 2026.12.4 is the floor.**
  `min_version` in the base config enforces it.

## 3. Layout

```text
~/.local/share/dotfiles/           the checkout
│
│  The deployed configuration (§4–§11)
├── global/                        ← ~/.config/mise links here
│   ├── miserc.toml                auto_env
│   ├── config.toml                settings, and tools that deploy no files
│   ├── config.macos.toml          macOS-wide packages, preferences, login items
│   ├── config.linux.toml          Linux-wide packages
│   ├── config.caladan.toml        one file per machine
│   ├── config.tauceti.toml        the family Mac mini
│   ├── conf.d/
│   │   ├── dotfiles/              the sync agent and its health checks
│   │   ├── zsh/                   one folder per app
│   │   │   ├── mise.toml
│   │   │   ├── zshenv
│   │   │   ├── zprofile
│   │   │   └── zshrc
│   │   ├── git/
│   │   ├── ssh/
│   │   ├── helix/
│   │   ├── claude/
│   │   └── …
│   ├── libexec/                   executables that hooks, checks, and tasks call
│   └── tasks/                     global tasks
│
│  The repo's own tooling (§12)
├── .config/                       mise, hk, and linter configs, from the standards' units,
│                                  and miserc.toml, which hides global/ from project discovery
├── .claude/                       CLAUDE.md for working in this repo
├── .forgejo/                      the units' workflows and the Renovate config
├── .typos.toml                    the repo's spelling allow-lists
├── docs/
└── README.md
```

### The checkout

The checkout lives at `$XDG_DATA_HOME/dotfiles`.
It is a plain clone with `.git` inside it,
which `mise bootstrap --from` and `--update` require.

It only pulls.
Changes are made in the dev clone, `~/Projects/dotfiles`, a worktree project like any other,
and reach `main` by pull request.
mise writes its global config into the checkout whenever `mise use -g` or `mise settings set` runs,
so those leave it dirty;
the sync agent turns that into a pull request (§9),
and the checkout stays dirty only until `main` carries the change.

`~/.config` is not a repository.
It is a plain directory of deployed files and app-written state,
so it needs no ignore rules.

### Why `global/`

The directory holding mise's global config must not be named `mise/`, `.mise/`, or `.config/mise/`.
mise searches for those names as *project* config from any directory at or below the checkout root,
and a project config found there outranks the repo's own pinned tools.
`global/` matches no project pattern,
so the global config and the repo's pipeline never see each other.
The two subjects meet only in the checkout:
the repo's tooling lints `global/` as its source,
and never installs or runs it.

## 4. How mise loads it

### The one link

```text
~/.config/mise → ~/.local/share/dotfiles/global
```

`mise bootstrap --config-dir global` creates this link on the first run,
and `mise bootstrap --update` fast-forwards the checkout behind it.
It is the only link into the checkout.

Do not relocate mise with `MISE_CONFIG_DIR` or `MISE_GLOBAL_CONFIG_FILE`.
Both exist only in the environment,
so cron, launchd, and `env -i` silently fall back to the default path.
`MISE_GLOBAL_CONFIG_FILE` also drops `conf.d/` and every environment file.
Keep mise's data, state, and cache directories at their defaults for the same reason.

### Layers

| Layer   | Selected by                                | Files                                                                         |
| ------- | ------------------------------------------ | ----------------------------------------------------------------------------- |
| Base    | always                                     | `config.toml`, `conf.d/*.toml`, `conf.d/<app>/mise.toml`                      |
| OS      | `auto_env = true` in `miserc.toml`         | `config.{unix,macos,linux}.toml`, `conf.d/<app>/mise.{unix,macos,linux}.toml` |
| Machine | `env` in the untracked `miserc.local.toml` | `config.<machine>.toml`, `conf.d/<app>/mise.<machine>.toml`                   |

`auto_env` also matches `macos-arm64`, `linux-x64`, and `linux-arm64`,
for the rare entry that depends on architecture.
Set it explicitly:
mise has warned about the implicit value since 2026.12.0, and turns it on by default in 2027.6.0.

The machine layer is chosen once, at bootstrap,
by `mise -E <machine> bootstrap … --save-env`,
which writes `env = ["<machine>"]` to `~/.config/mise/miserc.local.toml`.
It names the machine it sits on,
so the base unit's `.config/.gitignore` and the repo's own `*.local.*` keep it out.
mise reads it in every context,
so the machine layer holds under cron, launchd, and `env -i` alike —
which an exported variable cannot promise,
and which the sync agent (§9) depends on.

mise derives no machine name from the hostname,
and nothing in this design derives one either.
The machine file states its own name wherever a hook or check needs it.

### Modules

Each app is a `conf.d` folder.
mise reads `mise.toml`, `mise.<env>.toml`, and their `.local` variants from it,
and resolves relative `source` paths inside it,
so an app's files and its declarations move together:

```toml
# global/conf.d/zsh/mise.toml
[bootstrap.packages]
zsh = "latest"

[dotfiles]
"~/.zshenv" = "zshenv"
"~/.config/zsh/.zprofile" = "zprofile"
"~/.config/zsh/.zshrc" = "zshrc"

[bootstrap.repos."{{ xdg_data_home }}/zsh/plugins/fzf-tab"]
url = "https://github.com/Aloxaf/fzf-tab.git"
optional = true
```

The unprefixed `zsh` key installs through Homebrew on macOS and the distribution's manager on Linux (§6),
so the module needs no OS file.
A folder's OS and machine files load with the matching layer,
so an app that differs on caladan carries `mise.caladan.toml` in its own folder.
Machine-wide declarations that belong to no app go in `config.<machine>.toml`.

Source files carry no leading dot — `zshrc`, not `.zshrc` —
so the module reads plainly and no file is hidden from a listing.

Tools that deploy no files go in `config.toml`'s `[tools]`,
the file `mise use -g` writes to,
so a tool added on a machine lands where it would have been declared.
A tool gains a folder when it gains a file.

### Module files are not project configs

A module's `mise.toml` also matches mise's project config pattern.
From a directory inside `global/`, mise would load it a second time, as project config.
The repo's tracked `.config/miserc.toml` keeps the whole tree out of project discovery:

```toml
# .config/miserc.toml
ignored_config_paths = ["../global/**"]
```

mise reads a project's `.config/miserc.toml` from any directory inside its checkout,
and that is the only place a module can be found as project config,
so the one file covers every checkout: the system checkout, the dev clone's worktrees, any other clone.
A project's list adds to the global one,
and resolves relative paths from the file's own directory, hence the `../`.
The trailing `/**` matters: a glob, unlike a plain path, matches only what it names.
mise matches global config by the path it found it at, `~/.config/mise`, not by the link's target,
so the entry hides only the project copies.

### Merging

- Tables merge by key; a `[tools]` entry is replaced whole by a more local one.
- `[dotfiles]` entries merge by target.
  A more local entry replaces the whole entry,
  and `enabled = false` drops an inherited one.
- `[bootstrap.ssh.config]` entries merge by Host pattern, the most local whole.
- Hooks from every loaded file run, global config first.
- `[bootstrap] dotfile_groups` stays unset, so every declared group applies.
  Setting it in any layer would replace the list from every other layer.

Do not use `include`.
It cannot carry `[dotfiles]`, `[tasks]`, or `[settings]`,
which are most of what a module declares.
Do not use `[bootstrap].config_roots` either:
it is deprecated, removed in 2027.3.3, and `conf.d` folders are its replacement.

## 5. Deploying files

`copy` is the default mode:

```toml
# global/config.toml
[settings.dotfiles]
default_mode = "copy"
root = "{{ mise_config_dir }}/conf.d"
```

With that default, an entry for a file we author is one line:
`"~/.config/helix/config.toml" = "config.toml"`.
Every other method is chosen deliberately, by what the target is:

| Method                     | Use it for                                                         | Example                              |
| -------------------------- | ------------------------------------------------------------------ | ------------------------------------ |
| `copy`                     | A file we author whole                                             | `~/.config/helix/config.toml`        |
| copy group                 | A tree we author whole, pruned when a file leaves it               | `~/.claude/`                         |
| `template`                 | Content that varies by OS or machine, or embeds a resolved path    | `~/.config/go/env`                   |
| merge edit                 | Our keys inside a JSON, TOML, YAML, or INI file an app also writes | `~/.claude/settings.json`            |
| `merge = "missing"`        | A default the app may change afterward                             | first-run preferences                |
| block or line edit         | Our lines inside a text file something else owns                   | —                                    |
| `create_if_missing`        | A file seeded once, then owned by the machine                      | `~/.config/git/config`, seeded empty |
| `[bootstrap.settings.git]` | Our keys in the global git config                                  | `init.defaultBranch`                 |
| `[bootstrap.ssh.config]`   | Our `Host` entries in `~/.ssh/config`                              | the forge                            |
| `fnox`                     | A file that carries a secret                                       | a registry token file                |
| `symlink`                  | A target that must point outside the checkout                      | `~/Downloads` → iCloud Drive         |
| `absent`                   | A file a tool drops in `$HOME` despite its XDG redirect            | `~/.lesshst`, `~/.viminfo`           |
| `[bootstrap.directories]`  | A directory's existence and mode                                   | `~/.ssh` at `0700`                   |
| `[bootstrap.files]`        | A path outside `$HOME`, or one that needs an owner                 | —                                    |

### Why copy

- Every target is a real file, as its app expects.
  An app that saves by writing a temporary file and renaming it cannot break a deployment.
- The checkout is a pure source.
  Nothing points into it but mise's config link,
  so its working tree can be mid-edit without the machine noticing.
- A live edit is drift.
  `mise dot status` reports it,
  the health check fails on it,
  and the sync agent captures it (§9).

### The edit loop

- **Change a file:** edit its source in the dev clone, and merge it;
  every machine applies it on its next sync.
  To try it first, edit the deployed copy and let the sync agent capture it.
- **Keep a change made in place:** nothing to do;
  the sync agent copies it back with `mise dot add --changed` and opens a pull request.
  It refuses templates, which the agent reports instead; edit a template's source.
- **Discard a change made in place:** close its sync pull request,
  and the next run puts `main`'s version back;
  or `mise dot apply` overwrites it at once, attended.

mise guards a copy edited in place as it guards a template.
An attended apply warns before overwriting one,
and marks it in the confirmation list, which defaults to No.
An apply without a terminal refuses to overwrite one unless it is given `--yes`,
and with `--yes` it overwrites without asking.
So the sync agent passes `--yes` only after it has found no live edit (§9).

### Trees

A tree we author whole is a copy group,
because a directory `copy` entry adds files and never removes them,
while a group records what it deployed and prunes a file that leaves the tree.

A module whose files all deploy under one directory is one group,
named after its folder:

```toml
# global/conf.d/claude/mise.toml
[dotfile_groups.claude]
target = "~/.claude"
mode = "copy"
exclude = ["/mise*.toml"]
```

A group's `root` defaults to its name,
and a relative `root` resolves against `dotfiles.root`, not the declaring folder.
The base config sets `dotfiles.root` to `{{ mise_config_dir }}/conf.d`,
which renders to the config link's own path, `~/.config/mise/conf.d`,
so the `claude` group walks `conf.d/claude` through the link.
The anchored `exclude` keeps the module's own declarations out of the target.

A copy keeps its source's mode, so a script committed executable deploys executable,
and no group declares `permissions`.
mise compares content alone, though:
a change to a file's mode with no change to its content does not reach a machine
until the content changes too, or `mise dot apply --force` rewrites it.

### Templates

Templates are Tera v2.
Use one only where content must vary,
and keep it small:
Tera reads `{{`, `{%`, and `{#` anywhere in the file,
and `{#` occurs in ordinary bash as `${#var}`.

Templates never call `exec()`.
`status` and `diff` render templates,
so a command in a template runs on every health check,
and a config that calls `exec()` leaves `mise bootstrap status --last-applied` without counts.

### App-owned files

An app's own file never enters the repo whole.
The source holds only our keys,
and a merge edit asserts them on every apply:

```toml
# global/conf.d/claude/mise.toml
[dotfile_groups.claude.entries."~/.claude/settings.json/ours"]
merge = true
```

Inside a group, a merge edit with no `source` reads the file at the same path in the group's root,
and the group's walk does not also deploy that file.
Outside a group, a `[dotfiles]` merge edit names its `source`.

Keys the app adds are never drift,
and an app that rewrites the file loses nothing of ours past the next apply.
A merge never deletes:
dropping a key from the source leaves it in the target until it is removed by hand.

A file that holds credentials the app manages, such as `gh`'s `hosts.yml`, is never merged.

### Enforcing XDG

Each tool relocated by an environment variable gets an `absent` entry for its legacy path.
Apply removes a stray file,
and status reports one that reappears,
so a tool that stops honoring its variable fails the health check rather than quietly writing to `$HOME`.

## 6. System state

### Tools and packages

- **`[tools]` first.**
  Every CLI tool and runtime a mise backend supplies is a tool,
  which is cross-platform by construction.
- **Everything is `latest`.**
  `ripgrep = "latest"`, and the same for every package.
  The global config has no lockfile,
  and each machine's sync runs `mise bootstrap --upgrade`,
  which moves every tool and package to its newest release (§9).
  `mise use -g ripgrep` writes `"latest"` too, as long as the `pin` setting stays off.
  Renovate has no part in this:
  a version under `global/` is never a pin for it to move (§12).
- **A hold is the exception.**
  A tool whose newest release breaks something is held at the last line that works,
  with a comment naming the breakage,
  and goes back to `latest` once it is fixed.
- **`[bootstrap.packages]` for the rest:**
  shells, git, shared libraries, GUI apps, fonts, and App Store apps.
  Homebrew and the App Store serve only their current release anyway,
  so a pin there would name nothing a machine could install.
- **Shared packages are unprefixed.**
  A package both systems need, such as `zsh`, `bash`, or `git`, is a key with no manager prefix,
  in a base file.
  It installs through exactly one manager:
  the distribution's own on Linux, tried before Homebrew,
  and Homebrew on macOS.
  A package named differently by another manager lists that name under `names`.
- **macOS:** a GUI app is a `macos-app:` entry backed by its official cask,
  or a `brew-cask:` entry when mise refuses that cask (below);
  a command-line formula is a `brew:` entry.
  They go in `config.macos.toml` or a module's `mise.macos.toml`.
- **Linux:** the distribution's manager (`apt:`, `dnf:`, …),
  in `config.linux.toml` or a module's `mise.linux.toml`,
  chosen when the distribution is.
  A manager that is not present skips itself,
  so entries for a second distribution are harmless.
- **No prefixed `brew:` entry in a base or Linux file.**
  mise treats Homebrew as present on Linux,
  and such an entry would create `/home/linuxbrew` with `sudo`.
  An unprefixed key is safe there,
  since Linux tries its own manager first.
- **Fonts:** `brew-cask:font-*` casks, on both systems —
  font-only casks install into `$XDG_DATA_HOME/fonts` on Linux.
  `config.linux.toml` runs `fc-cache` from a `post-packages` hook.
- **App Store apps:** `mas:<id>` entries, each with the app's name as a trailing comment.
  `mas` itself is `brew:mas` in `config.macos.toml`,
  so it installs in the packages step, before the `mas:` entries that need it.

Removing an entry never uninstalls anything:
`mise bootstrap packages prune` removes undeclared formulae and casks,
and `--zap` also removes a cask's support files.
`macos-app` has no prune,
so an app whose entry is removed is deleted by hand.

### macOS apps

A GUI app prefers `macos-app:`, backed by its official cask:

```toml
# global/config.macos.toml
[bootstrap.packages."macos-app:setshot"]
cask = "setshot"
```

mise reads the version, download, and checksum from Homebrew's cask index,
installs only the app bundle into `/Applications`,
and never writes to the Homebrew prefix.
It refuses a cask that also installs binaries, an installer package, fonts, shell completions, or install scripts,
and names the reason.
Only then is the app a `brew-cask:` entry,
as Ghostty, Obsidian, and Tailscale are.
No app needs an install hook.

### Command Line Tools

```toml
# global/config.macos.toml
[bootstrap.macos]
command_line_tools = true
```

mise installs the Xcode Command Line Tools headlessly, before any package,
so a fresh Mac needs no dialog and a formula without a bottle can build.

### macOS preferences

`config.macos.toml` declares preferences natively, under `[bootstrap.settings.macos]`:
`[bootstrap.settings.macos.defaults]`,
the named `dock`, `finder`, `keyboard`, and `trackpad` tables,
`[bootstrap.settings.macos.dock] apps` for the Dock's contents,
`[bootstrap.settings.macos.login_items]`,
and `[[bootstrap.settings.macos.defaults_entries]]` for `-currentHost` and nested keys,
and, with `scope = "system"`, for a machine-wide preference in `/Library/Preferences`.
A machine's own preferences go in its machine file.

Two needs remain outside mise:
keys kept at their macOS default, which only `defaults delete` expresses,
and restarting only the apps whose preferences changed.
`libexec/macos-defaults` covers both, from a pair of hooks:

```toml
# global/config.macos.toml
[bootstrap.hooks]
pre-defaults = "~/.config/mise/libexec/macos-defaults plan"
post-defaults = "~/.config/mise/libexec/macos-defaults finish"
```

`plan` records the domains `mise bootstrap macos defaults status --json` reports as differing —
exactly the domains the apply is about to write.
`finish` deletes each key on the reset list,
adds the domain of any key it deleted,
then restarts Dock, Finder, or SystemUIServer when a recorded domain maps to one,
and asks you to quit and reopen any other mapped app that is running.
The reset list and the app map are a data file in `conf.d/macos/`,
and a `[doctor.checks]` entry asserts every listed key is absent.

Settings with no `defaults` equivalent are documented in `docs/macos-manual.md`.

### Host state

`[bootstrap.settings.macos.power]` sets `pmset` values,
and `[bootstrap.settings.macos.expect]` declares state mise can read but not set —
FileVault, automatic login, the screen lock —
which `mise bootstrap` fails on, with how to fix it by hand,
after it has applied everything else.
Each machine file declares what that machine expects:
caladan expects FileVault on;
tauceti, the Mac mini, expects FileVault on, no automatic login, and power settings that keep it reachable.

### Login shell

```toml
# global/config.toml
[bootstrap.user]
login_shell = "zsh"
```

A bare name resolves after packages install —
Homebrew's zsh on macOS, the distribution's on Linux —
so one declaration serves both systems.
mise registers it in `/etc/shells` and runs `chsh`.

### Git configuration

The global git config is declared, not deployed:

```toml
# global/conf.d/git/mise.toml
[dotfiles."~/.config/git/config"]
content = ""
create_if_missing = true

[dotfiles."~/.gitconfig"]
mode = "absent"

[bootstrap.settings.git]
init.defaultBranch = "main"
pull.rebase = true
```

`[bootstrap.settings.git]` sets each of our keys with `git config --global`
and leaves every other key alone,
so `gh auth setup-git` and git itself write to the same file without causing drift.
The table merges key by key,
so a machine's own keys, such as its signing key, go in its machine file.
`mise bootstrap settings status --missing` fails when a declared key differs;
`mise bootstrap status` does not check settings yet,
so the health check runs both (§9).
An array owns every value of a multi-valued key, such as a hook's `event`;
a scalar key dropped from the table stays in the file, as with a merge edit.

Git picks the file, not mise.
With neither `~/.gitconfig` nor `~/.config/git/config` present, it writes `~/.gitconfig`.
So the module seeds the XDG file empty —
dotfiles apply before the settings step —
and keeps `~/.gitconfig` absent.

### The hk hooks

`git.md` in the standards has every machine run `hk install --global` once.
This repo declares exactly the keys that command writes instead,
in the git module's `[bootstrap.settings.git]`,
so the health check sees them and no key is unowned.
With `HK_MISE = "1"`, as `git.md` asks, and mise at `~/.local/bin/mise`,
hk 2.15 writes these for each event — `commit-msg`, `pre-commit`, `pre-push`, `prepare-commit-msg`:

```toml
[bootstrap.settings.git]
hook.hk-pre-commit.event = ["pre-commit"]
hook.hk-pre-commit.command = 'test "${HK:-1}" = "0" || PATH="$PATH":~/.local/bin ~/.local/bin/mise x hk -- hk run pre-commit --from-hook --staged'
```

The other events have the same shape, without `--staged`.
hk writes a path under `$HOME` with `~/`, so the keys are the same on every machine.
The command never forwards `"$@"`:
git passes a config-based hook its arguments itself,
so forwarding them passes each twice.

`hk install` has no dry run.
`generate:hk-hooks` (§12) runs `hk install --global` with `GIT_CONFIG_GLOBAL` pointing at an empty scratch file and renders what it wrote,
so the machine's own git config is never touched.
It runs from a directory with no `hk.pkl`,
because inside a project hk installs that project's hooks rather than its four global events,
and with a `PATH` on which `mise` is `~/.local/bin/mise`:
hk writes whichever `mise` it finds first,
and the shims directory can hold a link to mise that would put the shims path in the keys.
A `[doctor.checks]` entry runs the same command and fails when the two disagree,
so a change in hk reaches the table through a pull request rather than by surprise.

### SSH

`~/.ssh` is a `[bootstrap.directories]` entry at `0700`.
`~/.ssh/config` is declared, not deployed:
`[bootstrap.ssh.config]` writes our `Host` entries into a marked region,
creating the file when it is missing,
and leaves anything outside the region alone.
Each machine has its own key,
which a `post-dotfiles` hook generates when it is missing,
and which never leaves the machine.

A machine that accepts logins declares who may log in
with `[bootstrap.ssh.authorized_keys.<user>]` in its machine file,
listing other machines' public keys from `conf.d/ssh/keys/`.
The Mac mini accepts caladan's key, so it can be reached for help without a screen.
mise cannot turn Remote Login on,
so it is a manual step in `docs/macos-manual.md`,
and a `[doctor.checks]` entry checks that sshd accepts connections.

### Services

A background agent is a `[bootstrap.services.<name>]` entry with `scope = "user"`,
which mise writes as a LaunchAgent on macOS and a systemd user unit on Linux.
A scheduled job needs a calendar, which `[bootstrap.services]` does not have,
so it is a `[bootstrap.macos.launchd.agents]` entry in a module's `mise.macos.toml`
and a `[bootstrap.linux.systemd.units]` timer in its `mise.linux.toml`,
both running the same command (§9).

### Repositories

zsh plugins are `[bootstrap.repos]` entries in the zsh module, with no `ref`, and `optional = true`.
Apply clones a missing checkout and leaves an existing one alone,
`--update` fast-forwards it,
an unreachable plugin fails only itself, not the run,
and status needs no network.

### Hostname

mise has no hostname support.
Each machine file names itself:

```toml
# global/config.caladan.toml
[bootstrap.hooks]
pre-packages = "~/.config/mise/libexec/hostname set caladan"

[doctor.checks.hostname]
description = "The OS hostname is caladan"
run = "~/.config/mise/libexec/hostname check caladan"
hint = "Run `mise bootstrap`."
```

`set` writes the three macOS names with `scutil`,
or the static hostname with `hostnamectl`,
and does nothing when they already match.

### A shared machine

The family Mac mini is configured through its admin account,
which is the user's own and runs the same bootstrap as caladan,
with `config.tauceti.toml` as its machine layer.
That account owns everything machine-wide:
the Homebrew prefix, `/Applications`, the hostname, power and host checks,
`scope = "system"` preferences, and the sync agent.
Family members' accounts are standard users, created by hand;
they see the shared apps and machine-wide settings,
and nothing deploys into their homes.

The machine file differs from caladan's in what it leaves out as much as what it adds:
no development-only apps or App Store purchases tied to one Apple ID,
and the family's own apps instead.
Development tools still install, for the admin account only, since they live in its home.

## 7. Shells

### Files

| File                             | Read by                                  | Holds                                                 |
| -------------------------------- | ---------------------------------------- | ----------------------------------------------------- |
| `~/.zshenv`                      | every zsh                                | `ZDOTDIR`, then the shared environment                |
| `~/.config/zsh/.zshenv`          | a zsh that inherits `ZDOTDIR`            | the same file as `~/.zshenv`                          |
| `~/.config/zsh/.zprofile`        | login zsh                                | `PATH` restored after macOS's `path_helper`           |
| `~/.config/zsh/.zshrc`           | interactive zsh                          | `compinit`, then `mise activate zsh`, plugins, prompt |
| `~/.bash_profile`                | login bash                               | the shared environment, then `.bashrc`                |
| `~/.bashrc`                      | interactive bash                         | `mise activate bash`, completions, prompt             |
| `~/.config/shell/env.sh`         | both, through the files above            | XDG variables, tool relocations, `PATH`, `BASH_ENV`   |
| `~/.config/shell/path.sh`        | `env.sh`, and `.zprofile` again          | `PATH`, restored after `path_helper`                  |
| `~/.config/shell/interactive.sh` | `.zshrc` and `.bashrc`                   | functions, pager and fzf settings                     |
| `~/.config/bash/env`             | non-interactive bash, through `BASH_ENV` | the shared environment                                |
| `~/.config/shell/os.sh`          | `env.sh`, when present                   | the OS layer                                          |
| `~/.config/shell/machine.sh`     | `env.sh`, when present                   | the machine layer                                     |

`~/.zshenv`, `~/.bash_profile`, and `~/.bashrc` are the only shell files in `$HOME`:
bash has no relocation, and zsh needs one file to learn `ZDOTDIR`.
`~/.config/bash/env` loads `env.sh` only when `SHELL_ENV` is unset,
which `env.sh` exports as its last step,
so a script keeps the environment it inherits,
and the `PATH` a mise task or an activated shell gave it.

`os.sh` and `machine.sh` deploy from the shell module's `mise.macos.toml`, `mise.linux.toml`, and `mise.<machine>.toml`,
so the runtime sources fixed names
and no variable names the OS or the machine.

`env.sh` is static and spawns nothing.
It runs for every bash script through `BASH_ENV`,
so it costs only assignments.
Homebrew's paths are written out, since no `brew` is installed to run `brew shellenv`.

### Tools in every context

| Context                                       | Tools arrive through                                                        |
| --------------------------------------------- | --------------------------------------------------------------------------- |
| Interactive zsh or bash                       | `mise activate`: tools, `[env]`, and directory hooks                        |
| A process started from a login shell          | mise's shims, on `PATH` from `env.sh`                                       |
| Non-interactive bash                          | `BASH_ENV` → `env.sh` → shims                                               |
| Claude Code's Bash tool                       | `mise env` before each command, from the claude module's `mise-env.sh` hook |
| A `[bootstrap.services]` agent or launchd job | its declared command, by absolute path                                      |
| `env -i`, cron                                | an absolute path, or `PATH` set in the crontab                              |

mise's `[bootstrap.mise_shell_activate]` is not used.
It writes to fixed `~/.zshrc` and `~/.zprofile` paths and ignores `ZDOTDIR`,
and our files are deployed whole, so they carry their activation lines themselves.

### Activation caches

Expensive init scripts — starship, zoxide, fzf, fnox — are cached under `$XDG_CACHE_HOME/<shell>/init/`.
Each tool's `postinstall` regenerates its cache when its version changes,
and the rc file generates it inline when the cache is missing,
so a cleared cache costs one slow start rather than a broken one.

A tool's `postinstall` runs with `MISE_GLOBAL_CONFIG_FILE` pointing at `config.toml` alone,
so a hook that calls `mise` sees no `conf.d/` and no layers.
Hooks read `$MISE_TOOL_INSTALL_PATH` and `$MISE_TOOL_VERSION` instead,
and never `{{ vars }}`.
A tool whose `postinstall` leaves files behind declares a `postuninstall` that removes them.

### Completions

- mise's own: `mise completion zsh --install`, and the same for bash.
- Tools mise installs from `packslip:` — hk, fnox, usage, pitchfork — ship completions mise loads itself.
- Every other tool's `postinstall` calls `libexec/completions`,
  which writes into `$XDG_DATA_HOME/zsh/site-functions` and `$XDG_DATA_HOME/bash/completions`,
  and its `postuninstall` removes them.

`.zshrc` adds `$XDG_DATA_HOME/zsh/site-functions` to `fpath`
and runs `compinit -d "$XDG_CACHE_HOME/zsh/compdump"`
before `mise activate zsh`.
Activation runs its own `compinit` when `compdef` is not yet defined,
and that one writes `$ZDOTDIR/.zcompdump`.
With `compdef` already defined, activation registers the packslip completions at once.

### Aliases

Interactive aliases are `[shell_alias]` entries.
They exist only in activated shells,
which is what an alias is for:
a script never sees one.

## 8. Secrets

- fnox holds every secret, as `secrets.md` in the standards lays out:
  the macOS Keychain for secrets that never leave the machine,
  age for anything committed.
  Every secret has `if_missing = "error"`.
- The forge token the sync agent and `init:forge` use is `FORGEJO_TOKEN`
  in the global fnox config's `forge` profile, in the Keychain.
- A file that carries a secret is a `mode = "fnox"` entry.
  Its content lives in fnox, never in the repo,
  and `mise dot add` refuses to capture it.
- A template that needs a secret declares it in `[bootstrap.secrets]`
  and runs under `fnox exec -- mise bootstrap`.
- fnox's own config is deployed by the fnox module.
  Its age key stays on the machine and is never deployed;
  `*.age.txt` and `age.txt` are ignored.
- gitleaks scans every committed blob (§12).

A fresh machine has an empty Keychain and no fnox until the tools phase.
So nothing on the first bootstrap's path may need a secret:
an entry that does is resolved before any change is made,
and a missing value stops the whole run.
Secret-bearing entries live in a `secrets` environment,
which a machine adds to its `miserc.local.toml` once its Keychain holds them,
and the sync agent stays off until then.

## 9. Lifecycle

### A fresh machine

```sh
curl -fsSL https://mise.run | sh
MISE_IGNORED_CONFIG_PATHS="$HOME/.local/share/dotfiles/.config" \
  ~/.local/bin/mise -E <machine> bootstrap \
  --from https://forge.cloud.boldlygo.dev/seth/dotfiles.git \
  --from-dir ~/.local/share/dotfiles \
  --config-dir global \
  --save-env --yes
```

`<machine>` names the machine's layer, `global/config.<machine>.toml`.
The first clone comes from the forge over HTTPS,
because a fresh machine has no SSH key yet;
the public GitHub mirror, `https://github.com/sedalu/dotfiles.git`, stands in if the forge is down.
mise installs git first if the machine has none,
clones the checkout,
creates the config link,
saves the machine's environment,
installs the Command Line Tools,
and applies every part in its own order.
It applies from inside the checkout, which it trusts,
so `MISE_IGNORED_CONFIG_PATHS` keeps out the checkout's own `.config/`:
that is the repo's tooling, for the dev clone and CI, never a machine.

Then, by hand:

1. Register the machine's SSH key with the forge and with GitHub.
2. If the first clone came from the GitHub mirror, point `origin` at the forge:
   `git -C ~/.local/share/dotfiles remote set-url origin git@forge.cloud.boldlygo.dev:seth/dotfiles.git`.
3. Store `FORGEJO_TOKEN` with `fnox set --profile forge`,
   and add `secrets` to the machine's `env`.
4. Run `dotfiles:doctor`.

A `[doctor.checks]` entry fails until `origin` is the forge,
and another until the sync agent has run once,
so a machine left half set up is reported, not forgotten.

### Applying by hand

`mise bootstrap` applies everything;
`mise dot apply` applies files only.
Both list their changes and ask first when attended.
`dotfiles:update` is the attended form of the sync agent's apply:

```sh
mise bootstrap --self-update --update --upgrade
```

- `--self-update` updates mise first and reruns the bootstrap with the new version,
  so the run meets the floor.
- `--update` fast-forwards the checkout before loading its config,
  then the plugin repositories.
- `--upgrade` moves every tool and package to its newest release.
  This is how a machine stays current;
  nothing in the repo changes when it does.

It runs without `--yes`:
the confirmation marks any copy edited in place,
and a person decides what to keep (§5).
It runs from `$HOME`,
so a trusted project's own `bootstrap` task never joins the run.

### Syncing

`dotfiles:sync`, a global task, keeps a machine and `main` converged in both directions.
A launchd agent on macOS and a systemd timer on Linux, declared in `conf.d/dotfiles/mise.secrets.toml`,
run it daily and after login,
as the machine's own user, with no terminal,
under `fnox exec --only FORGEJO_TOKEN --redact`, so the token reaches it only in its environment.
Each run does four things, in order:

1. **Settle.**
   It fetches `main` from the forge over SSH, with the user's key, whatever `origin`'s URL,
   and asks the forge about the pull request it last opened, which `sync.json` records.
   While that pull request is open, this step does nothing.
   Once it is closed, merged or not, `main` is the answer:
   - Each path it proposed, whose content in the checkout is still what was proposed,
     is discarded back to `HEAD`;
     the apply's fast-forward then brings whatever `main` holds for it.
   - Each deployed copy or preference it captured, whose value on the machine is still what was captured,
     is *released*:
     capture skips it, and the apply overwrites it.
   - The branch is deleted.

   So a rejected change is undone on the machine,
   and a change a reviewer edited before merging arrives as they edited it.
   A path changed again on the machine since the proposal is left alone,
   and becomes part of the next one.
   A released item stays released in `sync.json` until an apply succeeds.

2. **Capture.**
   It collects every change made on the machine into the checkout's working tree:
   - live edits to deployed copies, through `mise dot add --changed`;
   - macOS preferences declared in our config whose value the machine now differs on,
     rewritten in the file that declares them,
     the highest-precedence loaded config with the key.
     The rewrite is `mise config set`.
     It drops a replaced key's comments,
     so the preference tables carry none:
     what each key controls is in `docs/macos-preferences.md`, which names no values.
     A key that SetShot's knowledge base (`settings-kb.json`, MIT, bundled in the SetShot app every Mac installs) flags as noise
     is one macOS rewrites on its own, so capture leaves it to the apply and logs the reason instead of proposing it;
   - what `mise use -g` and `mise settings set` already wrote there.

   A template edited in place cannot be captured;
   the run records it as a failure and goes no further.

3. **Propose.**
   The proposal is the checkout's difference from `HEAD`.
   Each run rebuilds `sync/<machine>` from it:
   a fresh branch from `origin/main`, with the difference as one commit,
   built with plumbing alone — a temporary index, then `git merge-tree` onto `origin/main` —
   so the checkout's index and branch never move, and no commit hook runs.
   If the rebuilt tree differs from the pushed one,
   it force-pushes the branch,
   and opens the pull request on the forge with `FORGEJO_TOKEN`, or lets the push update the open one.
   So an open pull request stays rebased on `main` and picks up later edits,
   and an empty proposal closes it.
   The run records the pull request, the commit it pushed, and what it captured, in `sync.json`.

   The pull request is reviewed like any other and never automerges:
   a change made on one machine reaches the others only once someone accepts it.
   While it is open, the checkout keeps the change as uncommitted dirt,
   so the machine keeps behaving as it was changed to.

   The agent never overwrites someone else's work on the branch.
   If its head is not the commit the run last pushed,
   a reviewer has pushed to it,
   and the run leaves the branch alone until the pull request closes.
   If the difference does not apply cleanly onto `origin/main`,
   the run records the conflict, notifies, and leaves the pushed branch as it was.

4. **Apply.**
   If the checkout is clean,
   and every deployed copy and preference matches its source or is released,
   it runs `mise bootstrap --self-update --update --upgrade --yes` in two passes:
   first skipping every part that can need root —
   `accounts`, `files`, `packages`, `user`, and `macos-launchd-daemons`,
   and `macos-defaults` while any preference is declared with `scope = "system"` —
   then with `--only` those parts.
   Otherwise it applies nothing:
   the open sync pull request is the reason, and the run says so.

`--yes` is safe there because the run has just proved that the only changes it will overwrite are ones a closed pull request settled.

The passes exist because of how a run without a terminal treats root.
A part whose root-owned state already matches needs no `sudo`, and passes.
A part with a root change pending fails when `sudo` needs a password,
and the run stops there: every later part is skipped, on every run, until the change is applied.
A Homebrew cask whose upgrade runs an installer is such a change.
Split, the first pass keeps dotfiles, preferences, and tools current whatever root is waiting on,
and the second records its failure and notifies,
naming the attended `dotfiles:update` that applies it.

Each run writes its outcome to `$XDG_STATE_HOME/dotfiles/sync.json`
and posts a desktop notification only when it fails or opens a pull request.
`dotfiles:doctor` fails when the last successful run is more than two days old.

An apply upgrades the machine's tools and packages whether or not `main` moved,
so a machine with nothing pending is never more than a day behind a release.
Renovate's pull requests change only the repo's own tooling (§12);
a machine pulls them with everything else and has nothing to apply from them.

### Why not mise's own sync mechanisms

- **Pull mode** applies a repository as a root-run *project*,
  and loads no account's global config,
  so it cannot keep a `~/.config/mise` that is itself the configuration.
  It also accepts only SSH-signed commits,
  while every merge to `main` here is a squash the forge makes.
  It is the right tool for the homelab's fleet hosts, not for these machines.
- **`mise bootstrap remote`** pushes a project, or adopts a repository into `~/.config/mise` itself;
  neither keeps the checkout and its link.
  A machine here reaches the forge on its own, so it needs no one to push to it.
- **Dotfile history sync** (`mise dot origin set`) shares tracked files in place between machines,
  through a repository of its own, without review.
  It answers a different question —
  "keep my edits identical everywhere" rather than "propose my edits to a reviewed source" —
  and would put a second source of truth beside `main`.

### Health

`dotfiles:doctor`, a global task, fails if any of these fail:

1. `mise bootstrap status --missing` —
   every declared part, tools, files, and host checks included, against the machine.
2. `mise bootstrap settings status --missing` —
   the git keys, which the command above does not check.
3. `mise doctor project` —
   every `[doctor.checks]` entry the global config declares,
   with each one's hint.

The checks cover what `status` cannot see:

| Check                 | Declared in              | Asserts                                                          |
| --------------------- | ------------------------ | ---------------------------------------------------------------- |
| `hostname`            | each machine file        | the OS hostname is the machine's name                            |
| `macos:reset-keys`    | `conf.d/macos/`          | every reset-list key is absent                                   |
| `dotfiles:origin`     | `conf.d/dotfiles/`       | `origin` is the forge                                            |
| `dotfiles:config`     | `conf.d/dotfiles/`       | `mise dot status` prints no warning                              |
| `dotfiles:sync`       | `conf.d/dotfiles/`       | the sync agent last succeeded within two days                    |
| `git:hk-hooks`        | `conf.d/git/`            | the hook keys match what `hk install --global` would write       |
| `ssh:key`             | `conf.d/ssh/`            | the machine's key exists                                         |
| `claude:guards`       | `conf.d/claude/`         | each Claude Code guard loads and returns the expected decision   |

`dotfiles:config` exists because mise skips an invalid `[dotfiles]` entry or an unknown key with only a warning,
which `status --missing` does not count.

## 10. Global tasks

`global/tasks/` is `$MISE_CONFIG_DIR/tasks`, so its tasks run from any directory:

| Task               | Does                                       |
| ------------------ | ------------------------------------------ |
| `dotfiles:sync`    | Settle, capture, propose, and apply (§9)   |
| `dotfiles:update`  | Apply, attended (§9)                       |
| `dotfiles:doctor`  | Check this machine (§9)                    |
| `worktree:*`       | Drive the sibling-worktree layout          |
| `ref:*`            | Clone and refresh reference checkouts      |

A project task with the same name shadows a global one,
so every global task carries a prefix no project uses.
A task that acts on the caller's directory sets `dir = "{{cwd}}"`,
since a global task otherwise runs in `$HOME`.

No global task is named `bootstrap`.
mise runs a task by that name on every `mise bootstrap`,
so imperative steps live in hooks, owned by the module they serve.

## 11. Claude Code

`~/.claude` stays Claude Code's own directory:
its sessions, projects, and caches are app state, not configuration.
The claude module deploys our files into it as one copy group, `claude` (§5):

| Target                                                    | Method                              |
| --------------------------------------------------------- | ----------------------------------- |
| `CLAUDE.md`, `statusline-command.sh`, `hooks/`, `skills/` | the group's walk                    |
| `settings.json`                                           | a merge edit in the group, our keys |

A file removed from the module leaves `~/.claude` on the next apply.
The guards' shared library deploys with them, under `hooks/`,
so no guard reads from the checkout.
`settings.json` names paths with `~`, never an account's home,
so the module serves every machine unchanged.

The `claude:guards` check drives each deployed guard end to end,
because a guard that cannot load fails open,
and an open guard looks exactly like a session with nothing to block.

Leave `skills.auto_sync` off, and declare no `[skills]`.
Both would link skills into `~/.claude/skills`,
a directory the claude module owns;
and `[skills]` is still experimental.
A skill we want from elsewhere is vendored into the module instead.

## 12. The repo's own tooling

Everything outside `global/` is the repo's own:
what lints and checks the deployed configuration as source,
and never runs on a machine as part of it.

### Units

The checkout is a standards repo whose subject is `global/`.
It takes the `base`, `pipeline`, `toml`, `markdown`, `yaml`, `json`, and `shell` units by pin,
as `docs/distribution.md` in the standards lays out:
one `packslip:` tool per unit in `.config/mise/config.toml`,
whose `postinstall` writes the unit's files into the repo,
and Renovate moves the pins.
Nothing a unit ships is edited here;
the repo's own entries go in the files `setup.md` reserves for them:

| File                                | Holds                                                                 |
| ----------------------------------- | --------------------------------------------------------------------- |
| `.config/mise/config.toml`          | The unit pins, and the repo's own tools                               |
| `.config/mise/conf.d/~<topic>.toml` | The repo's own tasks and environment, one file per topic              |
| `.config/mise/tasks/`               | The repo's own file tasks, each a child of a standards verb           |
| `.config/hk.d/project.pkl`          | The repo's own hk steps, and `notOurs`                                |
| `.typos.toml`                       | Spelling allow-lists                                                  |
| `.gitignore`                        | The repo's own ignores                                                |

`README.md`, `.claude/CLAUDE.md`, and `docs/` divide as `documentation.md` describes.

### Tasks

The standards' base unit supplies the verbs —
`check`, `lint` and `fix` with their `:staged`, `:all`, and `:pr` scopes,
`check:standards`, `generate`, `test:e2e`, and the hook tasks —
and the repo adds only children, each joining its verb by tag:

| Task                  | Tag         | Does                                                       |
| --------------------- | ----------- | ---------------------------------------------------------- |
| `generate:tasks`      | `generate`  | `docs/TASKS.md`, global tasks included                     |
| `generate:macos`      | `generate`  | The macOS reset list's catalog data                        |
| `generate:hk-hooks`   | `generate`  | The git module's hk hook keys                              |
| `test:e2e:linux`      | `test:e2e`  | A fresh bootstrap of the Linux layer in a lima VM          |

`generate:tasks` reads `mise tasks ls --json` for both scopes,
since `mise generate task-docs` skips global tasks.
Its output is the repo's own, so the pipeline lints it like any other file.

`test:e2e:linux` proves goal 1 on Linux:
it runs the fresh-machine command against the checkout in a fresh Ubuntu VM that lima starts,
and passes only if `dotfiles:doctor` does.
A VM rather than a container,
because a container has no systemd user manager,
and mise would skip any systemd unit a module declares instead of applying it.
The checkout is the working tree as it stands, committed with plumbing on `main` in a scratch repo,
mounted read-only, and nothing else of the host is;
the VM is deleted when the run ends.
It is VM-marked: `VM_TESTS` is a switch with the semantics `testing.md` gives `CONTAINER_TESTS`,
so CI runs it wherever the runner can start a VM,
and reports it skipped where `VM_TESTS=off`.
`CONTAINER_TESTS` cannot serve, since a runner with Docker but no hypervisor must not set it;
the switch is proposed to the standards as boldlygo/standards#118.

### Pipeline

The pipeline is the standards' units, unedited, and nothing else.

- **Pins.** `.config/mise/config.toml` pins every unit and every pipeline tool exactly,
  with `lockfile = true` and `tool_config.locked = true` from the base unit,
  and `lockfile_platforms` covering `macos-arm64`, `linux-x64`, and `linux-arm64`.
  These are the only pinned versions in the repo;
  nothing under `global/` reaches this lockfile.
- **Hooks.** The pipeline runs on commit through the hk hook keys the deployed git module declares (§6),
  which dispatch to hk for every repo on the machine,
  with `HK_MISE=1` from the base unit.
- **Scope.** Everything under `global/` is ours, so every formatter and linter covers it.
  The shell unit's steps find shell files by extension, shebang, and type;
  the extensionless bash sources carry a shebang so they are found too,
  and `project.pkl` lists the zsh sources in `notOurs`, since neither shellcheck nor shfmt reads zsh.
  App-owned files never enter the repo,
  so `notOurs` otherwise holds only vendor-generated output.
- **Secrets.** gitleaks runs in `git` mode, over every committed blob.
- **CI.** `.forgejo/workflows/` holds the pipeline unit's four workflows, as shipped:
  `pipeline.yaml`, `check.yaml`, `release.yaml`, and `deploy.yaml`,
  in the shared `artifacts.cloud.boldlygo.dev/boldlygo/runner` image.
  `release` and `deploy` skip themselves, since no task carries their tag.
  Every tool arrives from the lockfile.
- **Drift.** `check:standards`, the "Standards" step of `check`,
  fails while a file a pinned unit installed differs from the unit.
- **Protection.** `init:forge` from the standards' checkout sets the branch rules `git.md` names:
  no direct pushes, by anyone,
  `pipeline / check (pull_request)` required,
  and squash-only merges that delete the branch.
  So Renovate's automerge and the sync agent's pull requests both wait for the check.
- **Renovate.** `.forgejo/renovate.json5` extends the standards' `base.json5` preset,
  and moves the unit pins, the pipeline tools, and the runner image.
  It adds the one thing `dependencies.md` lets a repo add,
  a mise-scoped `ignorePaths: ["global/**"]`,
  because `global/` is mise config the repo ships rather than uses.
  Without it the mise manager would match the module files under `global/conf.d/`, since they are named `mise.toml`,
  and bump a hold (§6) as if it were a pin.
  None of `config:recommended`'s default ignore paths holds a mise file here,
  so replacing that list for the mise manager drops nothing the repo needs.

## 13. Remaining custom code

Each entry is a gap in mise, and is retired when mise closes it.

| Gap                                             | Code                                                     | Retire when mise                                           |
| ----------------------------------------------- | -------------------------------------------------------- | ---------------------------------------------------------- |
| Proposing a machine's changes as a pull request | `dotfiles:sync`, `libexec/dotfiles-sync`                 | — the pull request is this repo's own workflow             |
| Unattended apply of a global-config checkout    | the same                                                 | pulls a global-config checkout as pull mode does a project |
| Capturing changed macOS preferences             | `libexec/macos-defaults capture`                         | writes observed values back to their declaration           |
| Keys kept at their macOS default                | `libexec/macos-defaults`, `pre`/`post-defaults` hooks    | declares an absent default                                 |
| Restarting only apps whose preferences changed  | the same                                                 | restarts on change, or tells hooks what changed            |
| Setting the hostname                            | `libexec/hostname`, a `pre-packages` hook                | manages the hostname                                       |
| Completions for tools outside `packslip:`       | `libexec/completions`, tool `postinstall`                | installs completions for every backend                     |
| Cached shell init                               | tool `postinstall`                                       | caches init output                                         |
| `fc-cache` after Linux font installs            | a `post-packages` hook                                   | refreshes the font cache                                   |
| A per-machine SSH key                           | a `post-dotfiles` hook                                   | never — the key is the machine's own                       |
| Keeping git's global config in XDG              | an empty `create_if_missing` seed, `~/.gitconfig` absent | writes the XDG file when neither exists                    |
| hk's hook keys as declarations                  | `generate:hk-hooks`, `git:hk-hooks` check                | hk emits them as data, or mise declares hk hooks           |
| A task catalog that includes global tasks       | `generate:tasks`                                         | covers global tasks in `generate task-docs`                |
| A service that runs from a versioned install    | the Apple `container` tool's `postinstall`               | — specific to that tool                                    |

User scripts — `extract`, `genpass`, `path`, `port`, and the like — are not gaps;
they are a `bin` module, a copy group into `~/.config/bin`.
The worktree tasks' shared library moves to `libexec/`.

## 14. Upcoming mise changes

| Version    | Change                                                          | Response                                        |
| ---------- | --------------------------------------------------------------- | ----------------------------------------------- |
| 2027.3.0   | Removes `script`/`scripts` in hook tables                       | hooks use `run`                                 |
| 2027.3.3   | Removes `[bootstrap].config_roots`                              | not used; `conf.d` folders                      |
| 2027.4.0   | Removes Tera v1                                                 | templates are written for v2                    |
| 2027.5.0   | Warns about macOS preferences under `[bootstrap.macos]`         | declared under `[bootstrap.settings.macos]`     |
| 2027.6.0   | `auto_env` on by default                                        | none; already set                               |
| 2027.8.10  | `conf.d` filename suffixes select environments                  | single-file fragment names carry no dots        |
| 2027.10.4  | Removes the legacy bootstrap part names                         | scripts and docs use the current names          |
| 2028.5.0   | Stops reading macOS preferences under `[bootstrap.macos]`       | none; already moved                             |
| announced  | `*` in dotfiles `exclude` patterns stops crossing `/`           | write `**` where a pattern spans directories    |

`[bootstrap.macos] command_line_tools` is not a preference,
and stays under `[bootstrap.macos]`.

## 15. Open questions

1. **The Linux distribution.**
   Its package manager, desktop apps, and services fill `config.linux.toml` once it is chosen.
