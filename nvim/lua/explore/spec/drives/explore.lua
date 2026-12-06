local h = require('diff.spec.harness')
local explore = require('explore')
local fzf = require('fzf')
local hidden = require('hidden')

vim.fn.mkdir('src/deep', 'p')
vim.fn.writefile({ 'x' }, 'src/deep/file.txt')
vim.fn.writefile({ 'x' }, 'src/other.txt')
vim.fn.writefile({ 'x' }, 'src/.secret')

local CWD = vim.fn.getcwd()

h.open('src/deep/file.txt')
explore.open()
h.check('opens the tree from cwd with the path to the file unfolded, cursor on it',
	{ h.float_lines(), vim.fn.line('.'), h.float_title() },
	{ { 'src/', 'deep/', 'file.txt', 'other.txt', 'f.txt' }, 3, vim.fn.fnamemodify(vim.fn.getcwd(), ':~') })

h.press('y')
h.check('y yanks the path relative to cwd', vim.fn.getreg('"'), 'src/deep/file.txt')

vim.api.nvim_win_set_cursor(0, { 2, 0 })
h.press('<CR>')
h.check('<CR> on a directory folds it, cursor stays on it', { h.float_lines(), vim.fn.line('.') }, { { 'src/', 'deep/', 'other.txt', 'f.txt' }, 2 })

h.press('<CR>')
h.check('<CR> again unfolds it', h.float_lines(), { 'src/', 'deep/', 'file.txt', 'other.txt', 'f.txt' })

vim.api.nvim_win_set_cursor(0, { 5, 0 })
h.press('<CR>')
h.check('<CR> on a file opens it and closes the window', { vim.fn.expand('%:.'), h.float() }, { 'f.txt', nil })

explore.open()
h.check('a file at the root is the cursor line', { h.float_lines(), vim.fn.line('.') }, { { 'src/', 'f.txt' }, 2 })
h.press('q')
h.check('q closes', h.float(), nil)

explore.open()
fzf.pick = 'src/deep/file.txt'
h.press('/')
h.check('/ finds under the cwd and reveals the pick',
	{ fzf.has_arg('^%-%-prompt=find> $'), fzf.last().opts.title, h.float_lines(), vim.fn.line('.') },
	{ true, 'find ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~'), { 'src/', 'deep/', 'file.txt', 'other.txt', 'f.txt' }, 3 })
h.press('q')

explore.open()
vim.api.nvim_win_set_cursor(0, { 1, 0 })
fzf.pick = 'deep/file.txt'
h.press('f')
h.check('f on a directory finds under it only and reveals the pick',
	{ fzf.last().opts.cwd, fzf.last().opts.title, h.float_lines(), vim.fn.line('.') },
	{ vim.fs.joinpath(vim.fn.getcwd(), 'src'), 'find ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~') .. '/src', { 'src/', 'deep/', 'file.txt', 'other.txt', 'f.txt' }, 3 })

fzf.pick = 'file.txt'
h.press('f')
h.check('f on a file finds under the directory that holds it',
	{ fzf.last().opts.cwd, vim.fn.line('.') }, { vim.fs.joinpath(vim.fn.getcwd(), 'src/deep'), 3 })
local footer = vim.api.nvim_win_get_config(h.float()).footer[1][1]
h.check('the footer names the keys that take their directory from the cursor, and the hidden switch',
	{ footer:find('f find in dir', 1, true) ~= nil, footer:find('s grep in dir', 1, true) ~= nil, footer:find('h hidden', 1, true) ~= nil }, { true, true, true })

vim.api.nvim_win_set_cursor(0, { 2, 0 })
h.press('<CR>')
h.press('h')
h.check('h shows hidden files, the title says so, the cursor keeps its line',
	{ h.float_lines(), h.float_title(), vim.fn.line('.') },
	{ { 'src/', 'deep/', '.secret', 'other.txt', 'f.txt' }, vim.fn.fnamemodify(CWD, ':~') .. ' · hidden on', 2 })
h.press('h')
h.check('h again hides them', { h.float_lines(), h.float_title() }, { { 'src/', 'deep/', 'other.txt', 'f.txt' }, vim.fn.fnamemodify(CWD, ':~') })

fzf.pick = 'file.txt:1:1:x'
h.press('s')
h.check('s greps under the directory on the cursor line and opens the pick, the float gone',
	{ fzf.has_arg('^%-%-prompt=grep> $'), fzf.last().opts.cwd, fzf.last().opts.title, vim.fn.expand('%:.'), h.float() },
	{ true, vim.fs.joinpath(CWD, 'src/deep'), 'grep ' .. vim.fn.fnamemodify(vim.fs.joinpath(CWD, 'src/deep'), ':~'), 'src/deep/file.txt', nil })

vim.fn.delete('src/other.txt')
vim.fn.delete('src/deep', 'rf')
vim.cmd.cd('src')
hidden.toggle()
explore.open()
h.press('h')
h.check('a tree left with nothing to show stays open and its keys do no harm',
	{ h.float_lines(), pcall(h.press, '<CR>'), pcall(h.press, 'f'), pcall(h.press, 'y') }, { { '' }, true, true, true })
h.press('q')
vim.cmd.cd('..')

vim.fn.delete('src', 'rf')
h.finish()
