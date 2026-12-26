local wezterm = require("wezterm")

local Themes = {}

-----------------------------------------------------------
-- Internal helpers
-----------------------------------------------------------

local function copy_array(array)
	local result = {}

	for _, value in ipairs(array or {}) do
		table.insert(result, value)
	end

	return result
end

local function contains(array, value)
	for _, item in ipairs(array) do
		if item == value then
			return true
		end
	end

	return false
end

local function remove_value(array, value)
	for index, item in ipairs(array) do
		if item == value then
			table.remove(array, index)
			return true
		end
	end

	return false
end

local function normalize_favourites(favourites, all_themes)
	local result = {}

	for _, theme in ipairs(favourites or {}) do
		if contains(all_themes, theme) and not contains(result, theme) then
			table.insert(result, theme)
		end
	end

	table.sort(result)

	return result
end

-----------------------------------------------------------
-- Loading / saving
-----------------------------------------------------------

function Themes.load_favourites(path, all_themes)
	local file = io.open(path, "r")

	if not file then
		return {}
	end

	local content = file:read("*a")
	file:close()

	if not content or content == "" then
		return {}
	end

	local ok, data = pcall(wezterm.json_parse, content)

	if not ok or type(data) ~= "table" then
		wezterm.log_warn("ThemePreviewer: unable to parse favourites file: " .. path)

		return {}
	end

	return normalize_favourites(data, all_themes)
end

function Themes.save_favourites(path, favourites)
	-- NOTE: wezterm.json_encode_pretty does NOT exist in this wezterm
	-- build; only wezterm.json_encode does. Using the pretty variant
	-- silently failed inside pcall and favourites were never saved.
	local encoder = wezterm.json_encode_pretty or wezterm.json_encode

	if not encoder then
		wezterm.log_error("ThemePreviewer: no JSON encoder available")

		return false
	end

	-- Always encode an array, even when empty. An empty Lua table
	-- encodes as `{}` (an object), which would fail to load back as a
	-- list, so we special-case it.
	local ok, encoded

	if #favourites == 0 then
		ok, encoded = true, "[]"
	else
		ok, encoded = pcall(encoder, favourites)
	end

	if not ok then
		wezterm.log_error("ThemePreviewer: unable to encode favourites")

		return false
	end

	local file = io.open(path, "w")

	if not file then
		wezterm.log_error("ThemePreviewer: unable to write favourites file: " .. path)

		return false
	end

	file:write(encoded)
	file:write("\n")
	file:close()

	return true
end

-----------------------------------------------------------
-- Public API
-----------------------------------------------------------

function Themes.new(theme_rotator, favourites_path)
	local all_themes

	if type(theme_rotator) == "table" and type(theme_rotator.list_themes) == "function" then
		-- If the rotator supports it, make sure its theme state has been
		-- built. Otherwise list_themes() returns an empty list when
		-- apply_to_config() ran in an unexpected order.
		if type(theme_rotator.ensure_initialized) == "function" then
			pcall(theme_rotator.ensure_initialized)
		end

		local ok, result = pcall(theme_rotator.list_themes)

		if ok then
			all_themes = result
		else
			wezterm.log_error("ThemePreviewer: list_themes() raised an error: " .. tostring(result))
		end
	else
		wezterm.log_error("ThemePreviewer: theme_rotator has no list_themes() function")
	end

	if type(all_themes) ~= "table" then
		wezterm.log_error("ThemePreviewer: ThemeRotator.list_themes() " .. "did not return a table")

		all_themes = {}
	end

	all_themes = copy_array(all_themes)

	-- Last-resort fallback: ask wezterm directly. This keeps the
	-- previewer usable even if the rotator failed to initialize.
	if #all_themes == 0 then
		wezterm.log_warn("ThemePreviewer: rotator returned no themes; falling back to builtin schemes")

		for name, _ in pairs(wezterm.color.get_builtin_schemes()) do
			table.insert(all_themes, name)
		end
	end

	table.sort(all_themes)

	local favourites = Themes.load_favourites(favourites_path, all_themes)

	return {
		all = all_themes,
		favourites = favourites,

		mode = "all",

		filter = "",
		filtered = copy_array(all_themes),
	}
end

function Themes.refresh(store)
	table.sort(store.all)

	store.favourites = normalize_favourites(store.favourites, store.all)

	Themes.apply_filter(store)

	return store
end

function Themes.get_active(store)
	if store.mode == "favourites" then
		return store.favourites
	end

	return store.all
end

function Themes.apply_filter(store)
	local source = Themes.get_active(store)
	local filter = string.lower(store.filter or "")

	store.filtered = {}

	for _, theme in ipairs(source) do
		if filter == "" or string.find(string.lower(theme), filter, 1, true) then
			table.insert(store.filtered, theme)
		end
	end

	return store.filtered
end

function Themes.toggle_mode(store)
	if store.mode == "all" then
		store.mode = "favourites"
	else
		store.mode = "all"
	end

	store.filter = ""
	Themes.apply_filter(store)

	return store
end

function Themes.set_filter(store, filter)
	store.filter = filter or ""
	Themes.apply_filter(store)

	return store
end

function Themes.is_favourite(store, theme)
	return contains(store.favourites, theme)
end

function Themes.toggle_favourite(store, theme, path)
	if Themes.is_favourite(store, theme) then
		remove_value(store.favourites, theme)
	else
		table.insert(store.favourites, theme)
	end

	table.sort(store.favourites)

	Themes.save_favourites(path, store.favourites)

	Themes.apply_filter(store)

	return store
end

return Themes
