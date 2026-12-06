local h = require('diff.spec.harness')
local explore = require('explore')
local fzf = require('fzf')
local hidden = require('hidden')

vim.fn.mkdir('src/deep', 'p')
vim.fn.writefile({ 'x' }, 'src/deep/file.txt')
vim.fn.writefile({ 'x' }, 'src/other.txt')
vim.fn.writefile({ 'x' }, 'src/.secret')

local UNFOLDED = { 'src/', 'deep/', 'file.txt', 'other.txt', 'f.txt' }

vim.o.laststatus = 3
vim.o.columns = 120

local function tree_lines()
	return vim.tbl_map(vim.trim, vim.api.nvim_buf_get_lines(0, 0, -1, false))
end

local function windows()
	return #vim.api.nvim_list_wins()
end

local function status_line(window)
	return vim.trim(vim.api.nvim_eval_statusline(vim.wo[window].statusline, { winid = window }).str)
end

h.open('src/deep/file.txt')
local file_window = vim.api.nvim_get_current_win()
explore.fixed()
local tree_window = vim.api.nvim_get_current_win()

h.check('fixed is a full-height split on the far left, not a float',
	{ vim.fn.winlayout(), h.float() },
	{ { 'row', { { 'leaf', tree_window }, { 'leaf', file_window } } }, nil })
h.check('it shows the same tree, cursor on the file, the cwd as its title',
	{ tree_lines(), vim.fn.line('.'), vim.trim(vim.wo.winbar) },
	{ UNFOLDED, 3, vim.fn.fnamemodify(vim.fn.getcwd(), ':~') })

h.check('the status line names the keys for the tree and for no other window',
	{ status_line(tree_window):find('f find in dir', 1, true) ~= nil, status_line(file_window):find('f find in dir', 1, true) ~= nil },
	{ true, false })

vim.api.nvim_win_set_cursor(0, { 2, 0 })
h.press('<CR>')
h.check('<CR> on a directory folds it, cursor stays on it', { tree_lines(), vim.fn.line('.') }, { { 'src/', 'deep/', 'other.txt', 'f.txt' }, 2 })

vim.api.nvim_win_set_cursor(0, { 3, 0 })
h.press('<CR>')
h.check('<CR> on a file opens it in the window you came from and the tree stays',
	{ vim.api.nvim_get_current_win(), vim.fn.expand('%:.'), vim.api.nvim_win_is_valid(tree_window), windows() },
	{ file_window, 'src/other.txt', true, 2 })

vim.cmd.edit('src/deep/file.txt')
explore.fixed()
h.check('opening it again from a file moves the same tree to that file',
	{ vim.api.nvim_get_current_win(), windows(), tree_lines(), vim.fn.line('.') },
	{ tree_window, 2, UNFOLDED, 3 })

vim.api.nvim_set_current_win(file_window)
vim.cmd.vsplit()
local second_window = vim.api.nvim_get_current_win()
vim.api.nvim_set_current_win(tree_window)
vim.api.nvim_win_set_cursor(0, { 5, 0 })
h.press('<CR>')
h.check('with several windows the file opens in the one you came from',
	{ vim.api.nvim_get_current_win(), vim.fn.expand('%:.') }, { second_window, 'f.txt' })
vim.cmd.close()

vim.api.nvim_set_current_win(tree_window)
h.press('y')
h.check('y yanks the path relative to cwd', vim.fn.getreg('"'), 'f.txt')

vim.api.nvim_win_set_cursor(0, { 2, 0 })
h.press('<CR>')
fzf.pick = 'src/deep/file.txt'
h.press('/')
h.check('/ reveals the pick in the same tree',
	{ fzf.last().opts.title, vim.api.nvim_get_current_win(), windows(), tree_lines(), vim.fn.line('.') },
	{ 'find ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~'), tree_window, 2, UNFOLDED, 3 })

fzf.pick = nil
h.press('f')
h.check('a picker that is cancelled leaves you in the tree, with no window added', { vim.api.nvim_get_current_win(), windows() }, { tree_window, 2 })

require('shortcuts').show()
h.press('q')
vim.api.nvim_win_set_cursor(0, { 4, 0 })
h.press('<CR>')
h.check('after a float closed over the tree, <CR> still opens the file in the file window',
	{ vim.api.nvim_get_current_win(), vim.fn.expand('%:.'), windows() }, { file_window, 'src/other.txt', 2 })

vim.api.nvim_set_current_win(tree_window)
fzf.pick = 'f.txt'
h.press(' p')
h.check('<leader>p pressed in the tree opens its pick in the file window',
	{ vim.api.nvim_get_current_win(), vim.fn.expand('%:.'), vim.api.nvim_win_get_buf(tree_window) == vim.api.nvim_win_get_buf(file_window) },
	{ file_window, 'f.txt', false })

vim.api.nvim_set_current_win(file_window)
vim.cmd.copen()
vim.api.nvim_set_current_win(tree_window)
vim.api.nvim_win_set_cursor(0, { 4, 0 })
h.press('<CR>')
h.check('the quickfix window is not where the file goes',
	{ vim.api.nvim_get_current_win(), vim.fn.expand('%:.'), vim.fn.getqflist({ winid = 1 }).winid ~= 0 }, { file_window, 'src/other.txt', true })
