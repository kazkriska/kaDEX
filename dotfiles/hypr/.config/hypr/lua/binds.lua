-- Standalone Keybindings (Direct Native Lua — Zero hyde-shell / hydectl)
-- Every bind includes a structured description picked up automatically by `hypr-keybinds` (SUPER + /).

local MOD = "SUPER"

-- Helper: cycle fullscreen state (normal -> fullscreen -> maximize)
local function cycle_fullscreen()
	local win = hl.get_active_window()
	if not win then
		return
	end
	local cur = tonumber(win.fullscreen) or 0
	local nxt = (cur + 1) % 3
	hl.dispatch(hl.dsp.window.fullscreen_state({
		internal = nxt,
		client = nxt,
		window = win,
	}))
end

-- Helper: move floating window by pixels or swap tiled window by direction
local function move_window(dir, px)
	local lut = { l = { -1, 0 }, r = { 1, 0 }, u = { 0, -1 }, d = { 0, 1 } }
	local m = lut[dir]
	return function()
		local win = hl.get_active_window()
		if not win then
			return
		end
		local args = win.floating and { x = m[1] * px, y = m[2] * px, relative = true } or { direction = dir }
		hl.dispatch(hl.dsp.window.move(args))
	end
end

-- =============================================================================
-- Personal Apps & Modes
-- =============================================================================
hl.bind(MOD .. " + T", hl.dsp.exec_cmd("uwsm app -- wezterm"), { description = "[Apps] Terminal (WezTerm)" })
hl.bind(MOD .. " + B", hl.dsp.exec_cmd("uwsm app -- firefox"), { description = "[Apps] Browser (Firefox)" })
hl.bind(MOD .. " + N", hl.dsp.exec_cmd("uwsm app -- wezterm start -- nvim"), { description = "[Apps] Editor (Neovim)" })
hl.bind(MOD .. " + E", hl.dsp.exec_cmd("uwsm app -- wezterm start -- yazi"), { description = "[Apps] File Manager (Yazi)" })
hl.bind(MOD .. " + O", hl.dsp.exec_cmd("uwsm app -- obsidian"), { description = "[Apps] Notes (Obsidian)" })
hl.bind("CTRL + SHIFT + ESCAPE", hl.dsp.exec_cmd("uwsm app -- wezterm start -- btop"), { description = "[Apps] System Monitor (btop)" })

hl.bind(MOD .. " + ALT + T", hl.dsp.exec_cmd("hypr-dropdown"), { description = "[Apps] Toggle Dropdown Terminal" })
hl.bind(MOD .. " + SHIFT + M", hl.dsp.exec_cmd("hypr-mode-toggle"), { description = "[Modes] Toggle Powersaver / Hypr Mode" })
hl.bind(MOD .. " + ALT + N", hl.dsp.exec_cmd("hypr-sunset-toggle"), { description = "[Modes] Toggle Night Light (hyprsunset)" })

-- =============================================================================
-- Window Management
-- =============================================================================
hl.bind(MOD .. " + Q", hl.dsp.window.close(), { description = "[Window] Close Focused Window" })
hl.bind("ALT + F4", hl.dsp.window.close(), { description = "[Window] Close Focused Window" })
hl.bind(MOD .. " + ALT + F4", hl.dsp.window.kill(), { description = "[Window] Force Kill Focused Window" })
hl.bind(MOD .. " + W", hl.dsp.window.float({ action = "toggle" }), { description = "[Window] Toggle Floating" })
hl.bind("SHIFT + F11", cycle_fullscreen, { description = "[Window] Cycle Fullscreen" })
hl.bind(MOD .. " + SHIFT + F", hl.dsp.exec_cmd("hyprctl dispatch pin"), { description = "[Window] Toggle Pin" })
hl.bind(MOD .. " + G", hl.dsp.group.toggle(), { description = "[Window] Toggle Tabbed Group" })
hl.bind(MOD .. " + CTRL + H", hl.dsp.group.prev(), { description = "[Window] Group Previous Tab" })
hl.bind(MOD .. " + CTRL + L", hl.dsp.group.next(), { description = "[Window] Group Next Tab" })
hl.bind("ALT + P", hl.dsp.window.pseudo(), { description = "[Window] Toggle Pseudotile" })

-- Native Alt+Tab window cycling
hl.bind("ALT + TAB", hl.dsp.exec_cmd("hyprctl dispatch cyclenext && hyprctl dispatch bringactivetotop"), { description = "[Window] Cycle Next Window" })
hl.bind("ALT + SHIFT + TAB", hl.dsp.exec_cmd("hyprctl dispatch cyclenext prev && hyprctl dispatch bringactivetotop"), { description = "[Window] Cycle Previous Window" })

