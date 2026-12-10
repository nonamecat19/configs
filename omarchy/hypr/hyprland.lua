-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Disable all Omarchy default bindings. Add your own in hypr/bindings.lua.
-- omarchy_default_bindings = false
--
-- Or disable only bindings for Omarchy's preinstalled apps/web apps while
-- keeping core window-manager bindings:
-- omarchy_preinstalled_bindings = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Add any other personal Hyprland configuration below.
-- o.window("qemu", { workspace = "5" })

-- Ported from hyprland.conf after the "quattro" .conf -> .lua migration.
-- Don't let apps steal focus by activating themselves.
hl.config({
  misc = {
    focus_on_activate = false,
  },
})

-- Note: JetBrains mouse-focus handling is now an Omarchy default
-- (default/hypr/apps/jetbrains.lua), so the old jetbrains rules were dropped.

o.window(
  {
    class = "^BambuStudio$",
    title = "^bambu-studio$",
    xwayland = true,
    float = true,
  },
  { no_focus = true }
)
