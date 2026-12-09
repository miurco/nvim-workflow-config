local h = require('diff.spec.harness')
local fzf = require('fzf')
local STYLE = require('diff.window').STYLE
require('diff')

local KEYS = 'tab: mark   enter: quickfix   ctrl-d ctrl-u: scroll'
local root = h.git('rev-parse --show-toplevel')

local function windows()
	return vim.api.nvim_tabpage_list_wins(0)
end

local function offered()
	return vim.tbl_map(h.without_colour, fzf.last().lines)
end

local function background(red, green, blue)
	return ('\27[48;2;%d;%d;%dm'):format(red, green, blue)
end

local function raw_preview_of(status, relpath)
	local preview = vim.iter(fzf.last().args):find(function(arg) return vim.startswith(arg, '--preview=') end)
	local script = preview:gsub('^%-%-preview=', ''):gsub('{1}', vim.fn.shellescape(status)):gsub('{2}', vim.fn.shellescape(relpath))
	return vim.fn.system({ 'env', 'FZF_PREVIEW_COLUMNS=80', 'sh', '-c', 'cd ' .. vim.fn.shellescape(root) .. ' && ' .. script })
end

local function preview_of(status, relpath)
	return h.without_colour(raw_preview_of(status, relpath))
end

local function quickfix()
	local list = vim.fn.getqflist({ title = 1, items = 1 })
	local files = vim.tbl_map(function(item)
		return { vim.fn.fnamemodify(vim.api.nvim_buf_get_name(item.bufnr), ':t'), item.lnum, item.text }
	end, list.items)
	return { list.title, files }
end

local function shows_the_quickfix_window()
	return vim.iter(windows()):any(function(window) return vim.fn.win_gettype(window) == 'quickfix' end)
end

local function pick(lines)
	vim.cmd('cclose | %bwipeout!')
	fzf.pick = lines
	h.press(' hc')
	h.wait(800)
	fzf.pick = nil
end

fzf.pick = nil
h.press(' hc')
h.wait(800)
h.check('nothing changed: it says so and opens no picker', { #fzf.calls, h.last_message() }, { 0, 'no changes, disk ⇄ HEAD' })

vim.fn.writefile({ 'one', 'TWO', 'three', 'FOUR' }, 'f.txt')
vim.fn.writefile({ 'staged' }, 'staged.txt')
h.git('add staged.txt')
vim.fn.writefile({ 'untracked' }, 'new.txt')

h.press(' hc')
h.wait(800)
h.check('<leader>hc lists what differs from the base, staged or not, and the files git does not know yet',
	{ fzf.last().opts.title, offered(), fzf.last().opts.cwd },
	{ 'changes · disk ⇄ HEAD', { 'M\tf.txt', 'A\tstaged.txt', '?\tnew.txt' }, root })
h.check('the footer shows the line the shortcuts page lists',
	{ fzf.has('--footer=' .. KEYS), h.shortcuts('git', 'changes picker'), h.shortcuts('git', 'entry'):find('<leader>hc changes', 1, true) ~= nil },
	{ true, KEYS, true })
h.check('the preview is the diff against the base, drawn by delta with the line numbers of both sides',
	{ preview_of('M', 'f.txt'):find('4 ⋮%s+│four.-\n%s+⋮%s+4 │FOUR') ~= nil, preview_of('A', 'staged.txt'):find('⋮%s+1 │staged') ~= nil }, { true, true })
h.check('removed and added lines are tinted softly, not in delta\'s own red and green',
	{ raw_preview_of('M', 'f.txt'):find(background(57, 38, 44), 1, true) ~= nil, raw_preview_of('M', 'f.txt'):find(background(33, 48, 43), 1, true) ~= nil,
		raw_preview_of('M', 'f.txt'):find(background(63, 0, 1), 1, true), raw_preview_of('M', 'f.txt'):find(background(0, 40, 0), 1, true) },
	{ true, true, nil, nil })
h.check('and the whole file for one git does not know', preview_of('?', 'new.txt'):find('untracked', 1, true) ~= nil, true)
h.check('tab marks as many files as wanted, ctrl-d and ctrl-u scroll the diff',
	{ fzf.has('--multi'), fzf.has('--bind=ctrl-d:preview-half-page-down,ctrl-u:preview-half-page-up') }, { true, true })
h.check('the float is a see-through layer, like the diff window',
	{ fzf.last().opts.winblend, fzf.last().opts.winhighlight }, { STYLE.winblend, STYLE.winhighlight })

pick({ 'M\tf.txt', '?\tnew.txt' })
h.check('enter sends the marked files to the quickfix list, named after the comparison',
	quickfix(), { 'changes · disk ⇄ HEAD', { { 'f.txt', 1, 'modified' }, { 'new.txt', 1, 'not known to git yet' } } })
h.check('the list is shown and the first file is opened', { shows_the_quickfix_window(), vim.fn.expand('%:t') }, { true, 'f.txt' })

pick('A\tstaged.txt')
h.check('with nothing marked, the file under the cursor goes there alone',
	quickfix(), { 'changes · disk ⇄ HEAD', { { 'staged.txt', 1, 'added' } } })

vim.fn.delete('f.txt')
pick({ 'D\tf.txt', '?\tnew.txt' })
h.check('a file that is gone from disk is left out', quickfix()[2], { { 'new.txt', 1, 'not known to git yet' } })

pick('D\tf.txt')
h.check('and when none of the marked is on disk it says so, and the list stays as it was',
	{ h.last_message(), vim.tbl_map(function(item) return item.text end, vim.fn.getqflist()) },
	{ 'none of the marked files is on disk', { 'not known to git yet' } })
vim.cmd('cclose | %bwipeout!')
vim.fn.writefile({ 'one', 'TWO', 'three', 'FOUR' }, 'f.txt')

vim.cmd('DiffBase index')
h.wait(800)
fzf.pick = nil
h.press(' hc')
h.wait(800)
h.check('against staged, the list is what is not staged yet',
	{ fzf.last().opts.title, offered(), fzf.has_arg("^%-%-preview=.*git diff  %-%- {2} | delta ") },
	{ 'changes · disk ⇄ staged', { 'M\tf.txt', '?\tnew.txt' }, true })
vim.cmd('DiffBase HEAD')
h.wait(800)

vim.cmd('%bwipeout!')
local before = #fzf.calls
vim.api.nvim_exec_autocmds('VimEnter', {})
h.wait(800)
h.check('it never opens by itself, not even started with no file in a repository with changes', #fzf.calls - before, 0)

vim.cmd('%bwipeout!')
h.git('reset -q -- staged.txt')
h.git('checkout -q -- f.txt')
vim.fn.delete('staged.txt')
vim.fn.delete('new.txt')
h.finish()
