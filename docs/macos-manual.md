# macOS manual configuration

Settings that have no `defaults write` equivalent
and must be applied by hand.

For comparison, the automatable layers are:

- **Preferences** — `defaults write` values,
  in `[bootstrap.settings.macos]`
  (`global/config.macos.toml` plus per-machine `global/config.<machine>.toml`),
  written by the defaults step of `mise bootstrap`.
- **Reset catalog** — keys tracked at their macOS default (`defaults delete`),
  in `global/conf.d/macos/reset.sh`,
  deleted by the `post-defaults` hook.

## Finding a setting's key

SetShot (TidBITS), installed by `config.macos.toml` as a `macos-app` entry,
snapshots the Mac's settings and compares two snapshots.
Take a snapshot, change the setting in System Settings, and take another:
the comparison names each changed setting,
with its domain and key, its old and new values, and where it lives in System Settings.
Record a `defaults` change in `[bootstrap.settings.macos]`;
anything else goes in this file.
SetShot only reads settings, and it does not track non-Apple apps.

## Every Mac

### App Store apps and Spotlight

mise's `mas:` entries read the installed apps from `mas list`,
which asks Spotlight.
If Spotlight's index is broken, `mas list` prints nothing
and the packages step fails.
Rebuild the index with `sudo mdutil -E /System/Volumes/Data /`,
and run the bootstrap again once `mas list` shows the installed apps.

## caladan

### Tips

Suppress Tips notifications entirely via `launchctl` (not `defaults`):

```sh
launchctl disable gui/501/com.apple.tipsd
launchctl bootout gui/501/com.apple.tipsd
```

This needs to run after login —
consider a launch agent or post-install script.

### Mail

Per-account settings stored in Mail's sandboxed container;
no `defaults` equivalent exists.

Configure in **Mail.app → Settings → Accounts → [account] → Mailbox Behaviors**:

- Erase junk messages: after one week
- Erase deleted messages: after one month

And in **Mail.app → Settings → Junk Mail**:

- Enable junk mail filtering: ON
- Move junk mail to the Junk mailbox

### Spotlight

Set manually via **System Settings → Spotlight → Search Results**.
Being an array is no longer the obstacle —
mise converts those recursively since 2026.9.3.
What blocks it is that the live state contradicts the capture below,
so the key that actually changes has not been identified yet.

Disabled categories (all others enabled):

- System.menuItems (Menu Items)

Full category list at time of capture:
`com.apple.AppStore`, `com.apple.iBooksX`, `com.apple.calculator`,
`com.apple.iCal`, `com.apple.AddressBook`, `com.apple.Dictionary`,
`com.apple.games`, `com.apple.mail`, `com.apple.MobileSMS`, `com.apple.Notes`,
`com.apple.iWork.Numbers`, `com.apple.mobilephone`, `com.apple.Photos`,
`com.apple.podcasts`, `com.apple.reminders`, `com.apple.Safari`,
`com.apple.shortcuts`, `com.apple.systempreferences`, `com.apple.tips`,
`com.apple.VoiceMemos`, `System.menuItems`.

### Dock

`persistent-apps` carries opaque bookmark blobs and tile GUIDs.
The array itself mise could express;
the binary plist data inside it has no TOML type,
so there is no `defaults write` form that round-trips —
arrange the Dock by hand.

Pinned apps, left to right:

Safari, Messages, Mail, cmux, FaceTime, Phone, Calendar, Contacts,
Reminders, Notes, TV, Music, Numbers, Games, App Store,
iPhone Mirroring, System Settings.

cmux is pinned from `/Applications/cmux.app`,
where its `brew-cask:cmux` entry installs it.

## tauceti

### Remote Login

caladan logs in over SSH to help without a screen,
and mise cannot turn sshd on.
In System Settings > General > Sharing, turn on Remote Login,
and under its ⓘ allow access for the admin account only.
The `remote-login` doctor check fails until sshd accepts connections.

An SSH session cannot read the login keychain,
so a step that needs it, such as `fnox set`, unlocks it first, in the same session:
`ssh -t <account>@tauceti 'security unlock-keychain && zsh -lc "fnox set --profile forge FORGEJO_TOKEN"'`.

### Homelab watchdog

The homelab's dead-man's switch mails through iCloud with an app-specific password of its own,
so it can be revoked apart from the homelab's Alertmanager.
At [account.apple.com](https://account.apple.com), under Sign-In and Security > App-Specific Passwords,
make one named `tauceti`.
Then put it in tauceti's System keychain,
with the account's iCloud Mail address, the one iCloud takes as the login, as the item's account.
Run this in bash, in a terminal on tauceti's desktop or in a Rex session there:
over SSH, macOS refuses to add an item to the System keychain,
and zsh's `read` takes its prompt another way.

```sh
read -r -p "iCloud Mail address: " a; read -r -s -p "tauceti password: " p; echo
printf 'add-generic-password -s homelab-watchdog -a "%s" -T /usr/bin/security -w "%s" /Library/Keychains/System.keychain\n' "$a" "$p" | sudo security -i; unset a p
```

`security -i` reads the command from its input,
so neither the address nor the password is on a command line,
and it can name the System keychain:
as arguments, `-w` without a value must come last to prompt, where the keychain must come too,
and without a keychain, `sudo security` adds to the login keychain of the user who ran it.
`-T /usr/bin/security` lets the daemon read it without a prompt.
The `homelab-watchdog` doctor check fails until the item is there.

### Family accounts

Each family member has a standard account,
created in System Settings > Users & Groups.
Nothing deploys into their homes;
they see the shared apps and the machine-wide settings.
