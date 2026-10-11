local h = require('diff.spec.harness')
local diff = require('diff')
local fzf = require('fzf')

h.open('f.txt')
h.set_lines({ 'one', 'TWO', 'three', 'FOUR' })
vim.api.nvim_win_set_cursor(0, { 1, 0 })

h.press(' hp')
h.check('starts against HEAD', h.float_title(), 'hunk 1 of 1 · disk ⇄ HEAD')

fzf.pick = 'v1'
h.press('b')
h.wait(1500)
h.check('b offers the revisions', { fzf.last().opts.title, fzf.last().lines[1], fzf.last().lines[2] }, { 'compare disk with · now HEAD', 'index', 'HEAD' })
h.check('picking a revision reopens the window against it', { h.float_title(), diff.base() }, { 'hunk 2 of 2 · disk ⇄ v1', 'v1' })

h.press('q')
fzf.pick = 'nope'
h.press(' hp')
h.press('b')
h.wait(1000)
h.check('an unknown revision is rejected and the base kept', { diff.base(), h.last_message() }, { 'v1', 'DiffBase: unknown revision nope' })

local branch = h.git('symbolic-ref --short HEAD')
for revision, expected in pairs({ [h.git('rev-parse --short HEAD')] = 'HEAD', [branch] = 'HEAD', index = 'index', v1 = 'v1' }) do
	vim.cmd('DiffBase ' .. revision)
	h.wait(800)
	h.check(':DiffBase ' .. revision .. ' is stored as ' .. expected, diff.base(), expected)
end

h.finish()
