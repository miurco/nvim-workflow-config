local shortcuts = require('shortcuts')

local KEYS = ']c [c walk   do revert   <leader>hd close'
local NO_BASE = 'no base'
shortcuts.window('git', 'side by side', KEYS)

local M = {}
local views = {}
local left_in_diff_mode = {}

local function literal(text)
	return (text:gsub('%%', '%%%%'))
end

local function fill(view, text, title)
	vim.bo[view.base].modifiable = true
	vim.api.nvim_buf_set_lines(view.base, 0, -1, false, vim.split(text:gsub('\n$', ''), '\n', { plain = true }))
	vim.bo[view.base].modifiable = false
	vim.wo[view.window][0].winbar = ' ' .. literal(title) .. '%=' .. KEYS .. ' %<'
end

local function leave_diff_mode(view)
	local window = vim.iter({ view.disk, view.window }):find(vim.api.nvim_win_is_valid)
	if window then vim.api.nvim_win_call(window, function() vim.cmd('diffoff!') end) end
end

local function compare_only_these_two(view)
	leave_diff_mode(view)
	for _, window in ipairs({ view.window, view.disk }) do vim.api.nvim_win_call(window, vim.cmd.diffthis) end
end

local function point_at(view, bufnr)
	local another = view.of ~= bufnr
	view.of = bufnr
	vim.bo[view.base].filetype = vim.bo[bufnr].filetype
	local text, title = view.base_of(bufnr)
	fill(view, text or '', title or NO_BASE)
	if another then compare_only_these_two(view) end
end

local function forget(tabpage)
	local view = views[tabpage]
	views[tabpage] = nil
	if view then leave_diff_mode(view) end
	return view
end

local function close(tabpage)
	local view = forget(tabpage)
	if not view then return false end
	if vim.api.nvim_win_is_valid(view.window) then vim.wo[view.window][0].winfixbuf = false end
	if vim.api.nvim_buf_is_valid(view.base) then vim.api.nvim_buf_delete(view.base, { force = true }) end
	return true
end

function M.close()
	return close(vim.api.nvim_get_current_tabpage())
end

function M.open(base_of)
	local tabpage, disk = vim.api.nvim_get_current_tabpage(), vim.api.nvim_get_current_win()
	local base = vim.api.nvim_create_buf(false, true)
	vim.bo[base].bufhidden = 'wipe'
	local view = { disk = disk, base = base, base_of = base_of }
	view.window = vim.api.nvim_open_win(base, false, { split = 'right', win = disk })
	vim.wo[view.window][0].winfixbuf = true
	vim.keymap.set('n', 'q', M.close, { buffer = base, nowait = true })
	vim.api.nvim_create_autocmd('BufWipeout', { buffer = base, callback = function() forget(tabpage) end })
	views[tabpage] = view
	point_at(view, vim.api.nvim_win_get_buf(disk))
end

function M.refresh(bufnr)
	for _, view in pairs(views) do
		if view.of == bufnr then point_at(view, bufnr) end
	end
end

local function visit(window, bufnr)
	return window .. ':' .. bufnr
end

local function a_buffer_entered_a_window(event)
	local window = vim.api.nvim_get_current_win()
	local view = views[vim.api.nvim_get_current_tabpage()]
	local beside_the_base = view ~= nil and view.disk == window
	local came_back_in_diff_mode = left_in_diff_mode[visit(window, event.buf)]
	left_in_diff_mode[visit(window, event.buf)] = nil

	if beside_the_base and event.buf ~= view.of then
		left_in_diff_mode[visit(window, view.of)] = true
		point_at(view, event.buf)
	elseif came_back_in_diff_mode and not beside_the_base then
		vim.cmd.diffoff()
	end
end

local function the_buffer_window_closed(event)
	for tabpage, view in pairs(views) do
		if view.disk == tonumber(event.match) then vim.schedule(function() close(tabpage) end) end
	end
end

local group = vim.api.nvim_create_augroup('diff.side_by_side', {})
vim.api.nvim_create_autocmd('BufWinEnter', { group = group, callback = a_buffer_entered_a_window })
vim.api.nvim_create_autocmd('WinClosed', { group = group, callback = the_buffer_window_closed })

return M
