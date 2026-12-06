local h = require('diff.spec.harness')
local fzf = require('fzf')
local hidden = require('hidden')
local rg = require('grep.rg')
local grep = require('grep')

vim.fn.mkdir('src/deep', 'p')
vim.fn.writefile({ 'alpha', 'needle here' }, 'src/deep/file.txt')
vim.fn.writefile({ 'needle too' }, 'src/other.txt')
vim.fn.writefile({ 'needle hidden' }, 'src/.env')
vim.fn.writefile({ 'a.b(c) needle' }, 'src/code.txt')

local CWD = vim.fn.getcwd()
local DEEP = vim.fs.joinpath(CWD, 'src/deep')

local function found(query)
	local command = rg.search:gsub('{q}', function() return vim.fn.shellescape(query) end)
	local lines = vim.tbl_map(h.without_colour, vim.fn.systemlist({ 'sh', '-c', command }))
	table.sort(lines)
	return lines
end

h.check('an empty prompt searches nothing', found(''), {})
h.check('a match is file:line:column:text, case ignored', found('NEEDLE HERE'), { 'src/deep/file.txt:2:1:needle here' })
h.check('hidden off: dotfiles are not searched', found('needle hidden'), {})
hidden.toggle()
h.check('hidden on: dotfiles are searched', found('needle hidden'), { 'src/.env:1:1:needle hidden' })
hidden.toggle()

h.open('f.txt')
fzf.pick = 'src/deep/file.txt:2:8:needle here'
h.press(' /')
h.check('<leader>/ greps the cwd on every keystroke, the float titled with it',
	{ fzf.last().opts.title, fzf.last().opts.cwd, fzf.has('--disabled'), fzf.has('--prompt=grep> '), fzf.has('--bind=change:reload:' .. rg.search) },
	{ 'grep ' .. vim.fn.fnamemodify(CWD, ':~'), CWD, true, true, true })
h.check('the float is the same see-through layer as find',
	{ fzf.last().opts.winblend, fzf.last().opts.winhighlight }, { 10, require('diff.window').STYLE.winhighlight })
h.check('ctrl-h flips the hidden switch that find and the tree share, then says so and searches again',
	{ fzf.bind('ctrl-h'):find(hidden.toggle_sh, 1, true) ~= nil, fzf.bind('ctrl-h'):find(hidden.status_sh, 1, true) ~= nil, vim.endswith(fzf.bind('ctrl-h'), 'reload:' .. rg.search) },
	{ true, true, true })
h.check('the footer shows the line the shortcuts page lists, and whether hidden files are on',
	fzf.bind('start'):find('echo "enter: open / quickfix   tab: mark   ctrl-h: hidden [', 1, true) ~= nil, true)
h.check('one pick jumps to the match', { vim.fn.expand('%:.'), vim.api.nvim_win_get_cursor(0) }, { 'src/deep/file.txt', { 2, 7 } })

fzf.pick = { 'src/deep/file.txt:2:1:needle here', 'src/other.txt:1:1:needle too' }
h.press(' /')
h.check('several picks fill the quickfix list and open the first',
	{ vim.fn.getqflist({ title = 1 }).title, vim.tbl_map(function(item) return vim.fn.fnamemodify(vim.fn.bufname(item.bufnr), ':.') .. ':' .. item.lnum end, vim.fn.getqflist()), vim.fn.expand('%:.') },
	{ 'Grep', { 'src/deep/file.txt:2', 'src/other.txt:1' }, 'src/deep/file.txt' })
vim.cmd.cclose()

h.open('f.txt')
fzf.pick = 'file.txt:2:8:needle here'
grep.open(nil, DEEP)
h.check('in a directory: rg runs there, the title names it, and the pick is opened from it',
	{ fzf.last().opts.cwd, fzf.last().opts.title, vim.fn.expand('%:.'), vim.api.nvim_win_get_cursor(0) },
	{ DEEP, 'grep ' .. vim.fn.fnamemodify(DEEP, ':~'), 'src/deep/file.txt', { 2, 7 } })

fzf.pick = nil
vim.cmd('Grep needle too')
h.check(':Grep starts from its text', fzf.has('--query=needle too'), true)

h.open('src/code.txt')
h.press('viW /')
h.check('visual <leader>/ greps the selection as literal text', fzf.has([[--query=a\.b\(c\)]]), true)
h.press('<Esc>')

vim.fn.delete('src', 'rf')
h.finish()
