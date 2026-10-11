local h = require('diff.spec.harness')
local diff = require('diff')

h.open('f.txt')
local real = vim.api.nvim_get_current_buf()
local head = h.git('rev-parse --short HEAD')

vim.cmd('DiffOpen HEAD')
h.wait(1500)
local snapshot = vim.api.nvim_get_current_buf()
h.check('opens the file at the revision, read-only, against its parent', { vim.fn.bufname(), h.lines(), vim.bo.modifiable, diff.base(), h.signs() }, { 'f.txt @ ' .. head, 'one TWO three four', false, head .. '^', 1 })

vim.api.nvim_win_set_cursor(0, { 2, 0 })
h.press(' hp')
h.check('the hunk window shows what the commit did', { h.float_title(), h.float_lines() }, { 'hunk 1 of 1 · ' .. head .. ' second ⇄ its parent', { '-two', '+TWO' } })
h.press('u')
h.check('u is refused', h.last_message(), 'read-only buffer')
h.press('q')

vim.cmd('DiffBase v1')
h.wait(1000)
h.check('its base is its own', { diff.base(snapshot), diff.base(real) }, { 'v1', 'HEAD' })

vim.cmd('DiffOpen HEAD')
h.check('reopening reuses the buffer', #vim.fn.getbufinfo({ buflisted = 1 }), 2)

h.press('<Esc>')
h.check('<Esc> returns to the original buffer', { vim.api.nvim_get_current_buf(), vim.api.nvim_buf_is_valid(snapshot) }, { real, false })

h.finish()
