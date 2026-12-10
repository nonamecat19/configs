-- Personal look'n'feel overrides.
-- Ported from ~/.config/omarchist/hyprland/hyprland.conf, which Hyprland no
-- longer sources after the Omarchy "quattro" .conf -> .lua migration.

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
hl.config({
  general = {
    gaps_in = 4,
    gaps_out = { top = 2, right = 8, bottom = 8, left = 8 },
  },

  decoration = {
    -- Rounded window corners.
    rounding = 12,

    -- Slightly fade unfocused windows.
    inactive_opacity = 0.975,
  },
})

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.

o.transparent_window({ tag = "terminal" }, "0.92 override 0.92 override")
