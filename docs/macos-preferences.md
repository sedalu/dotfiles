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

### `com.superlogical.rex`

Rex, the terminal.
The keys are undocumented upstream;
each row is read from the key's name and the Settings window, and the value lists name only what has been seen.
Rex runs every terminal on the Mac, so `macos-defaults finish` never restarts it:
quit and reopen it to pick up a change it does not apply live.

| Key                                         | Controls                                             | Values                                                                                          | Reference |
| ------------------------------------------- | ---------------------------------------------------- | ----------------------------------------------------------------------------------------------- | --------- |
| `Workspace.appIcon`                         | The app icon                                         | `shell`, …                                                                                      |           |
| `Workspace.interfaceStyle`                  | How the window chrome takes its colors               | `blendTheme`, …                                                                                 |           |
| `Workspace.lightThemeID`                    | The terminal theme in light mode                     | a theme ID, such as `merino-light`                                                              |           |
| `Workspace.darkThemeID`                     | The terminal theme in dark mode                      | a theme ID, such as `merino-dark`                                                               |           |
| `Workspace.tabStyle`                        | Tabs laid out in a row or a column                   | `vertical`, …                                                                                   |           |
| `Workspace.tabBarEdge`                      | The window edge the tab bar sits on                  | `bottom`, …                                                                                     |           |
| `Workspace.tabIconTintMode`                 | Tinting tab icons                                    | `off`, …                                                                                        |           |
| `Workspace.shellIconTheme`                  | The icon set for shells in tabs                      | `default`, …                                                                                    |           |
| `Workspace.sidebarPosition`                 | The window edge the sidebar sits on                  | `left`, `right`                                                                                 |           |
| `Workspace.sidebarShowsActivity`            | Program activity in the sidebar                      | boolean                                                                                         |           |
| `Workspace.activityGrouping`                | How program activity is grouped                      | `priority`, …                                                                                   |           |
| `Workspace.notificationPosition`            | The window corner Rex notifications appear in        | `bottom-right`, …                                                                               |           |
| `Workspace.terminalFontName`                | The terminal font                                    | a font name                                                                                     |           |
| `Workspace.terminalFontPointSize`           | The terminal font size                               | points                                                                                          |           |
| `Workspace.terminalFontSmoothing`           | Font smoothing in the terminal                       | boolean                                                                                         |           |
| `Workspace.terminalCursorStyle`             | The terminal cursor's shape                          | `block`, …                                                                                      |           |
| `Workspace.cursorShadersEnabled`            | Animated shaders on the cursor                       | boolean                                                                                         |           |
| `Workspace.terminalSelectionRoundedCorners` | Rounded corners on a text selection                  | boolean                                                                                         |           |
| `Workspace.terminalUseThemePalette`         | The theme's palette in place of the ANSI colors' own | boolean; unsure of the exact effect                                                             |           |
| `Workspace.terminalUsesDisplayP3`           | Rendering colors in Display P3 rather than sRGB      | boolean                                                                                         |           |
| `Workspace.sshAgentChoice`                  | The SSH agent sessions use                           | `system`, …                                                                                     |           |
| `rex.agents.names-sessions`                 | Agents running in Rex name their session             | boolean; mirrored by `--feature-session-naming` in the Claude hook in `~/.claude/settings.json` |           |
| `rex.server.tailnet-enabled`                | The Rex server listening on the tailnet              | boolean                                                                                         |           |
| `rex.server.automatic-restart-enabled`      | Restarting the Rex server when it exits              | boolean                                                                                         |           |
| `rex.server.web-client-origin-patterns`     | Web origins allowed to connect to the Rex server     | array of origin patterns; empty is none                                                         |           |
| `SUEnableAutomaticChecks`                   | Checking for Rex updates (Sparkle)                   | boolean                                                                                         |           |
| `SUAutomaticallyUpdate`                     | Installing Rex updates without asking (Sparkle)      | boolean                                                                                         |           |

## caladan

`global/config.caladan.toml`.

### `io.tailscale.ipn.macsys`

| Key            | Controls                                      | Values  |
| -------------- | --------------------------------------------- | ------- |
| `HideDockIcon` | Hiding the Tailscale menu-bar app's Dock icon | boolean |

### `NSGlobalDomain`

| Key                          | Controls                         | Values                                 |
| ---------------------------- | -------------------------------- | -------------------------------------- |
| `AppleICUForce24HourTime`    | 24-hour time, system-wide        | boolean                                |
| `AppleShowScrollBars`        | When scroll bars show            | `Automatic`, `WhenScrolling`, `Always` |
| `NSTableViewDefaultSizeMode` | The size of Finder sidebar icons | `1` small, `2` medium, `3` large       |

### `com.apple.menuextra.clock`

| Key                   | Controls                                    | Values  |
| --------------------- | ------------------------------------------- | ------- |
| `ShowDate`            | The date in the menu-bar clock              | boolean |
| `ShowDayOfWeek`       | The day of the week in the menu-bar clock   | boolean |
| `IsAnalog`            | An analog menu-bar clock instead of digital | boolean |
| `FlashDateSeparators` | Flashing the time separators each second    | boolean |
| `ShowSeconds`         | Seconds in the menu-bar clock               | boolean |

### `com.apple.Passwords`

| Key                  | Controls                    | Values  |
| -------------------- | --------------------------- | ------- |
| `EnableMenuBarExtra` | The Passwords menu-bar item | boolean |

### `com.apple.Safari.SandboxBroker`

| Key               | Controls              | Values  |
| ----------------- | --------------------- | ------- |
| `ShowDevelopMenu` | Safari's Develop menu | boolean |

### `com.apple.assistant.support`

| Key                                  | Controls                    | Values                      |
| ------------------------------------ | --------------------------- | --------------------------- |
| `Search Queries Data Sharing Status` | "Help Apple Improve Search" | `1` opted in, `2` opted out |
