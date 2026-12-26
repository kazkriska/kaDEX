-- Standalone Hyprland Configuration (Native Lua, Hyprland 0.57+)
-- Zero HyDE dependencies. Managed via GNU Stow in ~/dotfiles/hypr.

local config_dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"
package.path = config_dir .. "/lua/?.lua;" .. package.path

require("monitors")
require("theme")
require("input")
require("rules")
require("binds")
require("startup")
