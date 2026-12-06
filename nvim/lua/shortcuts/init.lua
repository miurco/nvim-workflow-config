local page = require('shortcuts.page')

local ENTRY = 'entry'
local BLEND = 10
local WIDEST = 110
local LOOK = 'Normal:ShortcutsWindow,FloatBorder:ShortcutsBorder,FloatTitle:ShortcutsBorder,FloatFooter:ShortcutsBorder'

local namespace = vim.api.nvim_create_namespace('shortcuts')
vim.api.nvim_set_hl(0, 'ShortcutsWindow', { default = true, link = 'NormalFloat' })
vim.api.nvim_set_hl(0, 'ShortcutsBorder', { default = true, link = 'FloatBorder' })

local M = {}

local capabilities = {}

local function put(list, name, value)
	for _, known in ipairs(list) do
		if known.name == name then
			known.value = value
			return
		end
	end
	table.insert(list, { name = name, value = value })
end

local function capability(name)
	capabilities[name] = capabilities[name] or { entries = {}, windows = {} }
	return capabilities[name]
end

function M.entry(name, key, does)
	put(capability(name).entries, key, does)
end

function M.window(name, window, keys)
	put(capability(name).windows, window, keys)
end

local function rows(registered)
	local entry = vim.tbl_map(function(known) return known.name .. ' ' .. known.value end, registered.entries)
	local windows = vim.tbl_map(function(known)
		return { label = known.name, shortcuts = vim.split(known.value, page.GAP, { plain = true }) }
	end, registered.windows)
	table.sort(windows, function(a, b) return a.label < b.label end)
	if #entry > 0 then table.insert(windows, 1, { label = ENTRY, shortcuts = entry }) end
	return windows
end

function M.groups()
	local names = vim.tbl_keys(capabilities)
	table.sort(names)
	return vim.tbl_map(function(name) return { name = name, rows = rows(capabilities[name]) } end, names)
end

local function widest(lines)
	local width = 1
	for _, line in ipairs(lines) do
		width = math.max(width, vim.fn.strdisplaywidth(line))
	end
	return width
end

function M.show()
	local shown = page.lines(M.groups(), math.min(WIDEST, vim.o.columns - 8))
	local bufnr = vim.api.nvim_create_buf(false, true)
	vim.bo[bufnr].bufhidden = 'wipe'
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, shown.lines)
	vim.bo[bufnr].modifiable = false
	for _, mark in ipairs(shown.marks) do
		vim.api.nvim_buf_set_extmark(bufnr, namespace, mark.line, mark.from, { end_col = mark.to, hl_group = mark.highlight })
	end

	local width = math.min(widest(shown.lines) + 1, vim.o.columns - 4)
	local height = math.min(#shown.lines, vim.o.lines - 6)
	local window = vim.api.nvim_open_win(bufnr, true, {
		relative = 'editor',
		style = 'minimal',
		border = vim.g.border_style or 'rounded',
		title = ' shortcuts ',
		footer = ' q close ',
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2) - 1,
		col = math.floor((vim.o.columns - width) / 2),
	})
	vim.wo[window].wrap = false
	vim.wo[window].winhighlight = LOOK
	vim.wo[window].winblend = BLEND

	local function close()
		if vim.api.nvim_win_is_valid(window) then vim.api.nvim_win_close(window, true) end
	end

	for _, key in ipairs({ 'q', '<Esc>' }) do
		vim.keymap.set('n', key, close, { buffer = bufnr, nowait = true })
	end
	vim.api.nvim_create_autocmd('BufLeave', { buffer = bufnr, once = true, callback = close })
end

vim.api.nvim_create_user_command('Shortcuts', function() M.show() end, { desc = 'Every registered shortcut, by capability' })
vim.keymap.set('n', '<leader>?', M.show, { desc = 'Shortcuts' })
M.entry('shortcuts', '<leader>?', 'this page')

return M
