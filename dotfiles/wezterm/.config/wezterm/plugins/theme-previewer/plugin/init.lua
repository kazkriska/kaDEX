-- WezTerm Theme Previewer
--
-- Built on top of:
--   koh-sh/wezterm-theme-rotator
--
-- Features:
--   * Live theme preview while navigating
--   * Separate preview WezTerm window
--   * All themes / favourites modes
--   * Fuzzy-ish search through PromptInputLine
--   * Persistent favourites
--   * Enter to commit selected theme
--   * Escape to cancel
--
-- Public API:
--
--   ThemePreviewer.apply_to_config(config, theme_rotator)
--
-- Example:
--
--   local theme_rotator = wezterm.plugin.require(
--       "https://github.com/koh-sh/wezterm-theme-rotator"
--   )
--
--   theme_rotator.apply_to_config(config)
--
--   local theme_previewer = wezterm.plugin.require(
--       "https://github.com/YOUR_USER/wezterm-theme-previewer"
--   )
--
--   theme_previewer.apply_to_config(config, theme_rotator)

local wezterm = require("wezterm")
local act = wezterm.action

local ThemePreviewer = {}

-- Resolve sibling modules relative to THIS module's name.
--
-- Lua passes the module name being loaded as the first vararg. For
-- "plugins/theme-previewer/plugin" (an init.lua package) the siblings
-- live inside that same directory, so we use the name as-is after
-- stripping any trailing "/init". This means the plugin keeps working
-- if the folder is renamed or moved.
local MODNAME = ...
local ROOT = (type(MODNAME) == "string" and MODNAME ~= "" and (MODNAME:gsub("[%./]init$", "")))
	or "plugins/theme-previewer/plugin"

local function submodule(name)
	return require(ROOT .. "/" .. name)
end

local Session = submodule("session")
local Selector = submodule("selector")

-----------------------------------------------------------
-- Configuration
-----------------------------------------------------------

local DEFAULT_OPTIONS = {
	-- Use a physical key so that SHIFT is not swallowed.
	--
	-- With `key = "p", mods = "SHIFT|ALT"` wezterm normalizes the binding
	-- to the *shifted* character and drops SHIFT from the modifiers,
	-- producing plain `ALT P` (verified with `wezterm show-keys`). That
	-- often collides with other bindings and does not fire on SHIFT+ALT+p.
	-- `phys:P` keeps the binding as SHIFT|ALT + physical P.
	key = "phys:P",
	mods = "SHIFT|ALT",

	title = "Theme Previewer",

	selector = {
		width = 72,
		height = 30,
	},

	preview = {
		width = 100,
		height = 34,
	},

	favourites_file = wezterm.config_dir .. "/theme-previewer-favourites.json",
}

-----------------------------------------------------------
-- Helpers
-----------------------------------------------------------

local function merge_tables(base, overrides)
	local result = {}

	for key, value in pairs(base) do
		if type(value) == "table" then
			result[key] = merge_tables(value, {})
		else
			result[key] = value
		end
	end

	for key, value in pairs(overrides or {}) do
		if type(value) == "table" and type(result[key]) == "table" then
			result[key] = merge_tables(result[key], value)
		else
			result[key] = value
		end
	end

	return result
end

-----------------------------------------------------------
-- Public API
-----------------------------------------------------------

function ThemePreviewer.apply_to_config(config, theme_rotator, options)
	wezterm.log_info("ThemePreviewer.apply_to_config() called")

	wezterm.log_info("theme_rotator = " .. tostring(theme_rotator))

	options = merge_tables(DEFAULT_OPTIONS, options or {})

	if not theme_rotator then
		wezterm.log_error("ThemePreviewer: apply_to_config() " .. "received nil theme_rotator")

		return config
	end

	wezterm.log_info("ThemePreviewer: configuring Session")

	Session.configure({
		theme_rotator = theme_rotator,
		options = options,
	})

	wezterm.log_info("ThemePreviewer: Session configured")

	config.keys = config.keys or {}
	config.key_tables = config.key_tables or {}

	config.key_tables.theme_previewer = Selector.build_key_table()

	table.insert(config.keys, {
		key = options.key,
		mods = options.mods,

		-- NOTE: Session.start is declared as `function Session:start(...)`,
		-- i.e. it takes an implicit `self`. Calling it with a DOT passed
		-- `window` as `self`, so `self.theme_rotator` was nil and the
		-- plugin logged "ThemePreviewer: not configured" forever.
		-- It must be called with a COLON.
		action = wezterm.action_callback(function(window, pane)
			Session:start(window, pane)
		end),
	})

	wezterm.log_info("ThemePreviewer: configuration complete")

	return config
end
return ThemePreviewer
