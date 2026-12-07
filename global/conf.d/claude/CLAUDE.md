# Personal Claude Notes

## Workflow Orchestration

### 1. Plan Mode Default

- Enter plan mode for ANY non-trivial task (3+ steps or architectural decisions)
- If something goes sideways, STOP and re-plan immediately – don't keep pushing
- Use plan mode for verification steps, not just building
- Write detailed specs upfront to reduce ambiguity

### 2. Subagent Strategy

- Use subagents liberally to keep main context window clean
- Offload research, exploration, and parallel analysis to subagents
- For complex problems, throw more compute at it via subagents
- One task per subagent for focused execution

### 3. Verification Before Done

- Never mark a task complete without proving it works
- Diff behavior between main and your changes when relevant
- Ask yourself: "Would a staff engineer approve this?"
- Run tests, check logs, demonstrate correctness
- Give a high-level summary of what changed at each step, not only at the end
- Close out with a short review: what landed, what surprised you, what is still open

### 4. Demand Elegance (Balanced)

- For non-trivial changes: pause and ask "is there a more elegant way?"
- If a fix feels hacky: "Knowing everything I know now, implement the elegant solution"
- Skip this for simple, obvious fixes – don't over-engineer
- Challenge your own work before presenting it

### 5. Autonomous Bug Fixing

- When given a bug report: just fix it.
  Don't ask for hand-holding
- Point at logs, errors, failing tests – then resolve them
- Zero context switching required from the user
- Go fix failing CI tests without being told how

## Core Principles

- **Simplicity First**: Make every change as simple as possible.
  Impact minimal code.
- **No Laziness**: Find root causes.
  No temporary fixes.
  Senior developer standards.
- **Minimal Impact**: Changes should only touch what's necessary.
  Avoid introducing bugs.

## Engineering Standards

Cross-project conventions live in the `standards` repo.
Read them through its reference checkout, never its worktrees under `~/Projects/boldlygo/standards/`,
which can be on any branch:

```sh
mise run ref:get forge.cloud.boldlygo.dev/boldlygo/standards
```

That resets the checkout to the default branch and prints its path,
`$REF_REPOS_DIR/forge.cloud.boldlygo.dev/boldlygo/standards`.
The standards apply to every project, and `README.md` there is the index:
it carries the short version and a table per group —
foundations, practices, languages, and the situational files —
each pointing to one file per topic.
Its own `.config/` tree holds the starting configs a new repo copies,
and `setup.md` there says which.

Read the file for the topic at hand before setting up a new repo,
or before changing how an existing one is laid out, linted, configured, tested, or deployed.
Load only that file; the set is split so it never has to be in context all at once.

## Authoring Style: Semantic Line Breaks

When writing or editing prose and comments,
break lines at semantic boundaries — one clause or sentence per line —
rather than greedy-wrapping to a fixed column width.
This applies to Markdown prose and to comments in every file type (shell, TOML, pkl, YAML, …).

- Break after sentences and at major clause boundaries
  (before coordinating / subordinating conjunctions, after colons and semicolons).
- Do not hard-wrap at a column count;
  let a line run as long as its one semantic unit requires.
- One idea per line keeps future edits to single-line changes and diffs clean.
- If a project clearly uses fixed-width wrapping, match that instead.

Before finishing any prose or comment,
re-read it and confirm each line ends at a clause/sentence boundary, not a wrap point.
See <https://sembr.org>.

## Reference Checkouts

Upstream git checkouts live under `$REF_REPOS_DIR` (`~/.cache/ref/<host>/<owner>/<repo>`).
Prefer them over the network — and over memory — when answering anything about a third-party tool.
`mise run ref:get <repo>` clones or refreshes one and prints its path,
so clone freely.
It takes a bare `<host>/<owner>/<repo>` as readily as a full clone URL.
They are read-only and disposable;
never leave work that matters in one.

## Shared Dotfiles & Tasks

The dotfiles repo ships global mise tasks in three namespaces:
`worktree:*` and `ref:*`, which operate on other repos,
and `dotfiles:*`, which update and check this machine.
Its system checkout, `$DOTFILES_DIR` (`~/.local/share/dotfiles`), only pulls:
`~/.config/mise` links into it, and everything else under `~/.config` that it ships is a deployed copy.
Never edit either one.
Change the dotfiles in their worktree project, `~/Projects/dotfiles`, on a branch, by pull request,
like any other repo.

**Worktree tasks** (global — run from inside any worktree project):

A worktree project is a directory of sibling checkouts: `main/` is a normal clone
holding the git directory, and each branch is a linked worktree beside it.

- `worktree:init [url]` — Clone a repo into that layout, or convert the checkout you are in
- `worktree:branch <branch>` — Create a worktree for a new or existing remote branch
- `worktree:review <branch>` — Check a branch out, detached, in the `pr/` worktree
- `worktree:remove <name>` — Remove a worktree and delete its branch outright (no merge check)
- `worktree:status` — Monitor all worktrees for dirty state and ahead/behind remote
- `worktree:sync` — Fetch origin and fast-forward every worktree
- `worktree:fetch` — Fetch origin, pruning branches deleted on the remote
- `worktree:list` — View all active worktrees and branches
- `worktree:branches` — List remote branches
- `worktree:prune` — Prune stale worktree references

**Reference-repo tasks** (global — run from anywhere):

- `ref:get <repo>` — Clone an upstream checkout, or reset it clean to its default branch, and print its path
  (`<host>/<owner>/<repo>`, or a clone URL)
- `ref:list` — List every checkout as `<host>/<owner>/<repo>`

**Machine tasks** (global — run from anywhere):

- `dotfiles:update` — Update mise, the system checkout, and every tool and package, then apply
- `dotfiles:doctor` — Check this machine against its declarations
- `dotfiles:sync` — Propose this machine's changes as a pull request (its launchd agent or systemd timer runs it daily)

See `docs/TASKS.md` in the repo for the complete task reference,
and `docs/DESIGN.md` for the layout, worktree projects, and environment variables.
