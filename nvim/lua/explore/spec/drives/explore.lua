local h = require('diff.spec.harness')
local explore = require('explore')
local fzf = require('fzf')

vim.fn.mkdir('src/deep', 'p')
vim.fn.writefile({ 'x' }, 'src/deep/file.txt')
vim.fn.writefile({ 'x' }, 'src/other.txt')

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
h.check('/ searches every file under cwd and reveals the pick',
	{ fzf.last().lines, fzf.last().opts.title, h.float_lines(), vim.fn.line('.') },
	{ { 'f.txt', 'src/deep/file.txt', 'src/other.txt' }, 'search ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~'), { 'src/', 'deep/', 'file.txt', 'other.txt', 'f.txt' }, 3 })
h.press('q')

h.finish()
