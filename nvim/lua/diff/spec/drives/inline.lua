local h = require('diff.spec.harness')
require('diff')

local namespace = vim.api.nvim_create_namespace('diff.inline')

local function marks(bufnr)
	return vim.api.nvim_buf_get_extmarks(bufnr or 0, namespace, 0, -1, { details = true })
end

local function text_of(line)
	return vim.trim(table.concat(vim.tbl_map(function(piece) return piece[1] end, line)))
end

local function removed()
	local shown = {}
	for _, mark in ipairs(marks()) do
		if mark[4].virt_lines then
			table.insert(shown, { mark[2] + 1, mark[4].virt_lines_above and 'above' or 'below', vim.tbl_map(text_of, mark[4].virt_lines) })
		end
	end
	return shown
end

local function tinted()
	local lnums = {}
	for _, mark in ipairs(marks()) do
		if mark[4].hl_group == 'DiffInlineAdded' and mark[4].hl_eol then table.insert(lnums, mark[2] + 1) end
	end
	return lnums
end

local function parts()
	local ranges = {}
	for _, mark in ipairs(marks()) do
		if mark[4].hl_group == 'DiffInlineAddedPart' then table.insert(ranges, { mark[2] + 1, mark[3], mark[4].end_col }) end
	end
	return ranges
end

local function type_lines(lines)
	vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
	vim.cmd('doautocmd TextChanged')
	h.wait(400)
end

vim.fn.writefile({ 'x' }, 'other.txt')
h.open('f.txt')
h.set_lines({ 'one', 'TWO!', 'three', 'four', 'five' })
h.check('nothing is drawn in the buffer until asked', #marks(), 0)

h.press(' hv')
h.check('<leader>hv shows the base line above the line that replaced it',
	removed(), { { 2, 'above', { 'TWO' } } })
h.check('tints the lines that are new or edited', tinted(), { 2, 5 })
h.check('and marks the part of the line that changed', parts(), { { 2, 3, 4 } })
h.check('it is on the shortcuts page', h.shortcuts('git', 'entry'):find('<leader>hv inline view', 1, true) ~= nil, true)

type_lines({ 'one', 'three', 'four' })
h.check('it follows what you type: a deleted line shows below the line it followed',
	{ removed(), tinted() }, { { { 1, 'below', { 'TWO' } } }, {} })

type_lines({ 'TWO', 'three', 'four' })
h.check('a line deleted at the top shows above line 1', removed(), { { 1, 'above', { 'one' } } })

type_lines({ 'one', 'TWO', 'three', 'the fourth' })
vim.cmd('DiffBase v1')
h.wait(800)
h.check('a new base redraws it', removed(), { { 2, 'above', { 'two' } }, { 4, 'above', { 'four' } } })
vim.cmd('DiffBase HEAD')
h.wait(800)

local file = vim.api.nvim_get_current_buf()
vim.cmd.edit('other.txt')
h.wait(500)
h.check('it is on for the buffer you asked in, not for the next one', { #marks(), #marks(file) > 0 }, { 0, true })

vim.cmd.buffer(file)
h.press(' hv')
type_lines({ 'one', 'TWO', 'three', 'again' })
h.check('<leader>hv again takes it away, and typing does not bring it back', #marks(), 0)

type_lines({ 'one', 'TWO', 'three', 'four' })
h.press(' hv')
h.check('with nothing changed it says so', { #marks(), h.last_message() }, { 0, 'no changes, disk ⇄ HEAD' })

vim.cmd.enew()
h.press(' hv')
h.check('a buffer with no base says so', h.last_message(), 'no base for this buffer')

vim.cmd('bwipeout! other.txt')
vim.fn.delete('other.txt')
h.finish()
