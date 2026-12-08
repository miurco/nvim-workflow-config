local h = require('diff.spec.harness')
local page = require('shortcuts.page')
local shortcuts = require('shortcuts')

local function names()
	return vim.tbl_map(function(group) return group.name end, shortcuts.groups())
end

local function rows_of(name)
	for _, group in ipairs(shortcuts.groups()) do
		if group.name == name then return group.rows end
	end
end

local function row_of(name, label)
	for _, row in ipairs(rows_of(name)) do
		if row.label == label then return row.shortcuts end
	end
end

local GROUPS = {
	{ name = 'git', rows = {
		{ label = 'entry', shortcuts = { '<leader>hp hunk window', '<leader>hl project log' } },
		{ label = 'hunk window', shortcuts = { '] [ next/prev', 'y yank old', 'u revert' } },
	} },
	{ name = 'find', rows = { { label = 'entry', shortcuts = { '<leader>p find files' } } } },
}

h.check('a group per capability, a row per window, the shortcuts in one column', page.lines(GROUPS, 80).lines, {
	' git',
	'   entry         <leader>hp hunk window   <leader>hl project log',
	'   hunk window   ] [ next/prev   y yank old   u revert',
	'',
	' find',
	'   entry         <leader>p find files',
})
h.check('a row that does not fit goes on under its own shortcuts, never cut', page.lines(GROUPS, 40).lines, {
	' git',
	'   entry         <leader>hp hunk window',
	'                 <leader>hl project log',
	'   hunk window   ] [ next/prev',
	'                 y yank old   u revert',
	'',
	' find',
	'   entry         <leader>p find files',
})
h.check('the capability and the row label are marked for highlighting',
	vim.list_slice(page.lines(GROUPS, 80).marks, 1, 2),
	{ { line = 0, from = 1, to = 4, highlight = 'Title' }, { line = 1, from = 3, to = 8, highlight = 'Comment' } })

h.check('alone, the page knows only its own entry', { names(), rows_of('shortcuts') },
	{ { 'shortcuts' }, { { label = 'entry', shortcuts = { '<leader>? this page' } } } })

require('diff')
require('grep')
require('find')
local explore = require('explore')
h.check('every capability registers itself, listed in alphabetical order', names(), { 'explore', 'find', 'git', 'grep', 'shortcuts' })
h.check('git: its entries first, then a row for each of its windows, in alphabetical order',
	vim.tbl_map(function(row) return row.label end, rows_of('git')),
	{ 'entry', 'changes picker', 'commit window', 'history picker', 'hunk window', 'project log', 'side by side', 'snapshot buffer' })
h.check('an entry is the key and what it opens', row_of('find', 'entry'), { '<leader>p find files' })

h.open('f.txt')
explore.open()
h.check('a window registers the line it shows in its own footer',
	table.concat(row_of('explore', 'tree'), '   '), vim.trim(vim.api.nvim_win_get_config(h.float()).footer[1][1]))
h.press('q')

shortcuts.entry('zeta', '<leader>z', 'first words')
shortcuts.entry('zeta', '<leader>z', 'better words')
shortcuts.entry('zeta', '<leader>y', 'another')
shortcuts.window('zeta', 'zeta window', 'a act   b back')
shortcuts.window('zeta', 'zeta window', 'a act   b back   c close')
shortcuts.window('alpha', 'alpha window', 'x cross')
h.check('registering a key or a window again replaces it', rows_of('zeta'), {
	{ label = 'entry', shortcuts = { '<leader>z better words', '<leader>y another' } },
	{ label = 'zeta window', shortcuts = { 'a act', 'b back', 'c close' } },
})
shortcuts.entry('zeta', '<leader>z <leader>Z', 'a pair')
h.check('a key that starts like another is its own shortcut',
	row_of('zeta', 'entry'), { '<leader>z better words', '<leader>y another', '<leader>z <leader>Z a pair' })
h.check('a capability with no entry has no entry row', rows_of('alpha'), { { label = 'alpha window', shortcuts = { 'x cross' } } })

local file_window = vim.api.nvim_get_current_win()
h.press(' ?')
h.check('<leader>? shows the page in a focused float titled shortcuts',
	{ h.float_title(), vim.api.nvim_get_current_win() == h.float(), h.float_lines() },
	{ 'shortcuts', true, vim.tbl_map(vim.trim, page.lines(shortcuts.groups(), vim.o.columns - 8).lines) })
h.check('the page is read only and names what was registered',
	{ vim.bo.modifiable, vim.tbl_contains(h.float_lines(), 'zeta'), vim.tbl_contains(h.float_lines(), 'git') }, { false, true, true })
h.press('q')
h.check('q closes it and returns to the window it was opened from', { h.float(), vim.api.nvim_get_current_win() }, { nil, file_window })

vim.cmd('Shortcuts')
h.check(':Shortcuts shows it too', h.float_title(), 'shortcuts')
h.press('<Esc>')
h.check('<Esc> closes it', h.float(), nil)

h.finish()
