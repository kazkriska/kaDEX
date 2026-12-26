-- Standalone WezTerm Configuration (Formatted & Polished for Hyprland/Wayland)

local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- Wayland & Hyprland polish
config.enable_wayland = true
config.window_close_confirmation = "NeverPrompt"
config.warn_about_missing_glyphs = false

-- Typography
config.font = wezterm.font("CaskaydiaCove Nerd Font Mono")
config.font_size = 10.5

-- Appearance & Tab Bar
config.tab_bar_at_bottom = true
config.color_scheme = "Desert"

-- Theme Rotator (local plugin)
local theme_rotator = require("plugins/custom-theme-rotator/plugin")
theme_rotator.apply_to_config(config, {
	update_status = false,
})

-- Customized WezTerm Bar (remote plugin)
local bar = wezterm.plugin.require("https://github.com/adriankarlen/bar.wezterm")
bar.apply_to_config(config)

-- Theme Previewer (local plugin)
local theme_previewer = require("plugins/theme-previewer/plugin")
theme_previewer.apply_to_config(config, theme_rotator)

return config
