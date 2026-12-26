-- WezTerm Theme Rotator Plugin
--
-- A plugin that allows rotating through WezTerm's built-in color schemes
-- with keyboard shortcuts and visual feedback.

local wezterm = require("wezterm")

-- Plugin module
local ThemeRotator = {}

-- Internal state
local state = {
	themes = {}, -- List of available themes
	current_index = 1, -- Current theme index
	default_theme = nil, -- Original theme from config
}

-----------------------------------------------------------
-- Core Functions
-----------------------------------------------------------

-- Build a sorted list of all available color schemes
local function build_theme_list()
	local schemes = wezterm.color.get_builtin_schemes()
	local themes = {}

	for name, _ in pairs(schemes) do
		table.insert(themes, name)
	end

	table.sort(themes)
	return themes
end

-- Find the index of a theme in the theme list
local function find_theme_index(theme_name)
	for i, name in ipairs(state.themes) do
		if name == theme_name then
			return i
		end
	end
	return 1 -- Default to first theme if not found
end

-- Change the color scheme and show notification
local function apply_theme(window, new_index, operation_name)
	state.current_index = new_index
	local theme_name = state.themes[state.current_index]

	window:set_config_overrides({ color_scheme = theme_name })
	window:toast_notification("WezTerm Theme", operation_name .. ": " .. theme_name, nil, 4000)
end

-----------------------------------------------------------
-- Theme Operations
-----------------------------------------------------------

-- Switch to the next theme
local function next_theme(window)
	local new_index = (state.current_index % #state.themes) + 1
	apply_theme(window, new_index, "Next theme")
end

-- Switch to the previous theme
local function prev_theme(window)
	local new_index = state.current_index - 1
	if new_index < 1 then
		new_index = #state.themes
	end
	apply_theme(window, new_index, "Previous theme")
end

-- Switch to a random theme
local function random_theme(window)
	-- Set random seed with integer value
	math.randomseed(os.time())

	-- Ensure we select a different theme than the current one
	local current_theme_index = state.current_index
	local new_index = current_theme_index

	-- Keep trying until we get a different theme
	while new_index == current_theme_index do
		new_index = math.random(1, #state.themes)
	end

	apply_theme(window, new_index, "Random theme")
end

-- Switch back to the default theme
local function default_theme(window)
	-- Use the original theme from configuration
	if state.default_theme then
		local default_index = find_theme_index(state.default_theme)
		apply_theme(window, default_index, "Default theme")
	else
		-- Fallback to first theme if default not set
		apply_theme(window, 1, "First theme")
	end
end

-- Update the right status with current theme information
local function update_status(window, pane)
	local effective_config = window:effective_config()
	local status_text = string.format("%s (%d/%d)", effective_config.color_scheme, state.current_index, #state.themes)
	window:set_right_status(status_text)
end

-----------------------------------------------------------
-- Configuration
-----------------------------------------------------------

-- Configure key bindings based on options
local function setup_key_bindings(options)
	local keys = {}

	-- Next theme key binding
	table.insert(keys, {
		key = options.next_theme_key or "n",
		mods = options.next_theme_mods or "SUPER|SHIFT",
		action = wezterm.action_callback(function(window, pane)
			next_theme(window)
		end),
	})

	-- Previous theme key binding
	table.insert(keys, {
		key = options.prev_theme_key or "p",
		mods = options.prev_theme_mods or "SUPER|SHIFT",
		action = wezterm.action_callback(function(window, pane)
			prev_theme(window)
		end),
	})

	-- Random theme key binding
	table.insert(keys, {
		key = options.random_theme_key or "r",
		mods = options.random_theme_mods or "SUPER|SHIFT",
		action = wezterm.action_callback(function(window, pane)
			random_theme(window)
		end),
	})

	-- Default theme key binding
	table.insert(keys, {
		key = options.default_theme_key or "d",
		mods = options.default_theme_mods or "SUPER|SHIFT",
		action = wezterm.action_callback(function(window, pane)
			default_theme(window)
		end),
	})

	return keys
end

-- Initialize theme state based on config
local function initialize_theme_state(config)
	-- Build theme list
	state.themes = build_theme_list()

	-- Save the original theme from config as default
	state.default_theme = config.color_scheme

	-- Set initial theme index
	if config.color_scheme then
		state.current_index = find_theme_index(config.color_scheme)
	else
		-- If no theme is set, use the first theme
		state.current_index = 1
		config.color_scheme = state.themes[state.current_index]
		-- Also save this as default
		state.default_theme = config.color_scheme
	end
end

-----------------------------------------------------------
-- Public API
-----------------------------------------------------------

-- Apply configuration to WezTerm
function ThemeRotator.apply_to_config(config, options)
	options = options or {}

	-- Initialize theme state
	initialize_theme_state(config)

	-- Only register the status updater if options.update_status is not explicitly false
	if options.update_status ~= false then
		wezterm.on("update-right-status", update_status)
	end

	-- Setup key bindings
	local keys = setup_key_bindings(options)

	-- Add key bindings to the configuration
	config.keys = config.keys or {}
	for _, key_entry in ipairs(keys) do
		table.insert(config.keys, key_entry)
	end

	return config
end

-- Return a *copy* of the discovered theme list so that consumers
-- (e.g. the Theme Previewer) can sort/filter it without corrupting
-- our internal state.
--
-- NOTE: state.themes is only populated by apply_to_config(), so this
-- must be called *after* ThemeRotator.apply_to_config(config).
function ThemeRotator.list_themes()
	local themes = {}

	for _, theme in ipairs(state.themes or {}) do
		table.insert(themes, theme)
	end

	return themes
end

-- True once apply_to_config() has run and themes are available.
function ThemeRotator.is_initialized()
	return #state.themes > 0
end

-- Lazily build the theme list without needing a config object.
-- Lets consumers call list_themes() even if ordering got mixed up.
function ThemeRotator.ensure_initialized()
	if #state.themes == 0 then
		state.themes = build_theme_list()
	end

	return state.themes
end

-- The theme the rotator currently considers active.
function ThemeRotator.current_theme()
	return state.themes[state.current_index]
end

-- Authoritative way to set a theme.
--
-- This keeps state.current_index in sync, so that a later
-- next_theme()/prev_theme() continues from the theme that was
-- actually applied rather than jumping back to a stale index.
function ThemeRotator.set_theme(window, theme_name, opts)
	opts = opts or {}

	if not theme_name then
		return nil
	end

	ThemeRotator.ensure_initialized()

	state.current_index = find_theme_index(theme_name)

	if window then
		window:set_config_overrides({ color_scheme = theme_name })

		if opts.notify then
			window:toast_notification("WezTerm Theme", (opts.operation_name or "Theme") .. ": " .. theme_name, nil, 4000)
		end
	end

	return theme_name
end

--function ThemeRotator.list_themes(config, options)
--	-- TODO: implement feature thru which user can add a selection from the InputSelector
--	-- ex: press 'f' to add current selection to fav list, * appears before it
--	-- but only set current selection as current_theme when 'enter' is pressed
--	--
--	-- local favourites = {}
--	return state.themes
--end

return ThemeRotator
