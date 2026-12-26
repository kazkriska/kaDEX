-- Window & Layer Rules (Cleaned of Dolphin/Bitwarden/KeePassXC leftovers)

hl.window_rule({
	name = "float_utilities",
	match = {
		class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol-qt|blueman-manager|nm-applet|nm-connection-editor|nwg-look|nwg-displays|qt6ct|kvantummanager|hyprpolkitagent|com\\.gabm\\.satty|org\\.kde\\.ark|hyprland-share-picker|[Xx]dg-desktop-portal-gtk|org\\.freedesktop\\.impl\\.portal\\.desktop\\.(hyprland|gtk)|.*dialog.*)$",
	},
	float = true,
})

hl.window_rule({
	name = "float_1password",
	match = {
		class = "^(1[Pp]assword)$",
	},
	float = true,
	center = true,
})

hl.window_rule({
	name = "float_modals",
	match = {
		title = "^(Open File|Save As.*|Choose Files|File Upload.*|Confirm to replace files|File Operation Progress|Authentication Required|Add Folder to Workspace|Volume Control|Library.*|.*dialog.*)$",
	},
	float = true,
	center = true,
})

hl.window_rule({
	name = "float_pinentry",
	match = {
		class = "^(pinentry-.*)$",
	},
	float = true,
	center = true,
	pin = true,
})

hl.window_rule({
	name = "pip_pinned",
	match = {
		title = "^[Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture.*$",
	},
	float = true,
	pin = true,
	move = "(monitor_w*0.73) (monitor_h*0.72)",
	size = "(monitor_w*0.25) (monitor_h*0.25)",
})

hl.window_rule({
	name = "dropdown_terminal",
	match = {
		class = "^(console-dropdown)$",
	},
	float = true,
	center = true,
	size = "(monitor_w*0.75) (monitor_h*0.60)",
	workspace = "special:console",
})

hl.window_rule({
	name = "xwayland_video_bridge_fix",
	match = {
		class = "^(xwaylandvideobridge)$",
	},
	no_initial_focus = true,
	no_focus = true,
	no_anim = true,
	no_blur = true,
	no_follow_mouse = true,
	max_size = { 1, 1 },
	opacity = 0.0,
	float = true,
	workspace = "special:xwayland_video_bridge silent",
})

-- Layer rules (blur is disabled in Powersaver default and toggled live by hypr-mode-toggle)
hl.layer_rule({
	name = "layer_blur",
	match = { namespace = "^(rofi|notifications|waybar)$" },
	blur = false,
	ignore_alpha = true,
	no_anim = true,
})

hl.layer_rule({
	name = "layer_selection_no_anim",
	match = { namespace = "^(selection)$" },
	no_anim = true,
})
