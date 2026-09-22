-- Linux: Ghostty has no scripting interface Neovim can drive, and it does
-- not watch its config file. Actions report as unavailable and name the
-- manual alternative, so a config write still succeeds cleanly.
local M = {}

function M.ghostty_action(action, on_done)
	vim.schedule(function()
		on_done(false, "no Ghostty control channel on Linux for '" .. action
			.. "'; press ctrl+shift+, in Ghostty to reload its config")
	end)
end

return M
