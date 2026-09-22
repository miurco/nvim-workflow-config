-- Installed font families, read once from the OS font store via fontconfig.
-- fontconfig indexes the platform's font directories (~/Library/Fonts and
-- /System/Library/Fonts on macOS; ~/.fonts and /usr/share/fonts on Linux),
-- so this file is the same everywhere.
local M = {}

local families

function M.installed()
	if families then return families end
	families = {}
	local out = vim.system(
		{ "fc-list", "--format", "%{family[0]}\n" }, { text = true, timeout = 5000 }
	):wait()
	if out.code ~= 0 then
		vim.notify("Font: fc-list not found; install fontconfig", vim.log.levels.WARN)
		return families
	end
	local seen = {}
	for line in out.stdout:gmatch("[^\n]+") do
		if not seen[line] then
			seen[line] = true
			table.insert(families, line)
		end
	end
	table.sort(families)
	return families
end

return M
