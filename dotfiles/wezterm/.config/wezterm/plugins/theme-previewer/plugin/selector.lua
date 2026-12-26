local wezterm = require("wezterm")

local act = wezterm.action

local Selector = {}

-----------------------------------------------------------
-- Forward declaration
-----------------------------------------------------------

local Session = nil

-----------------------------------------------------------
-- Session binding
-----------------------------------------------------------

function Selector.set_session(session)
	Session = session
end

-----------------------------------------------------------
-- Helpers
-----------------------------------------------------------

local function callback(name)
	return wezterm.action_callback(function(window, pane)
		if not Session then
			return
		end

		local method = Session[name]

		if method then
			method(Session, window, pane)
		end
	end)
end

-----------------------------------------------------------
-- Key table
-----------------------------------------------------------

function Selector.build_key_table()
	return {
		---------------------------------------------------
		-- Navigation
		---------------------------------------------------

		{
			key = "UpArrow",
			action = callback("move_up"),
		},

		{
			key = "k",
			action = callback("move_up"),
		},

		{
			key = "DownArrow",
			action = callback("move_down"),
		},

		{
			key = "j",
			action = callback("move_down"),
		},

		{
			key = "PageUp",
			action = callback("page_up"),
		},

		{
			key = "PageDown",
			action = callback("page_down"),
		},

		{
			key = "Home",
			action = callback("move_home"),
		},

		{
			key = "End",
			action = callback("move_end"),
		},

		---------------------------------------------------
		-- Search
		---------------------------------------------------

		{
			key = "/",

			-- PromptInputLine takes over input while it is open. Our
			-- key table stays on the stack underneath it, so after the
			-- prompt resolves we re-activate it explicitly (see
			-- Session:set_filter) to be certain we regain control.
			action = act.PromptInputLine({
				description = "Search themes",

				action = wezterm.action_callback(function(window, pane, line)
					if Session then
						-- `line` is nil when the user cancels the prompt.
						Session:set_filter(window, pane, line)
					end
				end),
			}),
		},

		---------------------------------------------------
		-- Mode
		---------------------------------------------------

		{
			key = "Tab",
			action = callback("toggle_mode"),
		},

		---------------------------------------------------
		-- Favourites
		---------------------------------------------------

		{
			key = "f",
			action = callback("toggle_favourite"),
		},

		---------------------------------------------------
		-- Accept
		---------------------------------------------------

		{
			key = "Enter",
			action = callback("accept"),
		},

		{
			key = "Return",
			action = callback("accept"),
		},

		---------------------------------------------------
		-- Cancel
		---------------------------------------------------

		{
			key = "Escape",
			action = callback("cancel"),
		},

		{
			key = "q",
			action = callback("cancel"),
		},
	}
end

return Selector
