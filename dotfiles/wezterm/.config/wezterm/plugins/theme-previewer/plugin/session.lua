local wezterm = require("wezterm")

local mux = wezterm.mux
local act = wezterm.action

-- Resolve sibling modules relative to this module's own name.
local MODNAME = ...
local ROOT = (type(MODNAME) == "string" and MODNAME:match("^(.*)[%./][^%./]*$")) or "plugins/theme-previewer/plugin"

local function submodule(name)
	return require(ROOT .. "/" .. name)
end

local Themes = submodule("themes")
local Preview = submodule("preview")
local Selector = submodule("selector")

local Session = {
	config = nil,

	active = false,

	theme_rotator = nil,
	options = nil,

	themes = nil,

	origin_window = nil,
	origin_pane = nil,

	selector_window = nil,
	selector_pane = nil,
	selector_mux_window = nil,

	preview = nil,

	selected_index = 1,
	selected_theme = nil,

	page_size = 10,
}

-----------------------------------------------------------
-- Configuration
-----------------------------------------------------------

function Session.configure(config)
	Session.config = config
	Session.theme_rotator = config.theme_rotator
	Session.options = config.options

	Selector.set_session(Session)
end

-----------------------------------------------------------
-- Utility
-----------------------------------------------------------

local function clamp(value, minimum, maximum)
	if value < minimum then
		return minimum
	end

	if value > maximum then
		return maximum
	end

	return value
end

local function get_gui_window(mux_window)
	if not mux_window then
		return nil
	end

	if mux_window.gui_window then
		local ok, gui_window = pcall(function()
			return mux_window:gui_window()
		end)

		if ok and gui_window then
			return gui_window
		end
	end

	if wezterm.gui then
		local ok, gui_window = pcall(function()
			return wezterm.gui.gui_window_for_mux_window(mux_window)
		end)

		if ok and gui_window then
			return gui_window
		end
	end

	return nil
end

local function write_selector(pane, text)
	if not pane then
		return
	end

	-- Draw straight into the terminal emulator.
	--
	-- The previous implementation used pane:send_text(), which writes to
	-- the *stdin of the child process* and relied on `cat` echoing it
	-- back. That is racy and not a rendering API. inject_output() writes
	-- to the emulator directly, so the child process is irrelevant.
	pcall(function()
		pane:inject_output(text)
	end)
end

-----------------------------------------------------------
-- Key-table activation on the selector window
-----------------------------------------------------------