-- Session & Bar
hl.bind(MOD .. " + L", hl.dsp.exec_cmd("hyprlock"), { description = "[Session] Lock Screen" })
hl.bind("CTRL + ALT + DELETE", hl.dsp.exec_cmd("hypr-powermenu"), { description = "[Session] Rofi Power Menu" })
hl.bind(MOD .. " + CTRL + B", hl.dsp.exec_cmd("pkill -SIGUSR1 -x waybar"), { description = "[Session] Toggle Waybar Visibility" })

-- Focus
hl.bind(MOD .. " + Left", hl.dsp.focus({ direction = "left" }), { description = "[Focus] Focus Left" })
hl.bind(MOD .. " + Right", hl.dsp.focus({ direction = "right" }), { description = "[Focus] Focus Right" })
hl.bind(MOD .. " + Up", hl.dsp.focus({ direction = "up" }), { description = "[Focus] Focus Up" })
hl.bind(MOD .. " + Down", hl.dsp.focus({ direction = "down" }), { description = "[Focus] Focus Down" })

-- Resize
hl.bind(MOD .. " + SHIFT + RIGHT", hl.dsp.window.resize({ x = 30, y = 0, relative = true }), { description = "[Resize] Resize Right", repeating = true })
hl.bind(MOD .. " + SHIFT + LEFT", hl.dsp.window.resize({ x = -30, y = 0, relative = true }), { description = "[Resize] Resize Left", repeating = true })
hl.bind(MOD .. " + SHIFT + UP", hl.dsp.window.resize({ x = 0, y = -30, relative = true }), { description = "[Resize] Resize Up", repeating = true })
hl.bind(MOD .. " + SHIFT + DOWN", hl.dsp.window.resize({ x = 0, y = 30, relative = true }), { description = "[Resize] Resize Down", repeating = true })

-- Move
hl.bind(MOD .. " + SHIFT + CONTROL + LEFT", move_window("l", 30), { description = "[Move] Move Window Left", repeating = true })
hl.bind(MOD .. " + SHIFT + CONTROL + RIGHT", move_window("r", 30), { description = "[Move] Move Window Right", repeating = true })
hl.bind(MOD .. " + SHIFT + CONTROL + UP", move_window("u", 30), { description = "[Move] Move Window Up", repeating = true })
hl.bind(MOD .. " + SHIFT + CONTROL + DOWN", move_window("d", 30), { description = "[Move] Move Window Down", repeating = true })

-- Mouse Drag & Resize
hl.bind(MOD .. " + mouse:272", hl.dsp.window.drag(), { description = "[Mouse] Drag Window", mouse = true })
hl.bind(MOD .. " + mouse:273", hl.dsp.window.resize(), { description = "[Mouse] Resize Window", mouse = true })
hl.bind(MOD .. " + Z", hl.dsp.window.drag(), { description = "[Mouse] Hold to Drag Window", mouse = true })
hl.bind(MOD .. " + X", hl.dsp.window.resize(), { description = "[Mouse] Hold to Resize Window", mouse = true })

-- =============================================================================
-- Dwindle Layout Binds
-- =============================================================================
hl.bind(MOD .. " + J", hl.dsp.layout("togglesplit"), { description = "[Dwindle] Toggle Split" })
hl.bind("ALT + J", hl.dsp.layout("togglesplit"), { description = "[Dwindle] Toggle Split" })
hl.bind("ALT + K", hl.dsp.layout("swapsplit"), { description = "[Dwindle] Swap Split Halves" })
hl.bind("ALT + H", hl.dsp.layout("splitratio -0.1"), { description = "[Dwindle] Decrease Split Ratio" })
hl.bind("ALT + L", hl.dsp.layout("splitratio +0.1"), { description = "[Dwindle] Increase Split Ratio" })
hl.bind("ALT + U", hl.dsp.layout("movetoroot"), { description = "[Dwindle] Move Window to Root" })
hl.bind("ALT + Y", hl.dsp.layout("preselect l"), { description = "[Dwindle] Preselect Left/Top" })
hl.bind("ALT + I", hl.dsp.layout("preselect r"), { description = "[Dwindle] Preselect Right/Bottom" })

