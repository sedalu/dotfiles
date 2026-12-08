# Migration to the reimagined design

How this repo moves from its current layout to [`DESIGN-REIMAGED.md`](DESIGN-REIMAGED.md).
Each phase is one pull request that leaves caladan working,
is verified on caladan before it merges,
and is applied there with `mise bootstrap` before the next one starts.
Section numbers (§) refer to the design.
Each phase names the subject it changes, as the design divides them:
the **deployed configuration** under `global/`, which every machine runs,
or the **repo's own tooling**, which only the dev clone and CI run.

Until phase 7 lands, nothing applies on its own,
so every merged phase is applied by hand in the system checkout:
`git -C ~/.local/share/dotfiles pull --ff-only && mise bootstrap`.

## Phase 0 — Spikes

Done, on mise 2026.12.4 and hk 2.15.0, in an isolated `HOME` under the session's scratchpad.
Each answer is written into the design, and its open question removed.

| Spike | Question                                                                                          | Answer                                                                                                                                                                          | Design  |
| ----- | ------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------- |
| A     | Unattended `mise bootstrap --yes`: does a root step without passwordless `sudo` fail only itself? | No: the run stops at that part and skips every later one. A part whose root state already matches needs no `sudo`. So the agent applies in two passes, root-capable parts last. | §9      |
| B     | Can `mise config set --file` rewrite a `[bootstrap.settings.macos]` key and keep comments?        | It reaches every key, quoted domains included, but drops the comments on a key it replaces. tomlkit keeps them.                                                                 | §9, §13 |
| C     | Does a copy group keep a script's executable bit?                                                 | Yes, when it writes the file. A mode-only change is not seen until the content changes.                                                                                         | §5      |
| D     | Does a group resolve `dotfiles.root = "{{ mise_config_dir }}/conf.d"` through the link?           | Yes: it renders to the link's path, and the group walks it.                                                                                                                     | §5      |
| E     | The exact hook keys `hk install --global` writes.                                                 | No `--dry-run` exists; a scratch `GIT_CONFIG_GLOBAL` captures them. With `HK_MISE=1` they carry a `PATH="$PATH":~/.local/bin` prefix.                                           | §6      |

## Phase 1 — Adopt the standards' units

**Subject:** the repo's own tooling (§12), except the hook keys in `git/config`, which deploy.
Nothing else under `global/` deploys differently.

- Pin `base`, `pipeline`, `toml`, `markdown`, `yaml`, `json`, and `shell` as `packslip:` tools in `.config/mise/config.toml`,
  then `mise lock && mise install`, and commit what the units' `postinstall` wrote.
- Move the repo's own pieces into the files `setup.md` reserves:
  hk steps and `notOurs` into `.config/hk.d/project.pkl`,
  allow-lists into `.typos.toml`,
  and anything else into `.config/mise/conf.d/~<topic>.toml`.
- Drop what the units now supply:
  the monolithic `hk.pkl`, the `check`/`lint`/`fix` file tasks, and the duplicated `[env]` and settings.
- Fix the sidecar drift the units' copies reject:
  `rumdl` MD041 becomes inline directives,
  and `ryl`'s `line-length` exception goes.
- Rename `catalog:tasks` to `generate:tasks` and `catalog:macos` to `generate:macos`, tagged `generate`;
  stop excluding `docs/TASKS.md` from lint.
- Replace `.forgejo/renovate.json5` with the `extends` line
  and a mise-scoped `ignorePaths: ["global/**"]`, as `dependencies.md` allows (§12).
- Fix the hk hook keys in `git/config`:
  no `"$@"`, `--staged` on `pre-commit`, the four events hk installs, in the form §6 gives.
- Run `mise run init:forge seth/dotfiles` from the standards checkout after the workflows land.

**Verify:**

- `mise run check` passes locally, `check:standards` included.
- The pull request's `pipeline / check` passes on the forge.
- A commit in another repo runs its hooks once, with no doubled arguments.
- Renovate run locally with `--platform=local` proposes nothing under `global/`,
  and still proposes the unit pins.

## Phase 2 — Floor and machine selection

**Subject:** the deployed configuration.

- `min_version = "2026.12.4"`.
- `miserc.toml`: `auto_env = true`, and no `env`.
- `.config/miserc.toml`, tracked: `ignored_config_paths = ["../global/**"]`.
- Write `~/.config/mise/miserc.local.toml` with `env = ["caladan"]` on caladan, by `mise -E caladan bootstrap --save-env --only files`.
- Remove `DOTFILES_MACHINE`, `~/.dotfiles`, and the hostname derivation in `env.sh`.

