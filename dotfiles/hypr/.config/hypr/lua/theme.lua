-- Visuals & Theme: Static 'Agency' Palette
-- Default boot mode: Powersaver (0 gaps, 0 rounding, no blur/shadow/animations, 1px border).
-- Toggle live between Powersaver <-> Hypr Mode with SUPER + SHIFT + M (hypr-mode-toggle).

hl.config({
	general = {
		layout = "dwindle",
		gaps_in = 0,
		gaps_out = 0,
		border_size = 1,
		resize_on_border = true,
		col = {
			active_border = { colors = { "rgba(3b82f6ff)", "rgba(11315eff)" }, angle = 45 },
			inactive_border = "rgba(16263fff)",
		},
		snap = {
			enabled = true,
			respect_gaps = true,
			border_overlap = true,
		},
	},

	group = {
		col = {
			border_active = { colors = { "rgba(3b82f6ff)", "rgba(11315eff)" }, angle = 45 },
			border_inactive = "rgba(16263fff)",
			border_locked_active = { colors = { "rgba(c9a227ff)", "rgba(11315eff)" }, angle = 45 },
			border_locked_inactive = "rgba(16263fff)",
		},
	},

	decoration = {
		rounding = 0,
		dim_special = 0.3,
		active_opacity = 1.0,
		inactive_opacity = 1.0,
		fullscreen_opacity = 1.0,
		shadow = {
			enabled = false,
		},
		blur = {
			enabled = false,
			size = 6,
			passes = 3,
			new_optimizations = true,
			ignore_opacity = true,
			xray = false,
			special = true,
		},
	},

	animations = {
		enabled = false,
	},

	dwindle = {
		preserve_split = true,
		force_split = 2,
	},

	master = {
		new_status = "master",
	},

	misc = {
		vrr = 0,
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		force_default_wallpaper = 0,
		anr_missed_pings = 5,
		allow_session_lock_restore = true,
	},

	xwayland = {
		force_zero_scaling = true,
	},
})
