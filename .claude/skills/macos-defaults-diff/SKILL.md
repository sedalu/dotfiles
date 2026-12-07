---
name: macos-defaults-diff
description: Capture before/after snapshots of every macOS setting, diff them to discover what changed after making changes in System Settings or any app, and interactively track meaningful changes into the dotfiles settings files. Use this skill whenever the user wants to capture, track, record, or save macOS system preference changes, settings changes, or defaults changes to their dotfiles. Also trigger when the user wants to snapshot their macOS state before making changes, or when they say things like "capture settings changes", "snapshot defaults", "track what I just changed in System Settings", or "add this to my dotfiles".
---

<!-- A skill opens with frontmatter, never a heading. -->
<!-- rumdl-disable-file MD041 -->

## Context

`macos-snapshot` captures every setting with SetShot (installed by `config.macos.toml`),
one `<domain> :: <key> = <value>` line each:
Apple's preferences, `-currentHost` and container ones included,
plus pmset, firewall, and login items,
and the other apps' preferences in `~/Library/Preferences`, which SetShot itself skips.
`macos-snapshot-diff` diffs two of them through SetShot's filter,
drops what SetShot's knowledge base (its bundled `settings-kb.json`) flags as noise,
and labels each remaining change with the knowledge base's description and System Settings location.

### Where a captured setting goes

The dotfiles track macOS settings in three layers.
Pick the layer by what *kind* of value it is, not by which file looks closest.

| Layer         | Holds                                                | Location                                                                                                           |
| ------------- | ---------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| Preferences   | Any value `defaults write` can set                   | `[bootstrap.settings.macos.defaults]` in `global/config.macos.toml`; per-machine in `global/config.<machine>.toml` |
| Reset-catalog | Keys kept at their macOS default (`defaults delete`) | `global/conf.d/macos/reset.sh`                                                                                     |
| Manual        | Anything with no `defaults write` form               | `docs/macos-manual.md`                                                                                             |

Applied by `mise bootstrap`, checked by `mise run dotfiles:doctor`.

Two rules that override the obvious guess:

- **`global/conf.d/macos/reset.sh` is generated.** `mise run generate:macos` syncs it from macos-defaults.com.
  Never hand-add a `defaults write` line to it — a capture belongs in `[bootstrap.settings.macos.defaults]` instead.
- **`global/conf.d/macos/reset.<machine>.sh` does not exist.**
  Machine-specific values are TOML, in `global/config.<machine>.toml` (`caladan` on this machine),
  unioned with the base config through the machine layer that `miserc.local.toml` selects.

