-- macOS only. Ghostty exposes its keybind actions to AppleScript; this file
-- drives them through osascript. Same surface as linux.lua: ghostty_action.
local M = {}

local applescript_string

function M.ghostty_action(action, on_done)
	local source = "tell application \"Ghostty\" to perform action " .. applescript_string(action)
		.. " on (focused terminal of selected tab of front window)"
	vim.system({ "osascript", "-e", source }, { text = true, timeout = 10000 }, function(out)
		vim.schedule(function()
			on_done(out.code == 0 and vim.trim(out.stdout or "") == "true", vim.trim(out.stderr or ""))
		end)
	end)
end

-- AppleScript string literal: only backslash and double quote need escaping.
function applescript_string(s)
	return '"' .. s:gsub('[\\"]', '\\%0') .. '"'
end

return M
