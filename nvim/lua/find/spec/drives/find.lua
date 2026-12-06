local h = require('diff.spec.harness')
local fd = require('find.fd')
local fzf = require('fzf')
local hidden = require('hidden')
local STYLE = require('diff.window').STYLE
local find = require('find')

vim.fn.mkdir('app/deep', 'p')
vim.fn.writefile({ 'x' }, 'app/Alpha.kt')
vim.fn.writefile({ 'x' }, 'app/AbstractSingleServiceTest.kt')
vim.fn.writefile({ 'x' }, 'app/deep/beta.kt')
vim.fn.writefile({ 'x' }, 'app/gamma.txt')
vim.fn.writefile({ 'x' }, 'app/.env')

local function matching(regex)
	local command = fd.matching:gsub('{q}', function() return vim.fn.shellescape(regex) end)
	return vim.tbl_map(h.without_colour, vim.fn.systemlist({ 'sh', '-c', command }))
end

h.check('regex: matched against the path relative to cwd', matching([[^app/.*a\.kt$]]), { 'app/Alpha.kt', 'app/deep/beta.kt' })
h.check('regex: alternation and groups reach the matcher', matching([[app/(deep/beta|gamma)\.]]), { 'app/deep/beta.kt', 'app/gamma.txt' })
h.check('regex: lower case ignores case, an upper case letter makes it exact', { matching('app/alpha'), matching('app/ALPHA') }, { { 'app/Alpha.kt' }, {} })
h.check('regex: one that does not parse lists nothing', matching('app/('), {})

local function every()
	return vim.fn.systemlist({ 'sh', '-c', fd.every })
end

h.check('hidden off: dotfiles are not listed, fuzzy or regex', { vim.tbl_contains(every(), 'app/.env'), matching([[\.env$]]) }, { false, {} })
hidden.toggle()
h.check('hidden on: dotfiles are listed, fuzzy or regex', { vim.tbl_contains(every(), 'app/.env'), matching([[\.env$]]) }, { true, { 'app/.env' } })
hidden.toggle()

local function printed_in(mode, key)
	local script = fzf.bind(key):match('%+?transform:(.*)$')
	return vim.fn.system({ 'env', 'FZF_PROMPT=' .. mode, 'sh', '-c', script })
end

local unexpanded = fd.matching:gsub('{q}', '\\{q}')

local function fuzzy(query)
	local scheme = vim.tbl_filter(function(arg) return arg:find('^%-%-scheme=') ~= nil end, fzf.last().args)[1]
	return vim.fn.systemlist({ 'sh', '-c', fd.every .. ' | fzf "$1" --filter="$2"', 'fzf', scheme, query })
end

fzf.pick = 'app/deep/beta.kt'
h.press(' p')
h.check('<leader>p opens fuzzy over every file, titled with the cwd',
	{ fzf.last().opts.title, fzf.last().lines, fzf.has('--prompt=find> '), fzf.has('--disabled'), vim.startswith(fzf.bind('start'), '--bind=start:unbind(change)+'), vim.endswith(fzf.bind('start'), '+reload:' .. fd.every) },
	{ 'find ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~'), nil, true, false, true, true })
h.check('the header shows the line the shortcuts page lists, and whether hidden files are on',
	{ fzf.bind('start'):find('echo "enter: open   tab: mark   ctrl-r: fuzzy / regex   ctrl-h: hidden [', 1, true) ~= nil, fzf.bind('start'):find(hidden.status_sh, 1, true) ~= nil },
	{ true, true })
h.check('ctrl-h flips the hidden switch and says so in the header',
	{ fzf.bind('ctrl-h'):find(hidden.toggle_sh, 1, true) ~= nil, fzf.bind('ctrl-h'):find(hidden.status_sh, 1, true) ~= nil }, { true, true })
h.check('ctrl-h then lists again in the mode you are in',
	{ printed_in('find> ', 'ctrl-h'), printed_in('regex> ', 'ctrl-h') }, { 'reload:' .. fd.every, 'reload:' .. unexpanded })
h.check('ctrl-r from fuzzy: fzf stops matching, the prompt says regex, rg lists on every change',
	printed_in('find> ', 'ctrl-r'), 'disable-search+rebind(change)+change-prompt(regex> )+reload:' .. unexpanded)
h.check('ctrl-r from regex: back to fzf matching over every file',
	printed_in('regex> ', 'ctrl-r'), 'enable-search+unbind(change)+change-prompt(find> )+reload:' .. fd.every)
h.check('the float is a see-through layer, like the diff window',
	{ fzf.last().opts.winblend, fzf.last().opts.winhighlight }, { STYLE.winblend, STYLE.winhighlight })
h.check('fuzzy: a few letters in order find the file', fuzzy('abstrasin'), { 'app/AbstractSingleServiceTest.kt' })
h.check('ctrl-r is bound to switch to regex, which relists on every change',
	{ fzf.has_arg('^%-%-bind=ctrl%-r:transform:'), fzf.has('--bind=change:reload:' .. fd.matching) }, { true, true })
h.check('one pick opens the file', vim.fn.expand('%:.'), 'app/deep/beta.kt')

fzf.pick = { 'app/Alpha.kt', 'app/gamma.txt' }
h.press(' p')
h.check('several picks fill the quickfix list and open the first',
	{ vim.fn.getqflist({ title = 1 }).title, vim.tbl_map(function(item) return vim.fn.bufname(item.bufnr) end, vim.fn.getqflist()), vim.fn.expand('%:.') },
	{ 'Find', { 'app/Alpha.kt', 'app/gamma.txt' }, 'app/Alpha.kt' })
vim.cmd.cclose()

fzf.pick = nil
vim.cmd([[Find ^app/(deep|other)\.kt$]])
h.check(':Find hands its text to the prompt untouched', fzf.has([[--query=^app/(deep|other)\.kt$]]), true)

find.run({ title = 'under a directory', cwd = 'app/deep' }, function() end)
h.check('a caller narrows the picker by naming the directory fzf runs in', fzf.last().opts.cwd, 'app/deep')

vim.fn.delete('app', 'rf')
h.finish()