-- =============================================================================
-- Workspaces (1-10 + Relative + Scratchpad)
-- =============================================================================
for i = 1, 10 do
	local key = (i == 10) and "0" or tostring(i)
	hl.bind(MOD .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "[Workspace] Switch to Workspace " .. i })
	hl.bind(MOD .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "[Workspace] Move Window to Workspace " .. i })
	hl.bind(MOD .. " + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }), { description = "[Workspace] Move Silent to Workspace " .. i })
end

hl.bind(MOD .. " + CONTROL + RIGHT", hl.dsp.focus({ workspace = "r+1" }), { description = "[Workspace] Next Workspace" })
hl.bind(MOD .. " + CONTROL + LEFT", hl.dsp.focus({ workspace = "r-1" }), { description = "[Workspace] Previous Workspace" })
hl.bind(MOD .. " + CONTROL + DOWN", hl.dsp.focus({ workspace = "empty" }), { description = "[Workspace] Nearest Empty Workspace" })
hl.bind(MOD .. " + CONTROL + ALT + RIGHT", hl.dsp.window.move({ workspace = "r+1" }), { description = "[Workspace] Move Window to Next Workspace" })
hl.bind(MOD .. " + CONTROL + ALT + LEFT", hl.dsp.window.move({ workspace = "r-1" }), { description = "[Workspace] Move Window to Prev Workspace" })
hl.bind(MOD .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "[Workspace] Scroll Next Workspace" })
hl.bind(MOD .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "[Workspace] Scroll Prev Workspace" })

hl.bind(MOD .. " + S", hl.dsp.workspace.toggle_special(), { description = "[Scratchpad] Toggle Scratchpad" })
hl.bind(MOD .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special" }), { description = "[Scratchpad] Move to Scratchpad" })
hl.bind(MOD .. " + ALT + S", hl.dsp.window.move({ workspace = "special", follow = false }), { description = "[Scratchpad] Move Silently to Scratchpad" })

-- =============================================================================
-- Rofi Menus & Screenshots
-- =============================================================================
hl.bind(MOD .. " + A", hl.dsp.exec_cmd("pkill -x rofi || rofi -show drun"), { description = "[Rofi] Application Launcher" })
hl.bind(MOD .. " + TAB", hl.dsp.exec_cmd("pkill -x rofi || rofi -show window"), { description = "[Rofi] Window Switcher" })
hl.bind(MOD .. " + V", hl.dsp.exec_cmd("pkill -x rofi || cliphist list | rofi -dmenu -p 'Clipboard' | cliphist decode | wl-copy"), { description = "[Rofi] Clipboard History" })
hl.bind(MOD .. " + SHIFT + K", hl.dsp.exec_cmd("pkill -x rofi || rofi -show calc -modi calc -no-show-match -no-sort"), { description = "[Rofi] Calculator" })
hl.bind(MOD .. " + slash", hl.dsp.exec_cmd("hypr-keybinds"), { description = "[Rofi] Keybind Cheat Sheet" })

hl.bind(MOD .. " + SHIFT + P", hl.dsp.exec_cmd("hyprpicker -an"), { description = "[Capture] Color Picker" })
hl.bind(MOD .. " + P", hl.dsp.exec_cmd("hypr-screenshot snip"), { description = "[Capture] Snip Region (Satty)" })
hl.bind(MOD .. " + CONTROL + P", hl.dsp.exec_cmd("hypr-screenshot freeze"), { description = "[Capture] Freeze & Snip (Satty)" })
hl.bind(MOD .. " + ALT + P", hl.dsp.exec_cmd("hypr-screenshot monitor"), { description = "[Capture] Active Monitor" })
hl.bind("Print", hl.dsp.exec_cmd("hypr-screenshot full"), { description = "[Capture] All Monitors" })

-- =============================================================================
-- Hardware Controls (WirePlumber wpctl, brightnessctl, playerctl)
-- =============================================================================
hl.bind("F10", hl.dsp.exec_cmd("hypr-volume mute"), { description = "[Audio] Toggle Mute", locked = true })
hl.bind("F11", hl.dsp.exec_cmd("hypr-volume down"), { description = "[Audio] Volume Down", locked = true, repeating = true })
hl.bind("F12", hl.dsp.exec_cmd("hypr-volume up"), { description = "[Audio] Volume Up", locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("hypr-volume mute"), { description = "[Audio] Toggle Mute", locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("hypr-volume mic-mute"), { description = "[Audio] Toggle Mic Mute", locked = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("hypr-volume down"), { description = "[Audio] Volume Down", locked = true, repeating = true })
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("hypr-volume up"), { description = "[Audio] Volume Up", locked = true, repeating = true })

hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { description = "[Media] Play / Pause", locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { description = "[Media] Play / Pause", locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { description = "[Media] Next Track", locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { description = "[Media] Previous Track", locked = true })

hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("hypr-brightness up"), { description = "[Display] Brightness Up", locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("hypr-brightness down"), { description = "[Display] Brightness Down", locked = true, repeating = true })
