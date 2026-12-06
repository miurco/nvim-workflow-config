local STYLE = require('diff.window').STYLE
local file_window = require('file_window')

local WIDTH = 40
local PADDING = ' '
local LOOK = { wrap = false, winfixwidth = true, winfixbuf = true, winhighlight = STYLE.winhighlight }

local M = {}

local trees = {}

local function literal(text)
	return (text:gsub('%%', '%%%%'))
end

local function tree_of_this_tabpage()
	local tree = trees[vim.api.nvim_get_current_tabpage()]
	if tree and vim.api.nvim_win_is_valid(tree.window) then return tree end
end

local function split()
	local bufnr = vim.api.nvim_create_buf(false, true)
	vim.bo[bufnr].bufhidden = 'wipe'
	local window = vim.api.nvim_open_win(bufnr, true, { split = 'left', win = -1, width = WIDTH, style = 'minimal' })
	for option, value in pairs(LOOK) do
		vim.wo[window][0][option] = value
	end
	local tree = { bufnr = bufnr, window = window }
	trees[vim.api.nvim_get_current_tabpage()] = tree
	return tree
end

local function fill(tree, lines, title)
	vim.bo[tree.bufnr].modifiable = true
	vim.api.nvim_buf_set_lines(tree.bufnr, 0, -1, false, vim.tbl_map(function(line) return PADDING .. line end, lines))
	vim.bo[tree.bufnr].modifiable = false
	vim.wo[tree.window][0].winbar = PADDING .. literal(title)
end

local function in_the_layout(window)
	return vim.fn.win_gettype(window) == ''
end

local function take_the_width_back_from_a_first_neighbour()
	local tree = tree_of_this_tabpage()
	local windows = vim.api.nvim_tabpage_list_wins(0)
	local newest_is_a_neighbour = in_the_layout(math.max(unpack(windows)))
	local was_alone = #vim.tbl_filter(in_the_layout, windows) == 2
	if tree and newest_is_a_neighbour and was_alone then vim.api.nvim_win_set_width(tree.window, WIDTH) end
end

function M.open(_, _, lines, opts)
	local tree = tree_of_this_tabpage() or split()
	vim.api.nvim_set_current_win(tree.window)
	fill(tree, lines, opts.title)
	vim.wo[tree.window][0].statusline = PADDING .. literal(opts.footer) .. '%<'
	for key, action in pairs(opts.keys) do
		vim.keymap.set('n', key, action, { buffer = tree.bufnr, nowait = true })
	end

	local panel = {}

	function panel.close()
		if not vim.api.nvim_win_is_valid(tree.window) then return end
		file_window.enter()
		vim.api.nvim_win_close(tree.window, true)
	end

	function panel.show(_, new_lines, title)
		fill(tree, new_lines, title)
		vim.api.nvim_win_set_cursor(tree.window, { 1, 0 })
	end

	return panel
end

vim.api.nvim_create_autocmd('WinNew', {
	group = vim.api.nvim_create_augroup('explore.fixed', {}),
	callback = take_the_width_back_from_a_first_neighbour,
})

return M
