local h = require('diff.spec.harness')
vim.o.clipboard = 'unnamedplus'
vim.g.clipboard = { name = 'spec', copy = { ['+'] = function(lines) _G.clip = lines end, ['*'] = function() end }, paste = { ['+'] = function() return _G.clip or {} end, ['*'] = function() return {} end } }
require('diff')

h.open('f.txt')
local head = h.git('rev-parse --short HEAD')

vim.cmd('DiffCommit HEAD')
h.wait(1000)
h.press('p')
h.wait(1000)
local commit_patch = vim.fn.getreg('"')
h.check('p in the commit window writes a format-patch and yanks its path', { vim.fn.fnamemodify(commit_patch, ':t'), vim.fn.filereadable(commit_patch) }, { '0001-second.patch', 1 })
h.check('the path is on the clipboard too', _G.clip, { commit_patch })
h.check('the patch carries the commit', vim.fn.readfile(commit_patch)[4]:match('^Subject: %[PATCH%] second') ~= nil, true)
h.press('q')

h.set_lines({ 'one', 'TWO', 'three', 'FOUR' })
h.press(' hp')
h.press('p')
h.check('an unsaved buffer is refused', h.last_message(), 'write the buffer first, the patch reads the file on disk')
h.press('q')
vim.cmd('silent write')
h.wait(800)
h.press(' hp')
h.press('p')
h.wait(1000)
local working_patch = vim.fn.getreg('"')
local patch_lines = vim.fn.readfile(working_patch)
h.check('p in the hunk window writes the working diff against the base', { vim.fn.fnamemodify(working_patch, ':t'), patch_lines[#patch_lines] }, { 'f.txt.HEAD.patch', '+FOUR' })
h.press('q')

vim.cmd('silent !git checkout -q -- f.txt')
h.wait(1000)
h.press(' hp')
h.check('a clean file has no working patch', h.last_message(), 'no changes against HEAD')

h.finish()
