-- Ghostty draws the pixels. Its only font input is its config file, so
-- :Font rewrites the font lines there and asks the running Ghostty to
-- reload. Talking to Ghostty is platform specific and lives in font/os.
local control = require("font.os")

local M = {}

-- Inside tmux TERM_PROGRAM is "tmux"; GHOSTTY_RESOURCES_DIR still names the host.
function M.detect()
	return vim.env.TERM_PROGRAM == "ghostty" or vim.env.GHOSTTY_RESOURCES_DIR ~= nil
end

local function config_path()
	if vim.g.ghostty_config then return vim.g.ghostty_config end
	local base = vim.env.XDG_CONFIG_HOME or vim.fn.expand("~/.config")
	return base .. "/ghostty/config"
end

-- Replace the first `font-family =` / `font-size =` line, or append when
-- missing. Later font-family lines are Ghostty fallbacks and stay untouched.
local function write_font(family, size)
	local path = config_path()
	local lines = vim.fn.filereadable(path) == 1 and vim.fn.readfile(path) or {}
	local wanted = {}
	if family then wanted["font-family"] = '"' .. family .. '"' end
	if size then wanted["font-size"] = size end
	for i, line in ipairs(lines) do
		local key = line:match("^%s*([%w%-]+)%s*=")
		if key and wanted[key] then
			lines[i] = key .. " = " .. wanted[key]
			wanted[key] = nil
		end
	end
	for key, value in pairs(wanted) do
		table.insert(lines, key .. " = " .. value)
	end
	vim.fn.writefile(lines, path)
	return path
end

-- Global: font-family is a Ghostty-wide setting, so every window changes.
function M.apply(family, size)
	local path = write_font(family, size)
	control.ghostty_action("reload_config", function(ok, err)
		if ok then
			vim.notify("Font: wrote " .. path .. " and reloaded Ghostty")
		else
			vim.notify("Font: wrote " .. path .. " but reload failed: " .. err, vim.log.levels.ERROR)
		end
	end)
end

-- Instant and per terminal, no config write.
function M.set_size(size, on_done)
	control.ghostty_action("set_font_size:" .. size, on_done)
end

return M