A `-currentHost` key, or one value inside a dictionary,
is a `[[bootstrap.settings.macos.defaults_entries]]` entry in the same file,
with `host = "current"` or `path = [...]`:
`[bootstrap.settings.macos.defaults]` can address neither.
Binary plist blobs (the Dock's `persistent-apps`)
and settings applied by something other than `defaults`
(pmset, the firewall, login items, a System Settings pane with no backing key)
go in `docs/macos-manual.md` as prose — see the Spotlight and Dock entries there for the house style.

## Workflow

Follow these steps in sequence.
The key interaction point is pausing after the before snapshot
so the user can actually make their changes before you capture the after snapshot.

### Step 1: Before Snapshot

Run:

```bash
macos-snapshot
```

It takes a few seconds.
Save the output path.
Tell the user the path and ask them to make their changes:

> "Before snapshot captured at `<path>`.
> Make your changes in System Settings or any app, then let me know when you're done."

**Stop here and wait for the user to confirm they've made their changes.**
Do not proceed to the next step.

### Step 2: After Snapshot

Once the user confirms, immediately run:

```bash
macos-snapshot
```

Save this path as `AFTER`.

### Step 3: Labeled Diff

Run:

```bash
macos-snapshot-diff <BEFORE> <AFTER>
```

It prints the changes grouped by domain, a `-currentHost` domain marked as such,
each with the knowledge base's description and System Settings location,
and a value's name beside it where the knowledge base has one:

```text
com.apple.dock
  CHANGED  tilesize  48 → 36
           Size of icons in the Dock in points
           System Settings → Desktop & Dock → Size

dev.example.app
  ADDED    SomeKey  1
           (not in the SetShot knowledge base)

12 change(s) the SetShot knowledge base flags as noise were dropped.
```

If only the last line is printed, tell the user no meaningful settings changes were detected.

### Step 4: Analysis Pass

Present the changes as the script groups them.
If there are more than 10, present one domain at a time.

A change outside the knowledge base is unexplained, not necessarily meaningful.
Flag it as likely noise (suggest skip, but let the user decide) when it looks like churn:
a key containing `Count`, `Recent`, `Cache`, `Index`, `Sequence`, `Token`, or `Nonce`,
a timestamp or UUID value, an encoded blob, or window geometry.
Say when you are unsure what an unrecognized key does, rather than guess.

### Step 5: Track / Skip Prompts

For each domain's changes, ask the user to choose one of:

1. **Track globally** → `[bootstrap.settings.macos.defaults]` in `global/config.macos.toml`
2. **Track as machine-specific** → `[bootstrap.settings.macos.defaults]` in `global/config.<machine>.toml`
3. **Skip** → don't record

For a setting `defaults` cannot write — a binary blob, or a domain that is not a plist (pmset, `Firewall`, `BTM`) —
there is no global/machine choice to offer: it is document-in-`macos-manual.md` or skip.
Say so rather than presenting those options.

Batch the prompt per domain to avoid asking one-by-one when a domain has multiple related changes.
Example: "For `com.apple.dock` (tilesize + autohide-delay) — track globally, machine-specific, or skip?"

If the user wants to track some keys from a domain but not others, handle them individually.

### Step 6: Write Confirmed Changes

**1. Get the type:**

```bash
defaults read-type <domain> <key>
```

Map the output to a TOML value:

- `Type is string` → quoted string
- `Type is boolean` → `true` / `false`
- `Type is integer` → bare integer
- `Type is float` → decimal with an explicit `.0` if whole
- `Type is array` → TOML array; `Type is dictionary` → a TOML table, or a `path` entry for one value inside it
- binary data → not a preference; document in `docs/macos-manual.md`

A `-currentHost` key takes `-currentHost` here: `defaults -currentHost read-type <domain> <key>`.

**2. Insert into the target config:**

Find the `[bootstrap.settings.macos.defaults."<domain>"]` table in the chosen file,
or add one at the end of the existing `[bootstrap.settings.macos.defaults…]` block if the domain is new.
Quote the domain in the table header (`NSGlobalDomain` is the one bare exception, matching the existing entries).
Quote the key too when it contains a dot.

```toml
[bootstrap.settings.macos.defaults."com.apple.dock"]
tilesize = 36
```

A `-currentHost` key, or one value inside a dictionary, is an entry instead:

```toml
[[bootstrap.settings.macos.defaults_entries]]
domain = "com.apple.controlcenter"
key = "Spotlight"
host = "current"
value = 8
```

Put no comment on the key:
the sync agent rewrites a captured value with `mise config set`, which drops a key's comments.
Instead, add a row for the key to its domain's table in `docs/macos-preferences.md`,
under the heading for the file that declares it:
what the setting controls and the values it takes, from the diff's description and value names,
and the macos-defaults.com URL when the key is catalogued there.
Name no current value there, so a captured change never leaves the row stale.
If you're unsure what it does, say so in the row rather than guess.
No inline tables.

**3. Check the restart target:**

If the domain is new and its app needs a restart to pick the change up,
add a `"domain:App Name"` entry to `killall_targets` in `global/conf.d/macos/reset.sh`.
That array is hand-maintained even though the rest of the file is generated.

**4. For manual entries**, append a `###` section under the machine heading in `docs/macos-manual.md`
stating what the setting is, why it can't be automated, and the intended value.

**After writing all changes**, verify with:

```bash
mise run dotfiles:doctor
```

then summarize what was added to which file so the user can review the diff before committing.
