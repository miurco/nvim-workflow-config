local h = require('diff.spec.harness')
require('diff')
require('statusline')

local function status() return (vim.api.nvim_eval_statusline(vim.o.statusline, {}).str:gsub('%s+', ' ')) end

h.open('f.txt')
h.check('shows the base', status():find('disk ⇄ HEAD', 1, true) ~= nil, true)

vim.cmd('DiffBase v1')
h.wait(1000)
h.check('shows a changed base', status():find('disk ⇄ v1', 1, true) ~= nil, true)

vim.cmd('DiffBase ' .. h.git('rev-parse --short v1'))
h.wait(1000)
h.check('shows a commit by subject and age', status():match('disk ⇄ %x+ init · .* ago') ~= nil, true)

local outside = vim.fn.tempname()
vim.fn.writefile({ 'plain' }, outside)
h.open(outside)
h.check('shows no base outside a repository', status():find('⇄', 1, true), nil)

vim.cmd('enew')
h.check('an empty buffer is fine', status():find('⇄', 1, true), nil)

h.finish()
