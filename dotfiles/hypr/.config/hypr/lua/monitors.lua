-- Monitor layout (synced with nwg-displays)

hl.monitor({
	output = "eDP-1",
	mode = "1920x1080@60.03",
	position = "828x407",
	scale = 1.2,
	vrr = 0,
})

hl.monitor({
	output = "DP-1",
	mode = "3840x2160@60.0",
	position = "2428x0",
	scale = 1.5,
	vrr = 0,
})

-- Fallback for any newly plugged display
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = 1,
})
