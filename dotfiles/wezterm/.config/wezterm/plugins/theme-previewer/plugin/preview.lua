-- Theme Previewer :: preview window
--
-- Owns the separate "preview" WezTerm window. The preview process is
-- deliberately dumb: it just sits there (sleep) while we paint content
-- directly into its terminal with pane:inject_output().
--
-- IMPORTANT (this was a real bug):
--   pane:send_text() writes to the *stdin of the child process*. It is
--   NOT a way to draw on the terminal. The old implementation ran
--   `cat` and relied on it echoing our escape codes back. That is
--   fragile, racy (the pane must be fully spawned and stty applied
--   first), and it makes the child process part of the render path.
--
--   pane:inject_output() writes straight into the terminal emulator,
--   which is exactly what we want. So the child process no longer needs
--   to be `cat` at all -- it is just a placeholder that keeps the pane
--   alive.

local wezterm = require("wezterm")

local mux = wezterm.mux
local act = wezterm.action

local Preview = {}

-----------------------------------------------------------
-- Preview process
-----------------------------------------------------------

-- A process that does nothing and never exits. We never send it input
-- and never read its output; it exists only so the pane stays open.
local PREVIEW_COMMAND = {
	"sh",
	"-c",
	"exec sleep 2147483647",
}

-----------------------------------------------------------
-- Demo content
-----------------------------------------------------------

local function build_preview_content(theme)
	local lines = {
		-- Hide cursor, reset attrs, clear scrollback + screen, home.
		"\x1b[?25l\x1b[0m\x1b[3J\x1b[2J\x1b[H",
		"",
		"  \x1b[1mTHEME PREVIEW\x1b[0m",
		"",
		"  Theme: \x1b[1m" .. tostring(theme) .. "\x1b[0m",
		"",
		"  \x1b[2m──────────────────────────────────────────────────────\x1b[0m",
		"",
		"  Normal text    \x1b[1mBold\x1b[0m    \x1b[3mItalic\x1b[0m    \x1b[4mUnderline\x1b[0m    \x1b[7mReverse\x1b[0m",
		"",
		"  \x1b[1mANSI palette\x1b[0m",
		"",
	}

	local names = {
		"Black",
		"Red",
		"Green",
		"Yellow",
		"Blue",
		"Magenta",
		"Cyan",
		"White",
	}

	-- Normal + bright swatches, two columns.
	for i, name in ipairs(names) do
		local normal = string.format("\x1b[%dm███\x1b[0m %-8s", 30 + i - 1, name)
		local bright = string.format("\x1b[%dm███\x1b[0m %s", 90 + i - 1, "Bright " .. name)

		table.insert(lines, "  " .. normal .. "   " .. bright)
	end

	table.insert(lines, "")
	table.insert(lines, "  \x1b[1mBackgrounds\x1b[0m")
	table.insert(lines, "")

	local bg = "  "
	for i = 0, 7 do
		bg = bg .. string.format("\x1b[%dm  %d  \x1b[0m", 40 + i, i)
	end
	table.insert(lines, bg)

	local bgb = "  "
	for i = 0, 7 do
		bgb = bgb .. string.format("\x1b[%dm  %d  \x1b[0m", 100 + i, i)
	end
	table.insert(lines, bgb)

	table.insert(lines, "")
	table.insert(lines, "  \x1b[1mCode\x1b[0m")
	table.insert(lines, "")
	table.insert(lines, "  \x1b[35mlocal\x1b[0m \x1b[34mfunction\x1b[0m \x1b[33mpreview\x1b[0m(\x1b[31mtheme\x1b[0m)")
	table.insert(lines, "      \x1b[35mreturn\x1b[0m { color_scheme = \x1b[32m\"" .. tostring(theme) .. "\"\x1b[0m }")
	table.insert(lines, "  \x1b[34mend\x1b[0m")
	table.insert(lines, "")
	table.insert(lines, "  \x1b[1mMessages\x1b[0m")
	table.insert(lines, "")
	table.insert(lines, "  \x1b[32m[  OK   ]\x1b[0m Theme loaded")
	table.insert(lines, "  \x1b[33m[ WARN  ]\x1b[0m Example warning")
	table.insert(lines, "  \x1b[31m[ ERROR ]\x1b[0m Example error")
	table.insert(lines, "  \x1b[36m[ INFO  ]\x1b[0m Example info")
	table.insert(lines, "")
	table.insert(lines, "  \x1b[2m↑↓/jk navigate · Enter apply · Esc cancel\x1b[0m")
	table.insert(lines, "")

	-- inject_output goes straight to the emulator, so we must use CRLF.
	return table.concat(lines, "\r\n")
