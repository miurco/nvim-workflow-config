local fzf = require('fzf')
local register = require('diff.register')
local window = require('diff.window')

local KEYS = '<CR> open file / fold dir   / search   y yank path   q close'

local M = {}

local function entries(directory)
	local names = vim.fn.systemlist({ 'fd', '--max-depth', '1', '--base-directory', directory })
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

local function search(root, on_pick)
	local files = vim.fn.systemlist({ 'fd', '--type', 'f' })
	table.sort(files)
	local opts = vim.tbl_extend('force', window.STYLE, { title = 'search ' .. vim.fn.fnamemodify(root, ':~'), width = 0.6, height = 0.5 })
	fzf.run({ '--layout=reverse', '--prompt=/ ' }, function(selected) on_pick(selected[1]) end, files, opts)
end

function M.open(file)
	local root = vim.fn.getcwd()
	file = file or vim.api.nvim_buf_get_name(0)
	local unfolded = ancestors_within(root, file)
	local source_window, origin = vim.api.nvim_get_current_win(), vim.fn.line('.')
	local title = vim.fn.fnamemodify(root, ':~')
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

	local function chosen()
		return items[vim.fn.line('.')]
	end

	local function toggle(item)
		unfolded[item.path] = not unfolded[item.path] or nil
		items = tree(root, 0, unfolded, {})
		panel.show(origin, lines(), title)
		vim.api.nvim_win_set_cursor(0, { line_of(item.path), 0 })
	end

	local function edit(item)
		panel.close()
		vim.api.nvim_set_current_win(source_window)
		vim.cmd.edit(vim.fn.fnameescape(item.path))
	end

	panel = window.open(source_window, origin, lines(), {
		title = title,
		footer = KEYS,
		keys = {
			['<CR>'] = function() local item = chosen(); if item.dir then toggle(item) else edit(item) end end,
			['/'] = function() panel.close(); search(root, function(path) M.open(vim.fs.joinpath(root, path)) end) end,
			['y'] = function() register.yank(vim.fs.relpath(root, chosen().path)); vim.notify('path yanked') end,
			['q'] = function() panel.close() end,
			['<Esc>'] = function() panel.close() end,
		},
	})
	vim.api.nvim_win_set_cursor(0, { line_of(file), 0 })
end

return M