**Verify:**

- `env -i HOME="$HOME" ~/.local/bin/mise config ls` lists `config.caladan.toml`.
- A new login shell and `mise bootstrap status --missing` behave as before.

## Phase 3 — Modules

**Subject:** the deployed configuration.
A mechanical move that changes no deployed byte.

- `dotfiles.root = "{{ mise_config_dir }}/conf.d"`.
- Move each app folder to `global/conf.d/<app>/`, with its `[dotfiles]` and `[dotfile_groups]` in that folder's `mise.toml`:
  bat, bin, claude, cmux (`mise.macos.toml`), dlv, fnox, gh, ghostty, git, glow, go, helix, lazygit, ssh, starship, xdg (`user-dirs.dirs`).
- Drop leading dots from source names; the shell sources keep their current targets until phase 4.
- `global/hooks/` and `lib/worktree.sh` move to `global/libexec/`, and every caller names `~/.config/mise/libexec/…`, never `$DOTFILES_DIR`.
- `obsidian/` templates move into an obsidian module in `config.caladan.toml`'s scope, or are retired, by the user's choice.

**Verify:**

- `mise dot diff` is empty, and `mise dot status` shows the same entries, all up to date.
- `mise tasks ls` lists the same global tasks.

## Phase 4 — Shells

**Subject:** the deployed configuration.

- `zsh`, `bash`, and `shell` modules, per §7:
  `ZDOTDIR=~/.config/zsh`, `env.sh` with `os.sh` and `machine.sh` from their layers,
  `~/.config/bash/env` through `BASH_ENV`.
- Drop the unused files: `.zlogin`, `.zlogout`, `.bash_login`, `.bash_logout`, `.profile`.
- Add `absent` entries for every legacy path a relocated tool used to write.
- zsh plugins move into the zsh module, with `optional = true`.

**Verify:**

- Interactive zsh, login bash, `bash -c 'command -v rg'`, and `env -i bash --login -c 'command -v rg'` all find the tools.
- `zsh -i -c exit` stays under its current startup time.
- `~/.config/shell/zsh` is gone, and nothing writes `~/.zcompdump`.

## Phase 5 — Declarative system state

**Subject:** the deployed configuration.
Split into three pull requests if it reviews better.

- **Packages:**
  unprefixed `bash`, `git`, `zsh`, `openssl@4`, `pkgconf` in the base;
  `brew:mas`;
  `[bootstrap.macos] command_line_tools = true`;
  cmux as `brew-cask:`, steam as `macos-app:`;
  retire `install-app` and `install-fonts`.
- **Tools:**
  every tool with no files into `config.toml`'s `[tools]`,
  OS-only tools into their module's `mise.macos.toml`,
  every version `latest`, as `tooling.md` has a personal global config declare;
  `postinstall` hooks read `$MISE_TOOL_*`, with a matching `postuninstall`.
- **Preferences:**
  `[bootstrap.macos.defaults]` moves to `[bootstrap.settings.macos]` in `config.macos.toml` and `config.caladan.toml`;
  `lib/dotfiles/macos*.sh` becomes `libexec/macos-defaults` with its data in `conf.d/macos/`;
  `[bootstrap.settings.macos.expect]` for caladan.
- **Git:**
  the seed, `~/.gitconfig` absent, `[bootstrap.settings.git]` with our keys and the hk hook keys;
  identity and signing key in `config.caladan.toml`'s git table, or the base if every machine shares them.
- **SSH:**
  `[bootstrap.directories]`, `[bootstrap.ssh.config]` from today's `ssh/config`, the key hook.
- **Login shell and hostname:**
  `login_shell = "zsh"` in the base; `libexec/hostname` from caladan's file.

**Verify:**

- `mise bootstrap --dry-run` lists no change but the moves the pull request intends.
- After applying, `mise bootstrap status --missing` and `mise bootstrap settings status --missing` pass.
- `git config --global --list` shows the same effective values as before.
- `ssh -G forge.cloud.boldlygo.dev` resolves as before.

## Phase 6 — Tasks and health

**Subject:** both.

- Deployed: global `dotfiles:update` and `dotfiles:doctor`, and the `[doctor.checks]` in §9.
- Repo: retire the project `bootstrap`, `machine`, `install*`, `update*`, and `doctor*` tasks;
  add `generate:hk-hooks`, and have `generate:tasks` cover global tasks.

