# OmaIsland

A Dynamic Island style pill for the Omarchy shell. It floats just below the
top edge, idles as a small capsule showing the clock, the playing track's
pulse and title, and the active status glyphs, and expands on hover or click. When idle it tucks itself up into the edge (3px sliver) so it stays out
of the way; it slides back down on its own for takeovers, an empty desktop,
a fresh screenshot, media and a hovering cursor.

![OmaIsland expanded, showing the clock, date and status glyphs](preview.png)

![The controls card with the volume sliders and the tray apps row](preview-controls.png)

The pill ships as an opaque black pill. **Liquid Glass** is an opt-in look that
turns the pill, controls and menus into translucent glass at 30% opacity — see
[Liquid Glass](#liquid-glass-opt-in) for screenshots and how to turn it on.

> **A maintained fork, published as OmaIsland.** Island was created by
> **Ezz El Dine Ayman ([@Fantomas175](https://github.com/Fantomas175))** — all
> credit for the original plugin and its design is theirs. This fork is
> maintained by **Kushal Meghani
> ([@KushalMeghani1644](https://github.com/KushalMeghani1644))** and carries
> the project forward with fixes and new features; see
> [the upstream repo](https://github.com/Fantomas175/omarchy-island-plugin)
> for the original. The live-lyrics page additionally borrows LRC parsing and
> candidate-scoring logic from the
> [crmne.lyrics](https://github.com/crmne/lyrics) plugin (MIT, © Carmine
> Paolino). Both are MIT-licensed; OmaIsland stays MIT.

## What this fork changes

- The notch became a floating pill with battery, Wi-Fi and Bluetooth quick
  controls. The idle pill keeps its clock, media pulse/title and status glyphs,
  but no longer shows the battery, Wi-Fi or Bluetooth icons; hovering opens the
  card, whose top-right shortcuts lead to the hidden per-service menus. While a
  track plays, a compact clock and date sit under those shortcuts so the card
  still shows the time; the seek bar uses the player's full track length.
- Clicking the battery, Wi-Fi or Bluetooth icon opens its own menu inside the
  Island, built from Omarchy's own live services: battery percentage, health,
  24-hour history and power profiles; nearby/saved Wi-Fi networks with a radio
  switch; paired and discovered Bluetooth devices with a radio switch and
  on-demand scanning. Wi-Fi and Bluetooth rows scroll, and right-clicking a row
  (or its trailing dots) opens connect/disconnect, forget, trust and settings
  actions. These menus are not part of the page carousel.
- Clipboard history has its own hidden menu inside the pill, with search over
  every entry, previews for text, images and file lists, and paste, copy, open,
  delete and clear actions. Omarchy's stock `SUPER + CTRL + V` shortcut opens
  this pill menu instead of the stock overlay; `menu clipboard` is also
  available over IPC. See [Clipboard history](#clipboard-history).
- A System monitor menu shows live CPU, RAM, temperature, load, open apps and
  every process, with search, sorting, an Apps-only filter, pause/resume
  refresh and confirmed Terminate / Force kill actions. The second card has a
  System monitor chip and a live TEMP tile; its CPU, RAM, TEMP and NET tiles
  open the menu with the existing fold animation. See
  [System monitor](#system-monitor).
- A Storage menu inside the third (System) card's `⋯` overflow shows mounted
  filesystems, capacity and usage, inode usage, swap and read-only/removable
  flags, with an overall summary and warnings as disks fill. Open it from the
  Storage row in `⋯`, or over IPC with `menu storage`. See
  [Storage](#storage).
- Notifications are handled inside the pill by a full `NotificationServer`
  replacement: incoming alerts expand the pill with the app icon, title, body
  and required action buttons; replacement updates refresh the same card; and
  dismissing or letting one expire only affects that alert. A notification
  history menu keeps grouped app/service stacks with search, action buttons,
  Do Not Disturb, delete and clear confirmation. See
  [Notifications](#notifications).
- Liquid Glass: an optional translucent glass appearance for the pill, its
  controls, chips and dark menus. Off by default — new installs get an opaque
  black pill at 100% opacity; enabling Liquid Glass switches to glass at a
  fixed 30% opacity.
- Auto-hide: the pill tucks into the top edge when idle and comes back for
  takeovers, the empty desktop, screenshots, media and hover.
- Plugging in the charger plays an arrival: a level-coloured ring fills around a
  battery glyph, a bolt pops in, and the percentage sits outside the circle next
  to the charging state and time to full. The colour tracks the level (green
  above 70%, yellow down to 30%, red below). Unplugging gets a quieter
  "On battery" flash in the same style.
- Live lyrics: an optional fourth card, off by default and enabled with
  `"lyrics": true`. When enabled it is synced to the track and looked up on
  LRCLIB; with no setting, no lyrics request is made. The line being sung lights
  up word by word, and the card keeps time with players that do not expose a
  position (or update it only every few seconds).
- System tray apps get a row of icons on the controls card: left-click for the
  app's primary action, middle-click for its secondary action, and right-click
  for the app's own menu inside the Island.
- The controls card also mirrors the bar's widgets. Third-party plugins that
  live on the bar get a chip that opens the same panel or popup the bar widget
  opens, so replacing the bar does not strand them; the stock weather,
  world-clock and Shure MV7+ widgets get one too. Weather, the world clock and
  AI usage are also drawn natively inside the Island, so their chips and footer
  buttons open in-island menus instead of another window.
- A full launcher in the pill: Super+Space turns the Island into a search
  field for applications, Omarchy commands, files and folders, and the web.
  Results are keyboard-navigable (arrows, Tab, Enter, Escape) and launch apps,
  open paths in the default app, or open addresses and searches in the default
  browser.
- Destructive actions ask first in a shared confirmation card: shutdown,
  reboot, BIOS/firmware reboot, logout, suspend, hibernate, factory reset and
  snapshot restore from the launcher; deleting a single clipboard entry and
  clearing clipboard history; and the terminal header Kill button. Escape or
  Cancel returns to the surface behind the prompt.
- Two-finger horizontal swipes and horizontal wheel scroll turn pages.
- The pill no longer tucks away while you are using it: panels opened from
  the controls card hold it down, the hover zone extends past the bottom
  edge of the card, and losing the hover gets a 700ms grace before the tuck
  (page switches shrink the card under a parked cursor; the old 250ms folded
  it before the cursor could follow). While the card is open it also checks
  the real pointer position, so a layer-shell hover that goes stale after a
  click or a menu still folds on hover-out.

## Liquid Glass (opt-in)

OmaIsland defaults to a **100% opaque black pill**. The glass shaders stay off,
so the pill, buttons, chips and menus use the classic flat dark style. The
capsule sliders keep their blue rail and white thumb in both modes, and the
thumb previews the Liquid Glass head when grabbed. The Wi-Fi and Bluetooth
header switches are shared in both modes too: off is a dark rail with an accent
rim and a white knob on the left, on is the same blue fill with the white knob
on the right. Pressing either switch turns the white knob into glass; releasing
slides that glass head across the rail, then fires the radio toggle, and the
knob settles back to white at the new side once the radio state updates (or
returns to the original side if the toggle times out).

Liquid Glass is an explicit opt-in. When enabled, the pill body becomes
translucent glass with background blur and a refractive rim, and its controls,
chips, battery pill and dark menus pick up the same glass treatment. Body
opacity is fixed at **30%** in this mode; the Opacity slider is locked and dims
to show `30%`.

### Enable Liquid Glass in the pill

1. Hover the pill to expand it.
2. Switch to the **System** card — the card with the CPU, RAM, TEMP and NET
   tiles (use the bottom tab bar, swipe, or scroll horizontally).
3. Click the **Liquid Glass** row, or its switch, at the bottom of the card. It
   changes from `Off · opaque black` to `On · 30% opacity` and the pill becomes
   glass immediately. Press and hold the switch to preview: its white thumb
   turns into glass while held, before Liquid Glass is even enabled.

Click the same switch again to turn Liquid Glass off: it returns to the opaque
black pill at 100% opacity. Turning it on writes `"liquidGlass": true` with
`"opacity": 0.3`; turning it off writes `"liquidGlass": false` with
`"opacity": 1`.

### Enable Liquid Glass from config or IPC

Add `"liquidGlass": true` and `"opacity": 0.3` to the plugin's entry in
`~/.config/omarchy/shell.json`; the running pill follows the edit without a
restart. Or use the IPC route:

```sh
omarchy-shell io.github.kushalmeghani1644.island liquidGlass on
omarchy-shell io.github.kushalmeghani1644.island liquidGlass off
omarchy-shell io.github.kushalmeghani1644.island liquidGlass toggle
```

To bind a key in `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + G", "Toggle Island Liquid Glass", "omarchy-shell io.github.kushalmeghani1644.island liquidGlass toggle")
```

While Liquid Glass is on, the launcher opens as a glass search panel with
glass result rows, and the quick terminal switches to a dark translucent glass
body while keeping terminal text readable.

## Quick terminal

A keyboard-driven `terminal` IPC command morphs the pill into a persistent,
black, pill-styled terminal. A Bun sidecar attaches a real **PTY** to your shell
and uses `@xterm/headless` terminal emulation; ANSI / 256-color / true-color,
bold, dim, italic, underline, inverse, strikethrough, Unicode widths, scrollback,
alternate-screen/full-screen applications, and interactive input all work.

Rendering is built for typing speed: the sidecar diffs the screen, sends only
changed rows as compact rich-text runs plus background runs, and the pill draws
one `Text.RichText` line per terminal row instead of a delegate per cell. A key's
echo normally arrives in a single, sub-frame update. Output continues while
hidden; hiding does not kill.

### Your shell

The session uses `$SHELL`, falling back to `/bin/bash`. It starts in
`OMAISLAND_TERMINAL_CWD`, or your home directory. Your shell is started as an
interactive login session where applicable, so aliases, history, completion,
prompts, keybindings, shell startup files, environment and customizations are
loaded. Nothing forces `bash`, `TERM=dumb`, `NO_COLOR`, or a sanitized alias
environment. `TERM=xterm-256color`, `COLORTERM=truecolor`, `COLUMNS`, `LINES`,
`SHELL`, and `PWD` are supplied without removing existing environment.

Typical terminal commands and applications include `clear`, `echo`, `ls`,
`git`, `npm`, `vim`, `nvim`, `less`, `htop`, `ssh`, `tmux`, `claude`, `btop`,
`fzf`, and `python`. `clear` clears the terminal; `exit` ends the shell session
and closes the terminal. `Ctrl+L`, `Ctrl+C`, `Ctrl+D`, `Ctrl+Z`, `Ctrl+A`,
`Ctrl+E`, `Ctrl+U`, `Ctrl+K`, `Ctrl+W`, arrows, `Tab`, `Shift+Tab`, `Home`,
`End`, `PageUp`, `PageDown`, `Delete`, `Insert`, `F1`–`F12`, `Alt`, `Ctrl`,
and `Shift` chords are forwarded to the shell/application.

### Shortcuts inside the pill

- `Enter`: shell `Enter`
- `Ctrl+C`: interrupt current work
- `Ctrl+D`: EOF / shell exit, depending on shell state
- `Ctrl+L`: clear screen
- `Ctrl+Shift+C`: copy visible output
- `Ctrl+V` or `Ctrl+Shift+V`: paste
- `Shift+Insert`: paste
- `Ctrl+Shift+Q`: hide instantly, leaving the shell and its work running
- `Esc`: open the custom close menu
- Shell `Up` / `Down`: shell history; inside the menu, choose
- `Esc` inside the menu: stay

The bottom bar lists one-word actions for `Esc`, `Ctrl+C`, `Ctrl+Shift+C`,
`Ctrl+V`, and `Ctrl+Shift+Q`.

### `Esc` close menu

`Esc` does **not** silently kill work. A native QML card opens over the dimmed
terminal, with the shell, working directory, running command and elapsed time,
and a pill-themed list:

1. **Stay** (`s` / `Enter`) — return to the terminal.
2. **Keep running in background** (`b`) — hide the pill; shell and processes continue.
3. **Fully close (kill)** (`k`) — kill the shell and its processes, then stop the renderer.

`Up` / `Down` move, `Enter` chooses, `Esc` returns. Rows can also be clicked:
the first click selects, the second click on the highlighted row chooses. The
selected row is a flat, instant TUI-style block highlight, with no sliding
animation.

### Background sessions

A hidden session keeps working and leaves a small terminal icon in the compact
pill: dim while the shell sits at its prompt, bright and gently pulsing while a
child process is running. While background work runs, the island stays in view
instead of tucking away, so the icon is visible without hunting for it. Hover
for the command name; the same chip is on the expanded status card, and both
reopen the session on click. The sidecar polls the shell's process children only
while hidden. `exit`, shell exit, kill and `terminalKill` clear the icon.

### Hiding vs cancel vs kill

- **`terminal`**: toggle open / hide. Hiding leaves session, output and processes.
- **`terminalClose`**: hide only.
- **`terminalCancel`**: send `Ctrl+C` to interrupt current foreground work.
- **`terminalKill`**: hide, terminate the shell and every descendant process
  (including jobs in their own process groups and children that ignore
  `TERM`/`HUP`), then stop the renderer. Unrelated processes are untouched; a
  job that was already reparented away from the shell (for example a
  double-forked daemon) is no longer tracked and may survive. `exit`, shell
  exit, `kill`, `Esc → Fully close (kill)`, and `terminalKill` are explicitly
  distinct from `Esc → Keep running in background`.
- **`terminalClear`**: clear rendered output.
- **Kill button:** the trash icon in the terminal header asks for confirmation
  before sending `kill`; Escape or Cancel returns to the terminal. The
  `terminalKill` IPC command stays immediate for scripted shortcuts.
- `Esc` opens confirmation; `Esc` inside confirmation cancels.

### Clipboard writes

Terminal output cannot overwrite the desktop clipboard by default. The sidecar
consumes OSC 52 clipboard writes silently unless the plugin entry explicitly
sets `"terminalClipboardWrites": true`, and even with that opt-in it only
honours them while the terminal pane is visible, never from a hidden background
session. `Ctrl+Shift+C` and the copy button still copy visible output
explicitly.

### Bun setup

Bun is used for the sidecar; no Node.js is required.

```sh
cd quick-terminal
bun install
```

Dependencies: `@xterm/headless` and Bun. `OMAISLAND_BUN` can point
to a specific Bun executable; otherwise `bun`, `$HOME/.bun/bin/bun`, or `PATH`
is used. `OMAISLAND_TERMINAL_CWD` chooses working directory; otherwise home.

### Keyboard shortcut

Add to `~/.config/hypr/bindings.lua` and reload Hyprland:

```lua
o.bind("SUPER + ALT + T", "Quick terminal", "omarchy-shell io.github.kushalmeghani1644.island terminal")
o.bind("SUPER + ALT + SHIFT + T", "Kill quick terminal", "omarchy-shell io.github.kushalmeghani1644.island terminalKill")
```

`SUPER + ALT + T`, **not** `SUPER + CTRL + T`, which stock Omarchy reserves for
the theme menu. Other IPC routes are `terminalOpen`, `terminalClose`,
`terminalCancel`, `terminalClear`, `terminalState`. Check your existing bindings
before choosing another chord.

## Hidden menus

Hover the Island. Battery, Wi-Fi and Bluetooth shortcuts sit in the top-right
corner; Clipboard, Weather, World clock and AI usage sit in the first-card
footer. Each icon opens its own section, with one entry point per menu (the
second card's Clipboard history and System monitor chips also open their pill
menus, and the third card's `⋯` overflow opens Storage). Battery shows details
and power profiles; Wi-Fi lists nearby networks;
Bluetooth lists devices; Clipboard searches, previews and manages every copied
entry; System monitor shows live metrics, open apps and processes; Storage
lists filesystems, capacity, inodes and swap; Weather
shows current conditions and forecast; World clock lists local and configured
zones; AI usage lists provider records. The controls card keeps only
the output, microphone and display sliders, so those controls are not repeated
there. Long lists scroll with the wheel. Right-click a Wi-Fi or Bluetooth row,
or click its trailing dots, for more: connect or disconnect, forget a saved
network or paired device, trust or untrust a Bluetooth device, and, when the
stock panel's widget is on the bar, jump to that panel. Clicking a new secured
Wi-Fi network asks for its passphrase in the card itself (with a username for
enterprise networks) and connects in place, so adding a network does not depend
on the bar's panel. The form replaces the list inside the same card, keeping the
Island's shape. A menu never times out while the pointer is on it; move the
pointer off the card to fold it, or press Escape, the close button, or the same
shortcut. The stock power, network and Bluetooth bar widgets are not needed for
these controls. Notification history lives in the pill's bell chip on the
first card's footer, which also shows active alerts and Do Not Disturb.

## Clipboard history

The clipboard chip in the first card's footer (or the Clipboard history chip on
the second card) opens Omarchy's clipboard history inside the Island's card,
with the same 350ms fold-to-compact hand-off as the other hidden menus. It reads
the history the stock `omarchy.clipboard` plugin records in
`~/.local/state/omarchy/clipboard-history.json` and its images in
`~/.local/state/omarchy/clipboard-images/`, watches the history file while the
menu is open, and keeps the stock plugin enabled so new copies keep arriving.

- **Search every entry.** Typing filters all stored history, not just visible
  rows. Text entries match their content and decoded file paths; image entries
  match their timestamp, MIME type and path, plus `image`, `screenshot`,
  `picture` and `photo`. Escape clears the search, then closes the menu.
- **Preview all entry types.** Text shows in a scrollable preview pane; `file://`
  lists show file names, with the first image previewed when it is one; image
  entries show a thumbnail in the list and an aspect-fit preview with their
  capture timestamp. Up/Down, PageUp/PageDown and Home/End move the selection;
  Tab is reserved by the menu.
- **Act on the selection.** Enter or Paste writes text to the clipboard through
  `wl-copy` stdin and triggers a Shift+Insert paste with fixed arguments; images
  are pasted with Omarchy's `omarchy-clipboard-paste-file` helper. Shift+Enter
  copies only, Alt+Enter opens URLs in the default browser, images in `omasnap`,
  and other text in the default editor, and double-click pastes. The footer
  also has Copy, Open, Delete and Delete-history buttons. Delete removes one entry after
  confirmation; Shift+Delete or the clear button asks before clearing all
  history. Escape or Cancel dismisses the prompt and returns to the clipboard
  menu.
- **Stays deleted.** Removed entries are tombstoned for the session so the stock
  plugin's in-memory copy cannot resurrect them on its next write; copying a
  tombstoned entry again revives it at the head. Pruned image files are removed
  under the stock image lock only when their inode still matches.

`SUPER + CTRL + V` is routed straight to the pill without editing the user's
Hyprland config: when OmaIsland starts (and whenever Hyprland reloads its
config) it checks the live bindings and, if the chord still points at the stock
`omarchy.clipboard` panel, redirects it to the pill's `menu clipboard` IPC with
a runtime `hyprctl eval`. The stock overlay never opens, so there is no flash.
Custom or explicit bindings to the chord are left alone. The layer-event
fallback still hides a stock `omarchy-clipboard` layer if one ever opens and
opens the pill menu instead.

An explicit rebind in `~/.config/hypr/bindings.lua` also works and is respected
by OmaIsland:

```lua
o.rebind("SUPER + CTRL + V", "Clipboard history", "omarchy-shell io.github.kushalmeghani1644.island menu clipboard")
```

The IPC route is `menu clipboard`, so scripts and other binds can open the same
menu. The menu never times out while the pointer is on it; move the pointer off
the card to fold it, or press Escape, the close button or the same shortcut.

## Notifications

OmaIsland can replace Omarchy's notification service. Its `NotificationServer`
owns `org.freedesktop.Notifications` and keeps notification state in Omarchy's
stock files under `~/.local/state/omarchy/notifications/{live,history,quiet}.json`,
so keeping the stock plugin disabled is what avoids two daemons; no extra
packages or D-Bus wiring are needed. When you use the pill instead of the
default notification deck, disable `kushal.notifications` (or any other cloned
notification daemon) in `~/.config/omarchy/shell.json`:

```json
"disabledPlugins": ["omarchy.notifications", "kushal.notifications"]
```

The pill now provides the same service API that Omarchy's keybindings and
helpers call (`omarchy-shell notifications ...`): `act`, `dismissOne`,
`dismissAll`, `invokeLast`, `invokeAction`, `keyboard`, `showHistory`, `dismiss`,
`toggleDnd`, `setDnd`, `count` and `probe`. That keeps the stock notification
shortcuts and `omarchy-toggle-notification-silencing` /
`omarchy-notification-dismiss` working without the stock deck. The first
card's footer bell opens the menu (it picks up active alerts and Do Not Disturb),
and `menu notifications` exists over the plugin's own IPC surface too.

- **Live takeover.** An incoming notification expands the pill with its app
  icon or fallback glyph, title and body, then folds back after the stock
  duration. Up to two actions appear inline, with a **More** button opening
  the notifications menu when there are more. Tapping the text runs the
  `omarchy-actions` exec action, sender default action or detected link, or
  focuses the sending app. The close button dismisses only that notification.
  A replacement update for the same notification ID updates the same card and
  resets its expiration. Expired and dismissed alerts move into history.
- **Grouped history.** The menu's live section lists active alerts above
  history grouped by app/service into stacked cards with a count badge and
  chevron. Hover or click a stack header/card to reveal every entry; pinned
  stacks stay open. Search filters active and history rows by app, source,
  title, body, verification code and link.
- **Actions everywhere possible.** Codes detected in text get copy buttons
  (`wl-copy`), `omarchy-actions` exec buttons and stock `execArgv` defaults
  stay runnable from history, sender action buttons are available on live
  cards, and detected links open through `omarchy-launch-browser`. Codes and
  links are stored in history for the menu; images and sender action objects
  are live-only and never written to disk.
- **Quiet and cleanup.** The header bell control toggles Do Not Disturb and
  writes `quiet.json`. Quieted regular alerts are recorded in history and skip
  the takeover, while critical `notify-send`, `omarchy-action` and
  verification-code alerts bypass quiet. The header clear button and each
  entry's delete button use the shared confirmation card; Escape or Cancel
  returns to the notifications menu.

## System monitor

The System monitor menu inside the pill is a local, read-only process viewer
with live metrics. Open it from the System monitor chip on the second card,
click any of the second card's CPU, RAM, TEMP or NET tiles, or use the
`menu system` IPC route:

```lua
o.bind("SUPER + SHIFT + ALT + S", "System monitor", "omarchy-shell io.github.kushalmeghani1644.island menu system")
```

The menu opens with the same 350ms fold-to-compact hand-off as the other hidden
menus. Its header shows the process/app count, loading state, pause state or
search match count.

- **Live metrics.** Four tiles show CPU usage (with core count), RAM used/total
  and percentage, the best available temperature sensor (preferring CPU
  package/Tctl, then GPU, NVMe and thermal zones) and load average with uptime.
  A read-only `system.sh` probe reads `/proc/stat`, `/proc/meminfo`,
  `/proc/loadavg`, `/proc/uptime`, `/proc/net/dev`, `/sys/class/hwmon` and
  `/sys/class/thermal`. `--quick` refreshes the card's metrics while the second
  card is visible; `--full` adds the process table and local Hyprland clients
  while the menu is open, about every 1.5 seconds.
- **Processes and open apps.** Rows show the process name, app class / PID /
  Protected marker, CPU percentage and resident memory. Hyprland clients are
  matched through the process tree, so their descendants carry the app badge
  and the **Apps** filter shows only windows that are currently open. The list
  sorts by CPU (default), Memory or Name.
- **Search and filter.** Typing searches command names, command lines, PIDs,
  app classes and window titles. The **All / Apps** pill toggles the Apps-only
  filter, and the sort pill cycles CPU → Memory → Name.
- **Manage processes.** Selecting a row and pressing Enter or clicking
  **Terminate** sends `SIGTERM` after a confirmation card; Shift+Enter or
  **Force kill** sends `SIGKILL` after a stronger confirmation. Escape or
  Cancel returns to the monitor. PID 1 and the Quickshell process that owns the
  pill are marked Protected and cannot be killed from the menu. Only the
  selected PID is signalled; process trees are not walked.

Keyboard shortcuts inside the monitor:

| Key | Action |
|-----|--------|
| `Up` / `Down`, `PgUp` / `PgDn`, `Home` / `End` | Move selection |
| Type text | Search processes; `Esc` clears the search, then closes the menu |
| `Enter` | Terminate selected process (asks first) |
| `Shift+Enter` | Force kill selected process (asks first) |
| `Tab` / `Shift+Tab` | Cycle sort: CPU → Memory → Name |
| `Ctrl+F` or `Alt+A` | Toggle Apps-only / All |
| `Ctrl+P` | Pause or resume automatic refresh |
| `F5` or `Ctrl+R` | Refresh immediately |
| `Esc` | Clear search, then close the menu |

## Storage

The Storage menu inside the pill is a local, read-only disk viewer. Open it from
the Storage row in the third card's `⋯` overflow, or use the `menu storage` IPC
route:

```lua
o.bind("SUPER + SHIFT + ALT + D", "Storage", "omarchy-shell io.github.kushalmeghani1644.island menu storage")
```

Opening it from the expanded System page uses the same 350ms fold-to-compact
hand-off as the other hidden menus. The header repeats the overall usage and
filesystem/mount counts, with refresh and close buttons.

- **Summary.** The top card shows overall usage across unique filesystems
  (so btrfs subvolume mounts are counted once), total/used/free space, swap
  usage and the number of filesystems, mounts and warnings. Usage at 75% or
  more is marked as a warning and 90% or more as critical.
- **Filesystems.** Each row shows the mount point, usage percentage, device and
  filesystem type, a usage bar, capacity/free space and inode usage when the
  filesystem reports it. Read-only and removable mounts (under `/media` or
  `/run/media`) carry badges. Root comes first; the list scrolls with the wheel
  or keyboard.
- **Probe.** `system.sh --storage` is a local-only read-only probe. It reads
  `df -PT -B1`, `df -PT -i` and `/proc/mounts` for capacity, inodes, mount
  options and removable flags, and `/proc/meminfo` for swap. Pseudo filesystems
  (`tmpfs`, `devtmpfs`, `proc`, `sysfs`, `squashfs` and friends), transient
  runtime mounts, snap/AppImage mounts and non-root overlay mounts are filtered
  out. The menu refreshes every 10 seconds while open and on demand; no network
  request is made.

Keyboard shortcuts inside the storage menu:

| Key | Action |
|-----|--------|
| `Up` / `Down`, `PgUp` / `PgDn`, `Home` / `End` | Move selection |
| `F5` or `Ctrl+R` | Refresh immediately |
| `Esc` | Close the menu |

## Weather, world clock and AI usage

The first card's footer is the only place with weather, world-clock and
AI-usage shortcuts. Clicking any of them opens that menu inside the Island;
weather temperature is shown when enabled, and the AI glyph turns urgent when
any agent is at 90% of a limit. The three menus share the
battery/Wi‑Fi/Bluetooth header styling; world-clock and AI-usage lists scroll
when they outgrow the card.

- **Weather** reads `https://wttr.in/<place>?format=j1` through the bounded fetcher:
  current conditions, location, feels-like/humidity/wind/rain, today and the
  next two days. A place pinned in Omarchy's
  `~/.local/state/omarchy/settings/weather.json` (coordinates or name) is used
  instead of IP lookup, with Omarchy's units and country. It is fetched when
  the menu opens and every 30 minutes while `weather` is on. With `weather`
  off, no request is made until you open the menu; the temperature stays out of
  the pill.
- **World clock** shows local time first, then every configured `clocks` zone
  with its time, day/night mark and distance from home. With no `clocks`
  configured, it follows the Elsewhen widget already on the bar, so the menu is
  useful without duplicating the same cities in two places.
- **AI usage** reads the records Omarchy's own agents collector writes to
  `${XDG_STATE_HOME:-~/.local/state}/omarchy/agents/usage/`. Each provider shows today's tokens,
  its worst rate-limit meter and reset, or its prepaid balance/spend. It never
  starts a collector of its own.

Moving from one of these menus (or battery/Wi‑Fi/Bluetooth/system
monitor/storage) to another uses the same 350ms hand-off as the rest of the
Island: the card folds back to the compact pill, then opens the new menu.

The IPC routes are `menu weather`, `menu clocks` and `menu agents`, so they can
be bound like the other menus:

```lua
o.bind("SUPER + SHIFT + W", "Weather", "omarchy-shell io.github.kushalmeghani1644.island menu weather")
o.bind("SUPER + SHIFT + T", "World clock", "omarchy-shell io.github.kushalmeghani1644.island menu clocks")
o.bind("SUPER + SHIFT + A", "AI usage", "omarchy-shell io.github.kushalmeghani1644.island menu agents")
```

## System tray

The controls card carries a row of the running StatusNotifierItems, the same
icons the bar's tray widget reads. Left-click an icon to run the app's primary
action, middle-click for its secondary action, and right-click to open the app's
own menu inside the Island. Apps that publish no D-Bus menu, such as Windows
apps under Wine, draw their own context menu at the pointer instead. Hovering an
icon names the app. More than a dozen apps collapse into a "+N" chip; the bar's
tray drawer remains the place to pin or hide them.

![A tray app's own menu opened inside the Island](preview-tray.png)

## Other bar widgets

The controls card mirrors the rest of the bar. Any widget on the bar that can
open a panel or popup — third-party plugins included — gets a chip beside the
stock panel chips, with the plugin's own display name in the tooltip. The
Island reads the running shell's effective bar layout, so adding, moving or
removing a widget on the bar adds, moves or removes its chip.

Widgets that only display state and react to a click — the update badge,
keyboard layout and night-light schedule — have no panel to open, so they get
no chip: there is no generic way to replay a bar widget's click from outside
the bar. The Island's own status row already covers the night-light state. The
chips open widgets through the shell first and fall back to the widget's own IPC
(`show`, then `open`, then `toggle`), so popup-based widgets that do not expose
the shell's open/close/opened contract still work.

### Keyboard shortcuts

Omarchy's stock panel shortcuts can open these menus instead. Add the rebinds
to `~/.config/hypr/bindings.lua` and reload Hyprland:

```lua
o.rebind("SUPER + SPACE", "Island launcher", "omarchy-shell io.github.kushalmeghani1644.island launcher")
o.rebind("SUPER + CTRL + P", "Battery", "omarchy-shell io.github.kushalmeghani1644.island menu battery")
o.rebind("SUPER + CTRL + N", "Wi-Fi", "omarchy-shell io.github.kushalmeghani1644.island menu wifi")
o.rebind("SUPER + CTRL + B", "Bluetooth", "omarchy-shell io.github.kushalmeghani1644.island menu bluetooth")
o.rebind("SUPER + CTRL + V", "Clipboard history", "omarchy-shell io.github.kushalmeghani1644.island menu clipboard")
o.bind("SUPER + CTRL + ALT + L", "Live lyrics", "omarchy-shell io.github.kushalmeghani1644.island lyrics")
```

The service-menu shortcuts open without moving the mouse. Switching between
them briefly returns to the compact pill before opening the new menu. The live
lyrics shortcut opens the lyrics card with the card transition. Live lyrics
are opt-in; set `"lyrics": true` in the plugin settings to enable lookups.
Escape folds a service menu away, and pressing its shortcut again toggles it closed.

`SUPER + SPACE` replaces Omarchy's launcher: the Island widens into a search
field, and pressing it again (or Escape) closes it. The IPC commands are
`launcher` to toggle and `search <query>` to open with text already filled in.

## Live lyrics

The fourth card follows the track from any MPRIS player. Lookups are **opt-in**:
set `"lyrics": true` in the plugin settings to show the card and enable them.
When enabled, the fields sent to `https://lrclib.net` are the track title,
track artist, album artist, album name, and track duration (when the player
publishes it). No lyrics request is made unless lyrics are explicitly enabled.

- Lookup is more forgiving than a single exact query. The card cleans the
  player's title and artist, tries the exact LRCLIB record with the album and
  duration, tries the two halves of an `Artist - Title` title either way round,
  then falls back to LRCLIB's search and scores every result by title, artist,
  length and whether it has timestamps. Non-Latin titles are matched too.
- The clock does not wait for MPRIS. The playhead is advanced locally between
  samples, and players that never implement a `Position` property (or publish
  it only occasionally) get a local clock instead of frozen lyrics. Pausing,
  seeking and changing tracks re-anchor it.
- The line being sung lights up word by word. Enhanced LRC word tags are used
  when the upload has them; ordinary LRC is spread across each line so it still
  lights at a natural pace. `[offset:]` tags and repeated timestamps are
  respected.
- Click a lyric line to seek to it. Scroll over the card to nudge the whole
  file ±0.25s (scroll up for earlier, down for later); the header shows the
  current nudge and it resets for the next track.
- Lyrics are cached in memory for the session, so returning to a track is
  instant, and a miss is retried once the player publishes the track length.

## Launcher

Super+Space turns the Island into a launcher. It searches these sources
together:

- **Apps** from the same desktop entries the Omarchy launcher and dock use,
  ranked by name prefix, acronym and keywords. Enter launches the highlighted
  app through `uwsm-app`; terminal apps use `omarchy-launch-tui`.
- **Omarchy commands** from `omarchy commands --json`, so the command list
  follows the installed Omarchy version instead of a hard-coded list. Search a
  command name or its description and press Enter to run that Omarchy route.
  Commands with required arguments are omitted because the launcher does not
  prompt for them. Install routes open in the default terminal so interactive
  prompts and sudo can work.
- **Omarchy menus** from Omarchy's own `omarchy-menu.jsonc` tree, including
  nested Install, Remove, Setup, Appearance, Trigger, Update, Learn and System
  entries. Search a menu or option by its full path, label, alias or
  description. Menus open and navigate inside Island; submenu providers,
  translations, hardware and region conditions, checked state and disabled
  state come from Omarchy's own menu model. Actions use the action attached to
  the selected Omarchy menu item.
- **Files and folders** under your home directory, matched case-insensitively
  by name; hidden files and folders are skipped by default. Search uses `fd`
  when available and falls back to `find`, excludes caches, build directories
  and VCS metadata, and stops after two seconds. Enter opens the highlighted
  path with `xdg-open`, which uses your configured default file manager for
  folders. Type a path such as `~/Downloads/report` to search within that
  directory; typing an existing path also offers it directly to open.
- **The web.** A bare word or phrase offers a DuckDuckGo search; something that
  looks like a host (`example.com`, `localhost:3000`, `https://…`) offers the
  address itself. Both open in the default browser through
  `omarchy launch browser`.

Type to filter; `↑`/`↓`, `PageUp`/`PageDown` and `Tab`/`Shift+Tab` move the
selection, `Enter` opens it, and `Esc` closes the launcher. The footer shows the
result count and whether the file search is still running. Apps are listed
alphabetically when the field is empty. Clicking a row opens it; hovering a row
selects it.

Destructive Omarchy menu actions and commands — system shutdown, reboot,
firmware setup, logout, suspend, hibernate, factory reset and snapshot restore
— open a confirmation card before running and leave the launcher open behind
it. `Esc` or Cancel returns to the launcher; Enter (`←`/`→`/`Tab` switch the
selected button) confirms.

## Install

OmaIsland needs Omarchy Quattro (the Quickshell shell). It installs as a
service plugin:

```sh
omarchy plugin add https://github.com/KushalMeghani1644/OmaIsland --enable
```

The plugin ID is `io.github.kushalmeghani1644.island`. `keepLoaded` is set, so
the plugin survives rescans; run `omarchy restart shell` once after updating to
load new code.

### Upgrading from an earlier build of this fork

Early builds of this fork reused the original's ID, `maestro.island`. This
release uses its own ID, so remove the old copy before installing:

```sh
omarchy plugin disable maestro.island
omarchy plugin remove maestro.island
```

Then install OmaIsland as above. If you kept settings under the old
`maestro.island` block in `~/.config/omarchy/shell.json`, copy them into the
new `io.github.kushalmeghani1644.island` block.

### Alongside the original Island

The original Island is a separate plugin that also uses `maestro.island`.
OmaIsland can be installed alongside it, but enable only one at a time or you
will see two pills.

## Remove

```sh
omarchy plugin disable io.github.kushalmeghani1644.island   # turn it off, keep the files
omarchy plugin remove io.github.kushalmeghani1644.island    # disable and delete the plugin folder
```

The shell's own toasts and notifications return as soon as the island is
disabled. Disabling also makes the shell drop the plugin's entry from
`shell.json`; the plugin keeps the last settings it saw in
`~/.local/state/omarchy/oma-island-settings.json` and writes them back when it
is enabled again, so lyrics, weather, clocks, Liquid Glass and opacity survive
the round trip. That cache holds nothing but those settings. `omarchy plugin remove`
deletes the plugin folder and leaves the cache behind; delete
`~/.local/state/omarchy/oma-island-settings.json` by hand if you want the
settings gone.

## Settings

The plugin reads its own entry in `~/.config/omarchy/shell.json` and follows edits to it without a restart. Disabling and re-enabling the plugin keeps these values, even though the shell removes the entry on disable.

```json
{
  "id": "io.github.kushalmeghani1644.island",
  "opacity": 1,
  "liquidGlass": false,
  "weather": false,
  "lyrics": false,
  "terminalClipboardWrites": false,
  "clocks": [
    { "label": "NYC", "tz": "America/New_York" },
    { "label": "CAI", "tz": "Africa/Cairo" }
  ]
}
```

| Key | Default | Meaning |
|-----|---------|---------|
| `opacity` | `1` | Pill background opacity, 0.3 to 1; the default `1` is an opaque black pill. Also adjustable with the Opacity slider on the System card (hover the pill, then switch to the CPU/RAM/TEMP/NET card with the bottom tab bar or a swipe); the slider saves here. Locked at `0.3` while Liquid Glass is on. |
| `liquidGlass` | `false` | Opt-in Liquid Glass appearance. Only an explicit `true` enables it; it forces body opacity to 30% and adds blur, refraction, glass controls and dark glass menus. Turn it on or off with the Liquid Glass switch on the System card, this key, or the `liquidGlass [on\|off\|toggle]` IPC route. Off returns to the opaque black pill. The quick terminal switches to a dark translucent glass body while Liquid Glass is on; the launcher becomes glass too. See [Liquid Glass](#liquid-glass-opt-in). |
| `autoHide` | `true` | Tuck the pill up into the top edge when idle, leaving a 3px sliver, so it does not cover app content. It comes back on its own for a hover on the sliver, any takeover, an empty desktop (the home page has no windows to cover), a new screenshot in `~/Pictures/Screenshots` (or `OMARCHY_SCREENSHOT_DIR`), media starting and track changes. It stays down while you are using it: a panel opened from the controls card holds it open, and a lost hover gets a 700ms grace before the tuck. Set to `false` to keep the pill always visible. |
| `lyrics` | `false` | Live lyrics on a fourth card, highlighted word by word in time with the track; tap a line to seek, scroll to nudge sync. Off by default; set to `true` to show the card. While enabled, each track gets looked up on `https://lrclib.net`, sending the track title, artist, album artist, album name and duration (when available), with the result cached for the session. |
| `terminalClipboardWrites` | `false` | Allow automatic OSC 52 clipboard writes from terminal output. Off by default; requires explicit `true` and is only honoured while the terminal pane is visible, never while hidden. Explicit copy (`Ctrl+Shift+C`) still works regardless. |
| `weather` | `false` | Show the current temperature in the pill. The Weather menu is always available and fetches `https://wttr.in/<place>?format=j1` on open; `<place>` is empty for IP lookup. With this on it also refreshes every 30 minutes. Your IP is visible to that service. |
| `clocks` | `[]` | Up to 3 world clocks. `tz` is an IANA timezone name. With none configured, the World clock menu follows the Elsewhen widget on the bar. |

## Dependencies

OmaIsland relies on the tools that ship with Omarchy: `omarchy` /
`omarchy-shell`, `wpctl` (PipeWire), `pactl`, `fuser`, `powerprofilesctl`, `jq`, and
the `omarchy-network-wifi`, `omarchy-bluetooth`, `omarchy-brightness-display`,
`omarchy-capture-screenrecording`, `omarchy-reminder`, `omarchy-toggle`,
`omarchy-clipboard-paste-file`, `wl-copy`, `wtype`,
`omarchy-launch-browser`, `omarchy-launch-editor`, `omarchy-hyprland-focus-app`
and `omasnap` helpers.
Clipboard image pruning uses `flock`, `stat` and `rm` from
coreutils/util-linux. The system monitor probe uses `bash`, `jq`
and `awk`, plus `hyprctl` when available to mark open app windows. It uses
Quickshell's Qt 6 QML modules for media, networking, Bluetooth,
UPower, PipeWire, notifications and the system tray. The launcher uses `fd` for fast file
name search when it is installed (it ships with Omarchy) and falls back to
POSIX `find`; `xdg-open` and `gtk-launch` come with the desktop. No extra
packages, binaries or services are installed.

## Privacy and network

Live lyrics are opt-in: with `"lyrics": true`, a track lookup sends its title,
artist, album artist, album name and duration (when available) to
`https://lrclib.net`; without that setting, no lyrics request is made and the
card stays hidden. Automatic terminal clipboard writes (OSC 52) are also off unless
`terminalClipboardWrites` is explicitly `true`, and are dropped while the pane
is hidden. Weather hits `https://wttr.in` when its
menu is opened, and every 30 minutes only while `weather` is `true`; its
temperature stays out of the pill otherwise. AI usage reads local records from
`${XDG_STATE_HOME:-~/.local/state}/omarchy/agents/usage/` and never contacts a
provider itself. The status script runs local commands only (`pactl`, `fuser`,
`omarchy ...`) to read mic, camera, recording, reminder and toggle state. Battery history is read from Omarchy's local
`~/.local/state/omarchy/battery/usage.json` file. Clipboard history is read
only from Omarchy's local `~/.local/state/omarchy/clipboard-history.json` and
`~/.local/state/omarchy/clipboard-images/`; clipboard actions run local
Omarchy helpers and never contact the network. Launcher file search runs
locally and reads only path names; a web search or typed address opens in your
default browser, so the query or address goes to DuckDuckGo (or the site you
typed). Omarchy command suggestions come from the local
`omarchy commands --json` output. Nothing is sent while the launcher is closed.
The system monitor reads only local `/proc`, `/sys/class/hwmon`,
`/sys/class/thermal` and local `hyprctl clients` output, and never contacts the
network. The storage menu runs a local read-only `df` and `/proc` probe and
never contacts the network. Notifications stay local: the history, live and quiet state files live
under `~/.local/state/omarchy/notifications/`, text and codes are copied
locally, and a link action opens a URL in your default browser only when you
press its button.

## Validation

```sh
omarchy plugin validate .
/usr/lib/qt6/bin/qmllint -I /usr/share/omarchy/shell Main.qml LiquidGlass.qml ui/GlassSurface.qml ui/App.qml ui/IconBtn.qml ui/RoundChip.qml ui/SliderRow.qml ui/MenuRow.qml ui/GlassCard.qml ui/GlassSlider.qml ui/GlassButton.qml ui/GlassTabs.qml ui/GlassTabBar.qml ui/GlassAccordion.qml ui/GlassListRow.qml IslandClipboard.qml IslandNotifications.qml IslandConfirm.qml IslandSettings.qml IslandPageSystem.qml IslandPageControls.qml IslandPageNow.qml IslandSystem.qml IslandStorage.qml IslandCore.js ClipboardModel.js NotificationModel.js BatteryModel.js IslandMenus.js LauncherModel.js ConfirmModel.js SystemModel.js
node --test tests/*.test.js
```

## License

MIT — © 2026 Ezz El Dine Ayman (original Island), © 2026 Kushal Meghani
(OmaIsland fork changes). See [LICENSE](LICENSE).
