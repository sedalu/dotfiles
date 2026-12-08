# Mise Tasks

Complete reference for every `mise run` task in this repo:
the tree-scoped dotfiles-management tasks and the global `worktree:*` tasks.
For the day-to-day summary, see the [Mise Tasks table in the README](../README.md#mise-tasks).

> [!NOTE]
> This section is generated from each task's Usage spec by
> `mise run generate:tasks` — do not edit it by hand.

<!-- mise-tasks -->
## `check:standards`

- **Usage:** `check:standards`

Fail while a file a standards unit installed differs from the unit — see setup.md

## `dotfiles:doctor`

- **Usage:** `dotfiles:doctor`

Check this machine against its declarations

## `dotfiles:sync`

Settle, capture, and propose this machine's changes; apply main with --apply

- **Usage:** `dotfiles:sync [--apply]`

### Flags

- **`--apply`** — Apply main to the machine once nothing is left to propose

## `dotfiles:update`

- **Usage:** `dotfiles:update`

Update mise, the system checkout, and every tool and package, then apply

## `generate:hk-hooks`

- **Usage:** `generate:hk-hooks`

Regenerate the git module's hk hook keys from what hk install --global writes

## `generate:macos`

- **Usage:** `generate:macos`

Sync macOS defaults catalog from macos-defaults.com

## `generate:tasks`

- **Usage:** `generate:tasks`

Regenerate the task reference in docs/TASKS.md

## `ref:get`

Clone or refresh a reference checkout and print its path

- **Usage:** `ref:get <repo>`

### Arguments

- **`<repo>`** — &lt;host>/&lt;owner>/&lt;repo>, or a full clone URL

## `ref:list`

- **Usage:** `ref:list`

List every reference checkout

## `rotate:gh-pat`

- **Usage:** `rotate:gh-pat`

Open the page that makes this repo's GitHub token, store the token, and set it as the forge's Actions secret

## `run`

Build a target, then run it

- Depends: build {{ usage.target }}

- **Usage:** `run <target> [args]…`

### Arguments

- **`<target>`** — The artifact in dist/ to run
- **`[args]…`** — Arguments passed to the artifact; put them after --

## `test:e2e:linux`

- **Usage:** `test:e2e:linux`

Bootstrap a fresh Linux VM from this checkout and run dotfiles:doctor

## `worktree:branch`

Create a worktree for a new or existing remote branch

- Depends: worktree:fetch

- **Usage:** `worktree:branch [--from <from>] [--name <name>] <branch>`

### Arguments

- **`<branch>`** — Branch to create, or an existing remote branch to check out

### Flags

- **`--from <from>`** — Base branch for new branches (default: remote HEAD)
- **`--name <name>`** — Override the worktree directory name

## `worktree:branches`

- **Usage:** `worktree:branches`

List remote branches

## `worktree:fetch`

- **Usage:** `worktree:fetch`

Fetch all branches from origin and prune deleted ones

## `worktree:init`

Bootstrap a worktree project (clone a URL, or convert the checkout in the current directory)

- **Usage:** `worktree:init [url]`

### Arguments

- **`[url]`** — Repository to clone; omit to convert the checkout in the current directory

## `worktree:list`

- **Usage:** `worktree:list`

List all worktrees

## `worktree:prune`

- **Usage:** `worktree:prune`

Prune stale worktree references

## `worktree:remove`

Remove a worktree and delete its branch

- **Usage:** `worktree:remove <name>`

### Arguments

- **`<name>`** — Worktree directory name, or the branch name it was created from

## `worktree:review`

Switch the pr/ worktree to a given branch

- Depends: worktree:fetch

- **Usage:** `worktree:review <branch>`

### Arguments

- **`<branch>`** — Branch to check out in the pr/ worktree

## `worktree:status`

- **Usage:** `worktree:status`

Show status of all worktrees (branch, dirty, ahead/behind)

## `worktree:sync`

- Depends: worktree:fetch

- **Usage:** `worktree:sync`

Fetch origin and pull all worktrees
<!-- /mise-tasks -->