vim.cmd.cclose()
vim.api.nvim_set_current_win(tree_window)

h.press('h')
h.check('h shows hidden files in the fixed tree too', { tree_lines(), vim.trim(vim.wo.winbar) },
	{ { 'src/', 'deep/', 'file.txt', '.secret', 'other.txt', 'f.txt' }, vim.fn.fnamemodify(vim.fn.getcwd(), ':~') .. ' · hidden on' })
explore.open()
h.press('h')
h.check('h in the float turns them off in the fixed tree behind it as well',
	{ vim.api.nvim_win_call(tree_window, tree_lines), vim.trim(vim.wo[tree_window].winbar) }, { UNFOLDED, vim.fn.fnamemodify(vim.fn.getcwd(), ':~') })
h.press('q')
vim.api.nvim_set_current_win(tree_window)

vim.api.nvim_set_current_win(file_window)
vim.cmd.edit('f.txt')
vim.api.nvim_set_current_win(tree_window)
vim.api.nvim_win_set_cursor(0, { 3, 0 })
fzf.pick = 'file.txt:1:1:x'
h.press('s')
h.check('s greps under the directory of the cursor line; the pick opens in the window you came from and the tree stays',
	{ fzf.last().opts.cwd, vim.api.nvim_get_current_win(), vim.fn.expand('%:.'), vim.api.nvim_win_is_valid(tree_window), windows() },
	{ vim.fs.joinpath(vim.fn.getcwd(), 'src/deep'), file_window, 'src/deep/file.txt', true, 2 })
vim.fn.system({ 'sh', '-c', hidden.toggle_sh })
vim.cmd('doautocmd FocusGained')
h.check('hidden switched on elsewhere: the tree follows without taking the focus',
	{ vim.api.nvim_win_call(tree_window, tree_lines), vim.trim(vim.wo[tree_window].winbar), vim.api.nvim_get_current_win() },
	{ { 'src/', 'deep/', 'file.txt', '.secret', 'other.txt', 'f.txt' }, vim.fn.fnamemodify(vim.fn.getcwd(), ':~') .. ' · hidden on', file_window })
vim.fn.system({ 'sh', '-c', hidden.toggle_sh })
vim.cmd('doautocmd FocusGained')
h.check('and switched off again', vim.api.nvim_win_call(tree_window, tree_lines), UNFOLDED)
vim.api.nvim_set_current_win(tree_window)

explore.fixed()
h.check('opening it from inside the tree keeps the file it came from',
	{ vim.api.nvim_get_current_win(), windows(), vim.fn.line('.') }, { tree_window, 2, 3 })

explore.open()
h.check('the float opens from inside the fixed tree, over the file window',
	{ vim.api.nvim_win_get_config(h.float()).win, vim.api.nvim_win_is_valid(tree_window) }, { file_window, true })
h.check('the fixed tree names the same keys as the float does in its footer',
	status_line(tree_window), vim.trim(vim.api.nvim_win_get_config(h.float()).footer[1][1]))
local narrow = vim.api.nvim_eval_statusline(vim.wo[tree_window].statusline, { winid = tree_window, maxwidth = 40 }).str
h.check('on a screen too narrow for the keys, the end is cut and the first keys stay',
	{ vim.startswith(narrow, ' <CR> open file / fold dir'), narrow:sub(-1) }, { true, '>' })
explore.fixed()
h.check('fixed from inside the float closes the float and returns to the fixed tree',
	{ h.float(), vim.api.nvim_get_current_win() }, { nil, tree_window })

vim.api.nvim_win_close(file_window, true)
vim.api.nvim_win_set_cursor(0, { 4, 0 })
h.press('<CR>')
h.check('alone on the screen it opens the file beside itself and keeps its width',
	{ vim.fn.winlayout()[2][1], vim.fn.expand('%:.'), vim.api.nvim_win_get_width(tree_window) },
	{ { 'leaf', tree_window }, 'src/other.txt', 40 })
h.check('the window beside it has none of the look of the tree', { vim.wo.winhighlight, vim.wo.wrap, vim.wo.winfixbuf }, { '', true, false })

vim.cmd.tabnew()
vim.cmd.edit('f.txt')
explore.fixed()
local second_tree = vim.api.nvim_get_current_win()
h.check('each tabpage has its own fixed tree',
	{ second_tree ~= tree_window, vim.api.nvim_win_get_tabpage(second_tree) == vim.api.nvim_get_current_tabpage(), vim.api.nvim_win_is_valid(tree_window), vim.fn.line('.') },
	{ true, true, true, 2 })
vim.cmd.tabclose()

vim.api.nvim_set_current_win(tree_window)
vim.cmd.only()
h.press('q')
h.check('q on a tree that is alone closes it and leaves an empty window, no error',
	{ vim.api.nvim_win_is_valid(tree_window), windows(), vim.fn.win_gettype(0), vim.api.nvim_buf_get_name(0) }, { false, 1, '', '' })

vim.fn.delete('src', 'rf')
h.finish()
