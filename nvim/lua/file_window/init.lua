local M = {}

local last = {}

local function takes_files(window)
	return vim.api.nvim_win_is_valid(window) and vim.fn.win_gettype(window) == '' and not vim.wo[window].winfixbuf
end

local function new_on_the_far_right()
	local placeholder = vim.api.nvim_create_buf(false, false)
	vim.bo[placeholder].bufhidden = 'wipe'
	return vim.api.nvim_open_win(placeholder, false, { split = 'right', win = -1 })
end

function M.find()
	local tabpage = vim.api.nvim_get_current_tabpage()
	local candidates = { vim.api.nvim_get_current_win(), last[tabpage] }
	vim.list_extend(candidates, vim.api.nvim_tabpage_list_wins(tabpage))
	return vim.iter(candidates):find(takes_files)
end

function M.enter()
	vim.api.nvim_set_current_win(M.find() or new_on_the_far_right())
end

function M.edit(path)
	M.enter()
	vim.cmd.edit(vim.fn.fnameescape(path))
end

vim.api.nvim_create_autocmd('WinEnter', {
	group = vim.api.nvim_create_augroup('file_window', {}),
	callback = function()
		local window = vim.api.nvim_get_current_win()
		if takes_files(window) then last[vim.api.nvim_get_current_tabpage()] = window end
	end,
})

return M