**Verify:**

- `dotfiles:doctor` passes on caladan from `$HOME`,
  and fails as expected after each of these: a deployed file is edited, a git key changes, `origin` changes.

## Phase 7 — The sync agent

**Subject:** the deployed configuration.

- `FORGEJO_TOKEN` in fnox's `forge` profile; the `secrets` environment (§8).
- `global/tasks/dotfiles/sync` and `libexec/dotfiles-sync`: settle, capture, propose, apply (§9).
- `libexec/macos-defaults capture`, rewriting through `mise config set` (§9),
  with the preferences' comments moved to `docs/macos-preferences.md`, since `mise config set` drops them,
  and leaving to the apply a key SetShot's `settings-kb.json`, bundled in the app, flags as noise.
- The launchd agent and the systemd timer in `conf.d/dotfiles/mise.secrets.toml`,
  which loads only in the `secrets` environment, so the agent stays off until a machine adds it.
  The apply is the task's `--apply` flag, which both pass from step 2 below.
- `sync.json`, which records the open pull request, its pushed commit, and what it captured, so a later run can settle it;
  notifications; the `dotfiles:sync` doctor check.
- Two fixes from Phase 6's verification:
  - `dotfiles:doctor` prints only the rows a failing part counts as differing, not the whole table.
    The settings part filters its JSON on `state`;
    the status part's JSON carries no per-row flag, so it filters on the states mise counts.
  - `dotfiles:origin` accepts the forge's scp-style SSH address, `git@forge.cloud.boldlygo.dev:seth/dotfiles.git`,
    and its hint and the README name that form:
    mise's output redacts the userinfo of a `scheme://` URL, so the `ssh://` form printed as `ssh://[redacted]@…`.

Roll it out in two steps:

1. With apply off: a week of capture and propose only, reviewing each pull request it opens.
2. With apply on, once a deliberate test passes on caladan:
   merge a harmless change, and watch the next run apply it and upgrade the tools;
   edit a deployed copy, and watch the next run open a pull request and skip the apply;
   edit it again, and watch the next run update that pull request;
   merge a change to `main` meanwhile, and watch the branch rebase onto it;
   merge the pull request, and watch the run after it settle the dirt and apply;
   open another, edit it on the forge before merging, and watch the machine end up with the reviewer's version;
   open another and close it unmerged, and watch the machine return to `main`'s version;
   open another, push a commit to it by hand, and watch the runs leave the branch alone.

**Verify:** each step of that test, and `dotfiles:doctor` passing afterward.

## Phase 8 — Claude Code

**Subject:** the deployed configuration.

- The guards' library moves into `conf.d/claude/hooks/`.
- `settings.json` names paths with `~`.
- `claude:guards` drives the deployed guards.
- The `macos-defaults-diff` skill and its snapshot scripts point at the new paths and tables,
  drop what SetShot's `settings-kb.json` flags as noise,
  and label each remaining change with its description and System Settings location.

**Verify:** `claude:guards` passes, and a blocked command is still blocked in a live session.

## Phase 9 — Linux end to end

**Subject:** the repo's own tooling, testing the deployed configuration.

- `test:e2e:linux`, in a lima VM, VM-marked (`VM_TESTS`), tagged `test:e2e`.

**Verify:** it passes locally, and CI reports it run or skipped, never failed for a missing runtime.

## Phase 10 — The family Mac mini

**Subject:** the deployed configuration.

- Its name is tauceti.
- `config.tauceti.toml`:
  its hostname, its apps and the family's,
  power settings and host checks,
  `[bootstrap.ssh.authorized_keys.sethlumnah]` with caladan's key,
  and no caladan-only apps or App Store purchases.
- `~/Downloads`, linked to iCloud Drive, moves from caladan's file to the xdg module's `mise.macos.toml`, so every Mac has it.
- On the mini, in the admin account: the fresh-machine command of §9, then the manual steps, then phase 7's agent.

**Verify:** `dotfiles:doctor` passes on the mini, a merged change reaches it without a hand, and caladan can `ssh` to it.

## Phase 11 — Retire the old design

**Subject:** the repo's documentation.

- `DESIGN-REIMAGED.md` becomes `DESIGN.md`, and this file is deleted.
- `.claude/CLAUDE.md` and `README.md` describe the new layout and tasks.
- `docs/TODO.md` loses what landed.
