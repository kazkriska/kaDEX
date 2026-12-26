-- Keyboard, mouse, touchpad, and trackpad gestures

hl.config({
	input = {
		kb_options = "ctrl:nocaps",
		accel_profile = "flat",
		numlock_by_default = true,
		touchpad = {
			natural_scroll = true,
			drag_3fg = 0,
		},
	},
})

-- 3-finger horizontal swipe switches workspaces
hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

-- 4-finger swipes move window focus in the swipe direction
for _, dir in ipairs({ "up", "down", "left", "right" }) do
	hl.gesture({
		fingers = 4,
		direction = dir,
		action = function()
			hl.dispatch(hl.dsp.focus({ direction = dir }))
		end,
	})
end
