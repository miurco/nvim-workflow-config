local M = {}

function M.yank(text, regtype)
	regtype = regtype or 'c'
	vim.fn.setreg('"', text, regtype)
	if vim.o.clipboard:find('unnamedplus') then vim.fn.setreg('+', text, regtype) end
end

return M
