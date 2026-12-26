-- Startup Daemons (UWSM-managed, clean minimal set)

hl.on("hyprland.start", function()
	-- Finalize UWSM session environment for systemd user units & D-Bus
	hl.exec_cmd("uwsm finalize")

	-- Reset runtime mode/sunset state files to match boot defaults (Powersaver + Native)
	hl.exec_cmd("sh -c 'd=\"${XDG_STATE_HOME:-$HOME/.local/state}/hypr-custom\"; mkdir -p \"$d\"; echo powersaver > \"$d/mode\"; echo off > \"$d/sunset\"'")

	-- Cursor
	hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice 24")

	-- Core Wayland Daemons
	hl.exec_cmd("uwsm app -- awww-daemon")
	hl.exec_cmd("sh -c 'sleep 0.5 && awww img \"$HOME/.config/hypr/assets/wallpaper.png\" --transition-type none'")
	hl.exec_cmd("uwsm app -- waybar")
	hl.exec_cmd("uwsm app -- dunst")
	hl.exec_cmd("uwsm app -- hypridle")
	hl.exec_cmd("uwsm app -- hyprsunset")

	-- Clipboard (text + image history + persistence)
	hl.exec_cmd("uwsm app -- wl-paste --type text --watch cliphist store")
	hl.exec_cmd("uwsm app -- wl-paste --type image --watch cliphist store")
	hl.exec_cmd("uwsm app -- wl-clip-persist --clipboard regular")

	-- Tray Applets & Battery Watcher
	hl.exec_cmd("uwsm app -- nm-applet --indicator")
	hl.exec_cmd("uwsm app -- blueman-applet")
	hl.exec_cmd("uwsm app -- udiskie --no-automount --smart-tray")
	hl.exec_cmd("uwsm app -- hypr-battery-notify")
end)
