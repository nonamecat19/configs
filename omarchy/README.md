# Omarchy config

Hand-written config only. Anything Omarchy ships as a default, generates, or
clones from elsewhere is left out — it comes back on its own after a reinstall.

## Layout

| Path | Goes to |
|---|---|
| `hypr/` | `~/.config/hypr/` |
| `omarchy/` | `~/.config/omarchy/` |

## What's here

- `hypr/monitors.lua` — HDMI-A-1 at 2560x1440@120, DP-1 at 2560x1440@180
  (scale 1.25), eDP-1 at 320x1440; unlisted monitors fall back to scale 1.25
- `hypr/bindings.lua` — keybind overrides, plus the `switch:on:Lid Switch`
  override that skips Omarchy's immediate lock on lid close
- `hypr/autostart.lua`, `input.lua`, `looknfeel.lua`, `hyprland.lua`
- `hypr/hypridle.conf`, `hyprlock.conf`
- `hypr/scripts/` — the two workspace-move scripts `bindings.lua` calls
- `omarchy/shell.json`, `omarchy/shell.toml` — bar layout, idle timers, font size, bar height
- `omarchy/plugins/nnc.power/` — custom bar widget
- `omarchy/plugins/nnc.bar/` — clone of `omarchy.bar` (selected by `bar.id`)
  that draws each bar section as a floating pill; search `islands` /
  `SectionPill` in `Bar.qml` for the changes. Bar code reloads only on
  `omarchy restart shell`.
- `omarchy/plugins/nnc.island/` — dynamic island in the bar center: clock,
  now playing (MPRIS), new notifications (from the notification daemon's
  `live.json`), volume/brightness OSD, screen recording and microphone in use.
  It is also a clone of `omarchy.osd`, so every OSD request lands in the
  island; `omarchy.osd` is disabled in `shell.json`.
  Left click opens it, middle click plays/pauses, right click replays
  notification history; `omarchy-shell nnc.island toggle` opens it from a key.
  Like the bar, changes to it apply only after `omarchy restart shell`.
  It also tracks Zhytomyroblenergo's hourly outage schedule (`Outage.qml`,
  `OutageModel.js`): it reads `ztoe.com.ua/unhooking-search.php` every 6 hours
  or when you click "updated", caches all 12 subqueues in
  `~/.cache/omarchy/outage.json`, keeps the picked queue in
  `~/.local/state/omarchy/outage-queue.json` (fallback: the widget's
  `outageQueue` setting), shows a countdown in the pill and today/tomorrow strips
  in the card, and notifies 5 minutes before a cut and when power is due back.
  `"outage": false` in the widget's settings turns it off.
  Air raid alerts for Zhytomyr oblast (`Alert.qml`, `AlertModel.js`) come from
  `vadimklimenko.com/map/statuses.json` once a minute (no key). The oblast counts
  as alerting when the whole oblast or any of its districts is, at the highest
  level reported: red or yellow. The island on the first screen polls and
  shares the state through `$XDG_RUNTIME_DIR/nnc-island-alert.json`. A warning
  triangle in the level's colour with the alert's duration shows in the pill,
  and a row sits in the card. `"alerts": false` turns it off, and `alertRegion`
  picks another oblast. The card closes when the
  pointer leaves it. The card shows the time, date and a month calendar on the
  left and the media or status column on the right; the track timeline seeks.
  `Island.qml` keeps the state and the card morph; each card view
  (`MediaView`, `InfoView`, `CalendarView`, `OsdView`, `NoteView`) and piece
  (`CompactRow`, `SeekBar`, `OutageBlock`, `AlertRow`, …) is its own file and
  reads the island through its `island` property; `Motion.js` holds the
  shared easing and timings. Tests:
  `node --test omarchy/plugins/nnc.island/tests/`.
- `omarchy/extensions/menu.sh`, `omarchy/branding/`, `omarchy/defaults/agent`

## Deliberately excluded

- `hyprsunset.conf`, `xdph.conf`, `extensions/omarchy-menu.jsonc` — identical to
  the shipped defaults
- `hooks/*.sample` — shipped samples; `hooks/post-update.d/setup-agent.hook`
  comes from `/usr/share/omarchy/install/user/first-run/`
- `~/.config/hypr/.pre-quattro-backup/` and every `*.bak.*` — migration leftovers
- `hypr/lid-monitor.sh` and `hypr/scripts/lid-monitor-resync.sh` — both retired.
  `omarchy-hyprland-monitor-watch` covers the lid/dock reconciliation now, and
  the resync script wrote a sticky `internal-monitor-disable.lua` toggle that
  left the laptop panel dark with the lid open.
- `themes/coppernight` — an upstream clone with its own `.git`:
  `git clone https://github.com/hembramnishant50-glitch/omarchy-coppernight-theme ~/.config/omarchy/themes/coppernight`
- `plugins/omacom.notification-center` — an upstream clone with its own `.git`:
  `git clone https://github.com/omacom-io/omarchy-notification-center-plugin ~/.config/omarchy/plugins/omacom.notification-center`
- `themes/aether` — empty directory
- `hypr/scheme/current.lua` — generated from the active theme
- `hypr/startup-workspaces.sh` — nothing calls it anymore
- `hypr/.luarc.json`, `hypr/shaders/` (empty), `themed/*.sample` — editor and
  shipped scaffolding
