local h = require('diff.spec.harness')
local diff = require('diff')
local git = require('diff.git')
local fzf = require('fzf')

h.open('f.txt')
local path = vim.api.nvim_buf_get_name(0)
local counts = {}
git.line_history(path, 'HEAD', 2, 2, function(commits) counts.line = #commits end)
git.line_history(path, 'index', 1, 1, function(commits) counts.index = #commits end)
git.line_history(path, 'HEAD', 99, 99, function(commits) counts.out_of_range = #commits end)
git.file_history(path, function(commits) counts.file = #commits end)
h.wait(1500)
h.check('git.lua lists commits for lines, index, out of range and file', counts, { line = 2, index = 1, out_of_range = 0, file = 2 })

h.set_lines({ 'one', 'two!', 'three', 'four' })
vim.api.nvim_win_set_cursor(0, { 2, 0 })
fzf.pick = nil
h.press(' hp')
h.press('h')
h.wait(1000)
h.check('h lists the commits that touched the hunk', { fzf.last().opts.title, #fzf.last().lines, fzf.has_arg('^%-%-expect=ctrl%-o') }, { 'history of lines 2-2 · HEAD', 2, true })

local older = fzf.last().lines[2]:match('^%x+')
fzf.pick, fzf.key = fzf.last().lines[2], ''
h.press(' hp')
h.press('h')
h.wait(1500)
h.check('picking an older commit makes it the base', { diff.base(), h.float_title() }, { older, 'hunk 1 of 1 · disk ⇄ ' .. older .. ' init' })

h.press('q')
vim.cmd('DiffBase HEAD')
h.wait(800)
fzf.pick = nil
h.press(' hh')
h.wait(1000)
h.check('<leader>hh lists the file history with a stat preview', { fzf.last().opts.title, #fzf.last().lines, fzf.has_arg('%-%-stat') }, { 'history of f.txt', 2, true })

fzf.pick, fzf.key = fzf.last().lines[2], 'ctrl-o'
h.press(' hh')
h.wait(1500)
h.check('ctrl-o opens the file at that commit', { vim.fn.bufname(), vim.bo.modifiable, diff.base() }, { 'f.txt @ ' .. older, false, older .. '^' })
h.press('<Esc>')

h.set_lines({ 'one', 'TWO', 'three', 'four', 'new' })
vim.api.nvim_win_set_cursor(0, { 5, 0 })
h.press(' hp')
h.press('h')
h.check('h on an addition has no history', h.last_message(), 'no history, the hunk only adds')

h.finish()