-- Push our modal key table onto the selector GUI window.
--
-- perform_action() on a GuiWindow must be given a *GuiPane*, not the
-- MuxPane that mux.spawn_window() returns. Passing the MuxPane makes
-- WezTerm silently reject the action (it is inside a pcall and the
-- failure is invisible); the table never becomes active and arrow keys
-- fall through to the terminal, echoed as raw escape sequences
-- (^[[B, ^[[A, ...). Resolve the GuiPane via gui_window:active_pane(),
-- which is valid as soon as the GUI window exists.
local function activate_selector_key_table(replace_current, gui_window)
	gui_window = gui_window or Session.selector_window

	if not gui_window then
		return
	end

	local gui_pane = Session.selector_pane

	pcall(function()
		gui_pane = gui_window:active_pane() or Session.selector_pane
	end)

	local ok, err = pcall(function()
		gui_window:perform_action(
			act.ActivateKeyTable({
				name = "theme_previewer",
				one_shot = false,
				replace_current = replace_current or false,
				prevent_fallback = true,
			}),
			gui_pane
		)
	end)

	if not ok then
		wezterm.log_error("ThemePreviewer: failed to activate key table: " .. tostring(err))
	end
end

-----------------------------------------------------------
-- Activate the key table on BOTH the origin window and the
-- selector window.
--
-- WezTerm key tables are per-window: a table pushed onto the
-- origin does nothing while the selector is focused, and vice
-- versa. To make navigation work no matter which window the
-- user is typing in, we push the table onto whichever windows
-- currently exist.
-----------------------------------------------------------

local function activate_key_table_everywhere(replace_current)
	for _, win in ipairs({ Session.origin_window, Session.selector_window }) do
		if win then
			activate_selector_key_table(replace_current, win)
		end
	end
end

-----------------------------------------------------------
-- Clear the key table from every window it may be on.
-----------------------------------------------------------

local function clear_key_table_everywhere()
	for _, win in ipairs({ Session.origin_window, Session.selector_window }) do
		if win then
			local gui_pane = nil

			pcall(function()
				gui_pane = win:active_pane()
			end)

			pcall(function()
				win:perform_action(act.ClearKeyTableStack, gui_pane)
			end)
		end
	end
end

-----------------------------------------------------------
-- When a GUI window attaches, push the key table onto it if it
-- is either our origin or our selector window. The gui-attached
-- event runs in a context where perform_action() on the freshly
-- attached (and focused) window is reliable -- more so than a
-- call_after() timer on an unfocused window.
-----------------------------------------------------------

wezterm.on("gui-attached", function(gui_window)
	if not Session.active then
		return
	end

	local is_ours = false

	pcall(function()
		if gui_window == Session.origin_window or gui_window == Session.selector_window then
			is_ours = true
		end
	end)

	if not is_ours then
		return
	end

	activate_key_table_everywhere(false)
end)

-----------------------------------------------------------
-- Viewport helpers
-----------------------------------------------------------

-- How many theme rows we can draw, based on the pane's real size.
function Session:visible_rows()
	local rows = self.options.selector.height or 30

	if self.selector_pane then
		local ok, dims = pcall(function()
			return self.selector_pane:get_dimensions()
		end)

		if ok and dims and dims.viewport_rows then
			rows = dims.viewport_rows
		end
	end

	-- Reserve rows for the header block, the "more" indicators and the
	-- footer line.
	local usable = rows - 9

	if usable < 3 then
		usable = 3
	end

	return usable
end

-- Compute a scroll window that keeps the selection visible and centred.
function Session:visible_range(rows, count)
	if count <= rows then
		return 1, count
	end

	local half = math.floor(rows / 2)
	local first = self.selected_index - half

	if first < 1 then
		first = 1
	end

	local last = first + rows - 1

	if last > count then
		last = count
		first = last - rows + 1
	end

	return first, last
end

-----------------------------------------------------------
-- Selector rendering
-----------------------------------------------------------

function Session:render()
	if not self.active then
		return
	end

	if not self.selector_pane then
		return
	end

	local store = self.themes
	local visible = store.filtered

	local lines = {}

	-- Hide cursor, reset attributes, clear scrollback and screen, home.
	table.insert(lines, "\x1b[?25l\x1b[0m\x1b[3J\x1b[2J\x1b[H")

	table.insert(lines, "\x1b[1m" .. self.options.title .. "\x1b[0m")

	table.insert(
		lines,
		"Mode: "
			.. store.mode
			.. "    Search: "
			.. (store.filter ~= "" and store.filter or "<none>")
			.. "    "
			.. tostring(#visible)
			.. " themes"
	)

	table.insert(
		lines,
		"\x1b[2m" .. "↑↓/jk navigate  / search  Tab mode  " .. "f favourite  Enter select  Esc cancel" .. "\x1b[0m"
	)

	table.insert(lines, "")

	if #visible == 0 then
		table.insert(lines, "\x1b[31mNo themes found.\x1b[0m")
	else
		-- There are >1000 builtin schemes, so render only a window of
		-- rows around the selection instead of the whole list.
		local rows = self:visible_rows()
		local first, last = self:visible_range(rows, #visible)

		if first > 1 then
			table.insert(lines, "\x1b[2m   ↑ " .. tostring(first - 1) .. " more\x1b[0m")
		end

		for index = first, last do
			local theme = visible[index]
			local star = Themes.is_favourite(store, theme) and "★" or " "
			local line

			if index == self.selected_index then
				line = "\x1b[7m> " .. star .. " " .. theme .. "\x1b[0m"
			else
				line = "  " .. star .. " " .. theme
			end

			table.insert(lines, line)
		end

		if last < #visible then
			table.insert(lines, "\x1b[2m   ↓ " .. tostring(#visible - last) .. " more\x1b[0m")
		end
	end

	table.insert(lines, "")

	if self.selected_theme then
		table.insert(
			lines,
			"Preview: \x1b[1m"
				.. self.selected_theme
				.. "\x1b[0m  \x1b[2m("
				.. tostring(self.selected_index)
				.. "/"
				.. tostring(#visible)
				.. ")\x1b[0m"
		)
	end

	-- inject_output writes to the emulator, so newlines must be CRLF.
	write_selector(self.selector_pane, table.concat(lines, "\r\n") .. "\r\n")
end

-----------------------------------------------------------
-- Selection
-----------------------------------------------------------

function Session:get_selected_theme()
	local visible = self.themes.filtered

	if #visible == 0 then
		return nil
	end

	self.selected_index = clamp(self.selected_index, 1, #visible)

	return visible[self.selected_index]
end

function Session:update_selected_theme()
	local theme = self:get_selected_theme()

	local changed = theme ~= self.selected_theme

	self.selected_theme = theme

	-- Always redraw: the highlight, counters and scroll window can change
	-- even when the theme under the cursor stays the same (e.g. after a
	-- filter change or a favourite toggle).
	self:render()

	if changed and self.preview and theme then
		Preview.update(self.preview, theme)
	end
end

-----------------------------------------------------------
-- Navigation
-----------------------------------------------------------

function Session:move(delta)
	if not self.active then
		return
	end

	local count = #self.themes.filtered

	if count == 0 then
		return
	end

	self.selected_index = clamp(self.selected_index + delta, 1, count)

	self:update_selected_theme()
end

function Session:move_up()
	self:move(-1)
end

function Session:move_down()
	self:move(1)
end

function Session:page_up()
	self:move(-self.page_size)
end

function Session:page_down()
	self:move(self.page_size)
end

function Session:move_home()
	self.selected_index = 1
	self:update_selected_theme()
end

function Session:move_end()
	self.selected_index = #self.themes.filtered
	self:update_selected_theme()
end

-----------------------------------------------------------
-- Search
-----------------------------------------------------------

function Session:set_filter(window, pane, filter)
	if not self.active then
		return
	end

	-- A nil `filter` means the search prompt was cancelled: keep the
	-- previous filter rather than clearing it.
	if filter ~= nil then
		self.themes.filter = filter

		Themes.apply_filter(self.themes)

		self.selected_index = 1
	end

	self:update_selected_theme()

	-------------------------------------------------------
	-- PromptInputLine temporarily takes control of input.
	-- Explicitly reactivate our selector table afterwards.
	-------------------------------------------------------

	-------------------------------------------------------
	-- PromptInputLine temporarily takes control of input.
	-- Explicitly reactivate our selector table afterwards,
	-- on the ORIGIN window (where it lives).
	-------------------------------------------------------

	activate_key_table_everywhere(true)
end

-----------------------------------------------------------
-- Mode
-----------------------------------------------------------

function Session:toggle_mode()
	if not self.active then
		return
	end

	Themes.toggle_mode(self.themes)

	self.selected_index = 1

	self:update_selected_theme()
end

-----------------------------------------------------------
-- Favourites
-----------------------------------------------------------

function Session:toggle_favourite()
	if not self.active then
		return
	end

	local theme = self:get_selected_theme()

	if not theme then
		return
	end

	Themes.toggle_favourite(self.themes, theme, self.options.favourites_file)

	-------------------------------------------------------
	-- When removing the selected theme from favourites
	-- mode, the filtered list can shrink.
	-------------------------------------------------------

	self.selected_index = clamp(self.selected_index, 1, math.max(1, #self.themes.filtered))

	self:update_selected_theme()
end

-----------------------------------------------------------
-- Selector creation
-----------------------------------------------------------

function Session:create_selector()
	local width = self.options.selector.width
	local height = self.options.selector.height

	-- The child process is only a placeholder that keeps the pane alive.
	-- We paint the UI ourselves with pane:inject_output(), so we do NOT
	-- need `cat` (and must not depend on it echoing anything).
	local ok, tab, pane, mux_window = pcall(function()
		return mux.spawn_window({
			args = {
				"sh",
				"-c",
				"exec sleep 2147483647",
			},

			width = width,
			height = height,

			set_environment_variables = {
				WEZTERM_THEME_SELECTOR = "1",
			},
		})
	end)

	if not ok then
		wezterm.log_error("ThemePreviewer: failed to spawn selector window: " .. tostring(tab))

		return false
	end

	if not mux_window then
		return false
	end

	pcall(function()
		mux_window:set_title("Theme Selector")
	end)

	self.selector_pane = pane
	self.selector_mux_window = mux_window

	-------------------------------------------------------
	-- The GUI window can become available a tiny amount
	-- after the mux window is created.
	-------------------------------------------------------

	local attempts = 0

	local function attach_gui()
		if not self.active then
			return
		end

		attempts = attempts + 1

		local gui_window = get_gui_window(self.selector_mux_window)

		if not gui_window then
			if attempts < 40 then
				wezterm.time.call_after(0.05, attach_gui)
			else
				wezterm.log_error("ThemePreviewer: selector GUI window never appeared")
			end

			return
		end

		self.selector_window = gui_window

		pcall(function()
			gui_window:set_config_overrides({
				enable_tab_bar = false,
				hide_tab_bar_if_only_one_tab = true,

				window_background_opacity = 1.0,
				text_background_opacity = 1.0,

				window_padding = {
					left = 2,
					right = 2,
					top = 1,
					bottom = 1,
				},
			})
		end)

		---------------------------------------------------
		-- Focus the selector window so the user types into
		-- the menu directly, then push the key table onto it.
		-- (Activation also happens via the gui-attached event
		-- handler and via activate_key_table_everywhere().)
		---------------------------------------------------

		pcall(function()
			gui_window:focus()
		end)

		activate_key_table_everywhere(false)

		self:render()
	end

	attach_gui()

	return true
end

-----------------------------------------------------------
-- Session startup
-----------------------------------------------------------

function Session:start(window, pane)
	-- Guard against being called with a dot (Session.start(window, pane)),
	-- which would bind `self` to the window object instead of Session.
	if self ~= Session then
		wezterm.log_error("ThemePreviewer: Session:start() called incorrectly (use a colon, not a dot)")

		return
	end

	-------------------------------------------------------
	-- If an existing session exists, don't create another.
	-------------------------------------------------------

	if self.active then
		self:cancel()
		return
	end

	if not self.theme_rotator or not self.options then
		wezterm.log_error(
			"ThemePreviewer: not configured -- call "
				.. "theme_previewer.apply_to_config(config, theme_rotator) "
				.. "in wezterm.lua before using the keybinding"
		)

		return
	end

	-------------------------------------------------------
	-- Build theme store.
	-------------------------------------------------------

	self.themes = Themes.new(self.theme_rotator, self.options.favourites_file)

	if #self.themes.all == 0 then
		window:toast_notification("Theme Previewer", "No themes were returned by Theme Rotator.", nil, 3000)

		return
	end

	-------------------------------------------------------
	-- Session state.
	-------------------------------------------------------

	self.active = true

	self.origin_window = window
	self.origin_pane = pane

	self.selected_index = 1
	self.selected_theme = nil

	-------------------------------------------------------
	-- Activate the modal key table on the ORIGIN window
	-- *now*, while we are still inside the key-event callback.
	--
	-- This is the reliable path: perform_action() runs in a real
	-- key-event context on the currently-focused window (origin).
	-- The selector window we spawn afterwards is never focused, so
	-- pushing the table onto it (or via a call_after()/gui-attached
	-- timer) silently no-ops -- which left arrow keys falling through
	-- to the terminal and echoing as ^[[B / ^[[A.
	--
	-- We paint the selector via inject_output(), so it never needs
	-- focus; keys are intercepted on the origin window and drive the
	-- session through the action callbacks.
	-------------------------------------------------------

	activate_key_table_everywhere(false)

	-------------------------------------------------------
	-- Start preview first.
	-------------------------------------------------------

	-------------------------------------------------------
	-- Start at the theme that is currently in effect, so the
	-- preview opens on something familiar rather than on the
	-- alphabetically-first scheme.
	-------------------------------------------------------

	local current

	local ok, effective = pcall(function()
		return window:effective_config()
	end)

	if ok and effective then
		current = effective.color_scheme
	end

	if current then
		for index, theme in ipairs(self.themes.filtered) do
			if theme == current then
				self.selected_index = index
				break
			end
		end
	end

	local initial_theme = self.themes.filtered[self.selected_index] or self.themes.filtered[1]

	self.selected_theme = initial_theme

	self.preview = Preview.create(self.options.preview, initial_theme)

	if not self.preview then
		self.active = false
		return
	end

	-------------------------------------------------------
	-- Create selector.
	-------------------------------------------------------

	if not self:create_selector() then
		Preview.close(self.preview)

		self.preview = nil
		self.active = false

		window:toast_notification("Theme Previewer", "Unable to create selector window.", nil, 3000)

		return
	end

	self:render()
end

-----------------------------------------------------------
-- Commit
-----------------------------------------------------------

function Session:accept()
	if not self.active then
		return
	end

	local theme = self:get_selected_theme()

	if not theme then
		return
	end

	-------------------------------------------------------
	-- IMPORTANT:
	--
	-- We intentionally apply the theme to the ORIGINAL
	-- window only when the user presses Enter.
	--
	-- Route through the rotator when possible so that its
	-- current_index stays in sync and a later next/prev theme
	-- continues from what we just applied.
	-------------------------------------------------------

	local origin = self.origin_window

	if origin then
		local applied = false

		if self.theme_rotator and type(self.theme_rotator.set_theme) == "function" then
			applied = pcall(self.theme_rotator.set_theme, origin, theme)
		end

		if not applied then
			pcall(function()
				origin:set_config_overrides({ color_scheme = theme })
			end)
		end

		pcall(function()
			origin:toast_notification("Theme Previewer", "Applied: " .. theme, nil, 2000)
		end)
	end

	self:stop()
end

-----------------------------------------------------------
-- Closing
-----------------------------------------------------------

function Session:close_selector()
	local window = self.selector_window or get_gui_window(self.selector_mux_window)
	local pane = self.selector_pane

	if window then
		-- Close the TAB, not the pane: CloseCurrentPane can leave an
		-- empty selector window hanging around.
		local close_pane = pane

		pcall(function()
			close_pane = window:active_pane() or pane
		end)

		pcall(function()
			window:perform_action(act.CloseCurrentTab({ confirm = false }), close_pane)
		end)
	end

	self.selector_window = nil
	self.selector_pane = nil
	self.selector_mux_window = nil
end

function Session:stop()
	if not self.active then
		return
	end

	self.active = false

	local origin = self.origin_window

	-------------------------------------------------------
	-- Remove the modal key table from EVERY window it may be
	-- on (origin and/or selector) BEFORE closing the selector,
	-- otherwise the table can stay on the stack and swallow
	-- keys in whichever window gains focus next.
	-------------------------------------------------------

	clear_key_table_everywhere()

	self:close_selector()

	Preview.close(self.preview)

	self.preview = nil

	self.themes = nil

	self.origin_window = nil
	self.origin_pane = nil

	self.selected_index = 1
	self.selected_theme = nil

	-- Return focus to the window the user started from.
	if origin then
		pcall(function()
			origin:focus()
		end)
	end
end

function Session:cancel()
	self:stop()
end

return Session
