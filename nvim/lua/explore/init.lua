local file_window = require('file_window')
local find = require('find')
local fixed = require('explore.fixed')
local float = require('diff.window')
local grep = require('grep')
local hidden = require('hidden')
local register = require('diff.register')
local shortcuts = require('shortcuts')

local KEYS = '<CR> open file / fold dir   / find   f find in dir   s grep in dir   h hidden   y yank path   q close'
shortcuts.window('explore', 'tree', KEYS)

local M = {}

local followers = {}

local function entries(directory)
	local names = vim.fn.systemlist(vim.list_extend({ 'fd', '--max-depth', '1', '--base-directory', directory }, hidden.fd_flags()))
	table.sort(names, function(a, b)
		local a_dir, b_dir = a:sub(-1) == '/', b:sub(-1) == '/'
		if a_dir ~= b_dir then return a_dir end
		return a < b
	end)
	return names
end

local function tree(directory, depth, unfolded, items)
	for _, name in ipairs(entries(directory)) do
		local item = { text = ('  '):rep(depth) .. name, path = vim.fs.joinpath(directory, (name:gsub('/$', ''))), dir = name:sub(-1) == '/' }
		table.insert(items, item)
		if unfolded[item.path] then tree(item.path, depth + 1, unfolded, items) end
	end
	return items
end

local function ancestors_within(root, path)
	local unfolded = {}
	for directory in vim.fs.parents(path) do
		if #directory <= #root then break end
		unfolded[directory] = true
	end
	return unfolded
end

local function directory_of(item)
	return item.dir and item.path or vim.fs.dirname(item.path)
end

local function step_into_a_file_window()
	local window = file_window.find()
	if window then vim.api.nvim_set_current_win(window) end
end

local function open(host, file)
	step_into_a_file_window()
	local root = vim.fn.getcwd()
	file = file or vim.api.nvim_buf_get_name(0)
	local unfolded = ancestors_within(root, file)
	local source_window, origin = vim.api.nvim_get_current_win(), vim.fn.line('.')
	local drawn_with_hidden = hidden.shown()
	local items = tree(root, 0, unfolded, {})
	if #items == 0 then return vim.notify('nothing in ' .. root) end
	local panel

	local function lines()
		return vim.tbl_map(function(item) return item.text end, items)
	end

	local function line_of(path)
		for index, item in ipairs(items) do
			if item.path == path then return index end
		end
		return 1
	end

	local function title()
		return vim.fn.fnamemodify(root, ':~') .. (hidden.shown() and ' · hidden on' or '')
	end

	local function chosen()
		return items[vim.fn.line('.')]
	end

	local function on_chosen(action)
		return function()
			local item = chosen()
			if item then action(item) end
		end
	end

	local function redraw(path)
		drawn_with_hidden = hidden.shown()
		items = tree(root, 0, unfolded, {})
		panel.show(origin, lines(), title())
		vim.api.nvim_win_set_cursor(0, { line_of(path), 0 })
	end

	local function toggle(item)
		unfolded[item.path] = not unfolded[item.path] or nil
		redraw(item.path)
	end

	local function follow_the_hidden_switch()
		if hidden.shown() == drawn_with_hidden then return end
		local item = chosen()
		redraw(item and item.path)
	end

	local function find_under(directory)
		find.run({ title = 'find ' .. vim.fn.fnamemodify(directory, ':~'), cwd = directory }, function(selected)
			open(host, vim.fs.joinpath(directory, selected[1]))
		end)
	end

	panel = host.open(source_window, origin, lines(), {
		title = title(),
		footer = KEYS,
		keys = {
			['<CR>'] = on_chosen(function(item) if item.dir then toggle(item) else file_window.edit(item.path) end end),
			['/'] = function() find_under(root) end,
			['f'] = on_chosen(function(item) find_under(directory_of(item)) end),
			['s'] = on_chosen(function(item) grep.open(nil, directory_of(item)) end),
			['h'] = hidden.toggle,
			['y'] = on_chosen(function(item) register.yank(vim.fs.relpath(root, item.path)); vim.notify('path yanked') end),
			['q'] = function() panel.close() end,
			['<Esc>'] = function() panel.close() end,
		},
	})
	followers[vim.api.nvim_get_current_buf()] = follow_the_hidden_switch
	vim.api.nvim_win_set_cursor(0, { line_of(file), 0 })
end

local function every_tree_follows_the_hidden_switch()
	for bufnr, follow in pairs(followers) do
		local window = vim.fn.win_findbuf(bufnr)[1]
		if window then vim.api.nvim_win_call(window, follow) else followers[bufnr] = nil end
	end
end

local group = vim.api.nvim_create_augroup('explore.hidden', {})
vim.api.nvim_create_autocmd({ 'TermClose', 'FocusGained' }, { group = group, callback = every_tree_follows_the_hidden_switch })
vim.api.nvim_create_autocmd('User', { group = group, pattern = hidden.TOGGLED, callback = every_tree_follows_the_hidden_switch })

function M.open(file)
	open(float, file)
end

function M.fixed(file)
	open(fixed, file)
end

return M
