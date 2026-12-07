# macOS preferences

What each declared macOS preference controls.
The values themselves live only in the TOML,
in `[bootstrap.settings.macos.defaults]`:
`global/config.macos.toml` for every Mac,
and `global/config.<machine>.toml` for one machine.
This page names no values,
so the sync agent can capture a changed value with `mise config set`
without leaving a note here that no longer matches.

A new key gets a row here in the same pull request that declares it.
Settings with no `defaults write` equivalent are in [macos-manual.md](macos-manual.md).

## Every Mac

`global/config.macos.toml`.

### `com.apple.dock`

| Key                      | Controls                                     | Values                    | Reference                                                                     |
| ------------------------ | -------------------------------------------- | ------------------------- | ----------------------------------------------------------------------------- |
| `orientation`            | The screen edge the Dock sits on             | `bottom`, `left`, `right` | [macos-defaults](https://macos-defaults.com/dock/orientation.html)            |
| `tilesize`               | The size of Dock icons                       | pixels                    | [macos-defaults](https://macos-defaults.com/dock/tilesize.html)               |
| `autohide`               | Hiding the Dock until the pointer reaches it | boolean; toggle with ⌥⌘D  | [macos-defaults](https://macos-defaults.com/dock/autohide.html)               |
| `autohide-time-modifier` | How long the Dock takes to open and close    | seconds; `0` is instant   | [macos-defaults](https://macos-defaults.com/dock/autohide-time-modifier.html) |
| `autohide-delay`         | The pause before a hidden Dock opens         | seconds; `0` is none      | [macos-defaults](https://macos-defaults.com/dock/autohide-delay.html)         |

### `com.apple.finder`

| Key                               | Controls                            | Values                                                  | Reference                                                                                 |
| --------------------------------- | ----------------------------------- | ------------------------------------------------------- | ----------------------------------------------------------------------------------------- |
| `FXPreferredViewStyle`            | The default view of a Finder window | `clmv` column, `icnv` icon, `Nlsv` list, `Flwv` gallery | [macos-defaults](https://macos-defaults.com/finder/fxpreferredviewstyle.html)             |
| `ShowExternalHardDrivesOnDesktop` | External drives on the desktop      | boolean                                                 | [macos-defaults](https://macos-defaults.com/desktop/showexternalharddrivesondesktop.html) |
| `ShowHardDrivesOnDesktop`         | Internal drives on the desktop      | boolean                                                 | [macos-defaults](https://macos-defaults.com/desktop/showharddrivesondesktop.html)         |
| `ShowRemovableMediaOnDesktop`     | Removable media on the desktop      | boolean                                                 | [macos-defaults](https://macos-defaults.com/desktop/showremovablemediaondesktop.html)     |

### `NSGlobalDomain`

| Key                                    | Controls                                         | Values  | Reference                                                                                        |
| -------------------------------------- | ------------------------------------------------ | ------- | ------------------------------------------------------------------------------------------------ |
| `AppleMiniaturizeOnDoubleClick`        | Double-clicking a title bar minimizes the window | boolean |                                                                                                  |
| `NSAutomaticPeriodSubstitutionEnabled` | Typing two spaces inserts a period               | boolean | [macos-defaults](https://macos-defaults.com/keyboard/applekeyboardaddperiodwithdoublespace.html) |
| `com.apple.springing.delay`            | The spring-loading delay for folders             | seconds |                                                                                                  |
| `com.apple.keyboard.fnState`           | F1–F12 act as standard function keys             | boolean | [macos-defaults](https://macos-defaults.com/keyboard/applekeyboardfnstate.html)                  |

## caladan

`global/config.caladan.toml`.

### `io.tailscale.ipn.macsys`

| Key            | Controls                                      | Values  |
| -------------- | --------------------------------------------- | ------- |
| `HideDockIcon` | Hiding the Tailscale menu-bar app's Dock icon | boolean |

### `NSGlobalDomain`

| Key                          | Controls                                    | Values                                     |
| ---------------------------- | ------------------------------------------- | ------------------------------------------ |
| `AppleICUForce24HourTime`    | 24-hour time, system-wide                   | boolean                                    |
| `AppleShowScrollBars`        | When scroll bars show                       | `Automatic`, `WhenScrolling`, `Always`     |
| `NSTableViewDefaultSizeMode` | The size of Finder sidebar icons            | `1` small, `2` medium, `3` large           |

### `com.apple.menuextra.clock`

| Key                   | Controls                                    | Values  |
| --------------------- | ------------------------------------------- | ------- |
| `ShowDate`            | The date in the menu-bar clock              | boolean |
| `ShowDayOfWeek`       | The day of the week in the menu-bar clock   | boolean |
| `IsAnalog`            | An analog menu-bar clock instead of digital | boolean |
| `FlashDateSeparators` | Flashing the time separators each second    | boolean |
| `ShowSeconds`         | Seconds in the menu-bar clock               | boolean |

### `com.apple.Passwords`

| Key                  | Controls                         | Values  |
| -------------------- | -------------------------------- | ------- |
| `EnableMenuBarExtra` | The Passwords menu-bar item      | boolean |

### `com.apple.Safari.SandboxBroker`

| Key               | Controls                    | Values  |
| ----------------- | --------------------------- | ------- |
| `ShowDevelopMenu` | Safari's Develop menu       | boolean |

### `com.apple.assistant.support`

| Key                                  | Controls                    | Values                      |
| ------------------------------------ | --------------------------- | --------------------------- |
| `Search Queries Data Sharing Status` | "Help Apple Improve Search" | `1` opted in, `2` opted out |
