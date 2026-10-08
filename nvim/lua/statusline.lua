local diff = require('diff')

local M = {}

local function base_segment(bufnr)
	if not diff.in_repository(bufnr) then return '' end
	local base = diff.base(bufnr)
	if base == 'HEAD' then return '⇄ ' .. base end
	return '%#DiffSignChange#⇄ ' .. base .. '%*'
end

function M.render()
	local bufnr = vim.api.nvim_win_get_buf(vim.g.statusline_winid)
	return table.concat({ '%<%f %m%r', '%=', base_segment(bufnr), '%l:%c ' }, '  ')
end

vim.o.statusline = "%!v:lua.require'statusline'.render()"

return M