end

-----------------------------------------------------------
-- Helpers
-----------------------------------------------------------

local function get_gui_window(mux_window)
	if not mux_window then
		return nil
	end

	local ok, gui_window = pcall(function()
		return mux_window:gui_window()
	end)

	if ok and gui_window then
		return gui_window
	end

	if wezterm.gui and wezterm.gui.gui_window_for_mux_window then
		local ok2, gui_window2 = pcall(function()
			return wezterm.gui.gui_window_for_mux_window(mux_window)
		end)

		if ok2 and gui_window2 then
			return gui_window2
		end
	end

	return nil
end

local function overrides_for(theme)
	return {
		color_scheme = theme,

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
	}
end

local function paint(preview)
	if not preview or not preview.pane then
		return
	end

	pcall(function()
		preview.pane:inject_output(build_preview_content(preview.theme))
	end)
end

-----------------------------------------------------------
-- Public API
-----------------------------------------------------------

function Preview.create(options, theme)
	options = options or {}

	local ok, tab, pane, mux_window = pcall(function()
		return mux.spawn_window({
			args = PREVIEW_COMMAND,

			width = options.width,
			height = options.height,

			position = options.position,

			set_environment_variables = {
				WEZTERM_THEME_PREVIEW = "1",
			},
		})
	end)

	if not ok then
		wezterm.log_error("ThemePreviewer: failed to spawn preview window: " .. tostring(tab))

		return nil
	end

	if not mux_window then
		wezterm.log_error("ThemePreviewer: failed to create preview window")

		return nil
	end

	pcall(function()
		mux_window:set_title("Theme Preview")
	end)

	local preview = {
		tab = tab,
		pane = pane,
		mux_window = mux_window,
		gui_window = nil,

		theme = theme,
	}

	-- The GUI window may not exist for a brief moment after the mux
	-- window is created, so retry a few times before giving up.
	local attempts = 0

	local function attach()
		attempts = attempts + 1

		local gui_window = get_gui_window(preview.mux_window)

		if not gui_window then
			if attempts < 40 then
				wezterm.time.call_after(0.05, attach)
			else
				wezterm.log_warn("ThemePreviewer: preview GUI window never appeared")
			end

			return
		end

		preview.gui_window = gui_window

		pcall(function()
			gui_window:set_config_overrides(overrides_for(preview.theme))
		end)

		paint(preview)
	end

	attach()

	return preview
end

function Preview.update(preview, theme)
	if not preview then
		return
	end

	preview.theme = theme

	local window = preview.gui_window

	if not window then
		window = get_gui_window(preview.mux_window)
		preview.gui_window = window
	end

	if window then
		pcall(function()
			window:set_config_overrides(overrides_for(theme))
		end)
	end

	paint(preview)
end

function Preview.close(preview)
	if not preview then
		return
	end

	-- Closing the *tab* tears down the whole preview window, whereas
	-- CloseCurrentPane can leave an empty window behind.
	local window = preview.gui_window or get_gui_window(preview.mux_window)

	if window then
		-- perform_action() on a GuiWindow must be given a *GuiPane*,
		-- not the MuxPane that mux.spawn_window() returned. Resolve it
		-- from the GUI window so the close actually takes effect.
		local close_pane = preview.pane

		pcall(function()
			close_pane = window:active_pane() or preview.pane
		end)

		pcall(function()
			window:perform_action(act.CloseCurrentTab({ confirm = false }), close_pane)
		end)
	end

	preview.gui_window = nil
	preview.pane = nil
	preview.mux_window = nil
	preview.tab = nil
end

return Preview
