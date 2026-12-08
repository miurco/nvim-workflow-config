local h = require('diff.spec.harness')
require('diff')

local KEYS = ']c [c walk   do revert   <leader>hd close'

local function windows()
	return vim.api.nvim_tabpage_list_wins(0)
end

local function lines_in(window)
	return h.lines(vim.api.nvim_win_get_buf(window))
end

local function in_diff_mode()
	return vim.tbl_map(function(window) return vim.wo[window].diff end, windows())
end

vim.fn.writefile({ 'x' }, 'other.txt')
h.open('f.txt')
h.set_lines({ 'one', 'TWO', 'THREE', 'four' })
local disk = vim.api.nvim_get_current_win()

h.press(' hd')
local base = windows()[2]
h.check('<leader>hd puts the base right of the buffer, as the comparison reads, and leaves you in the buffer',
	{ vim.fn.winlayout()[1], windows()[1], vim.api.nvim_get_current_win(), lines_in(base) },
	{ 'row', disk, disk, 'one TWO three four' })
h.check('both windows are in diff mode, the base cannot be edited',
	{ in_diff_mode(), vim.bo[vim.api.nvim_win_get_buf(base)].modifiable }, { { true, true }, false })
h.check('the base window names what it holds and the keys, the line the shortcuts page lists',
	{ vim.wo[base].winbar, h.shortcuts('git', 'side by side'), h.shortcuts('git', 'entry'):find('<leader>hd side by side with the base', 1, true) ~= nil },
	{ ' HEAD%=' .. KEYS .. ' %<', KEYS, true })

vim.cmd('DiffBase v1')
h.wait(800)
h.check('a new base shows in the open window', { lines_in(base), vim.wo[base].winbar }, { 'one two three four', ' v1%=' .. KEYS .. ' %<' })

vim.api.nvim_win_set_cursor(0, { 3, 0 })
h.press('do')
h.check('do reverts the hunk under the cursor to the base', h.lines(), 'one two three four')

h.press(' hd')
h.check('<leader>hd again closes it and leaves diff mode', { #windows(), in_diff_mode() }, { 1, { false } })

h.press(' hd')
vim.api.nvim_set_current_win(windows()[2])
h.press('q')
h.check('q in the base window closes it too', { windows(), in_diff_mode() }, { { disk }, { false } })

h.press(' hd')
vim.cmd.edit('other.txt')
h.wait(500)
h.check('another file in the buffer window: the base window follows it',
	{ #windows(), in_diff_mode(), vim.fn.expand('%'), lines_in(windows()[2]), vim.wo[windows()[2]].winbar },
	{ 2, { true, true }, 'other.txt', '', ' v1%=' .. KEYS .. ' %<' })
h.check('and the file that left is out of the comparison: no filler lines for it', { vim.fn.diff_filler(1), vim.fn.diff_filler(2) }, { 0, 0 })

h.press(' hd')
vim.cmd.buffer('f.txt')
h.check('back in a buffer that left while the base was beside it: no diff mode comes back',
	{ #windows(), in_diff_mode(), vim.wo.scrollbind }, { 1, { false }, false })

vim.cmd.split()
local second = vim.api.nvim_get_current_win()
h.press(' hd')
h.check('it opens beside the window you are in', { #windows(), vim.wo[second].diff, vim.wo[disk].diff }, { 3, true, false })
vim.api.nvim_win_close(second, true)
h.wait(100)
h.check('closing the buffer window closes it', { windows(), in_diff_mode() }, { { disk }, { false } })

h.press(' hd')
vim.cmd.split()
h.press(' hd')
h.check('closing it leaves no window in diff mode, a split of the buffer window included', { #windows(), in_diff_mode() }, { 2, { false, false } })
vim.cmd.only()

local alone = vim.api.nvim_get_current_win()
h.press(' hd')
vim.api.nvim_set_current_win(windows()[2])
h.check('the base window is fixed to its buffer, so a pick never lands in it', vim.wo.winfixbuf, true)
vim.api.nvim_win_close(alone, true)
h.wait(100)
h.check('with the buffer window gone, the last window is a plain one again',
	{ #windows(), in_diff_mode(), vim.wo.winfixbuf, vim.bo.buftype }, { 1, { false }, false, '' })

vim.cmd.enew()
h.press(' hd')
h.check('a buffer with no base says so', { #windows(), h.last_message() }, { 1, 'no base for this buffer' })

vim.cmd('bwipeout! other.txt')
vim.fn.delete('other.txt')
h.finish()
