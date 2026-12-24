-- Autostart — programs launched once on session start
-- See:      https://wiki.hypr.land/Configuring/Basics/Autostart/

local bar = "abar --config ~/.config/abar/hyprland_config.toml"

-- hyprland-session.target is started/stopped by Hyprland itself since 0.57
-- (set HYPRLAND_NO_SD_TARGET=1 to opt out)
hl.on("hyprland.start", function()
    hl.exec_cmd(bar)
end)
