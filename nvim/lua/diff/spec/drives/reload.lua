local h = require('diff.spec.harness')
require('diff')

h.open('f.txt')
vim.cmd('doautocmd FocusGained')
vim.cmd('doautocmd VimEnter')
h.wait(800)
h.check('focus and startup reloads are silent', vim.trim(vim.fn.execute('messages')), '')

h.set_lines({ 'ONE', 'TWO', 'three', 'four' })
vim.cmd('silent write')
h.wait(800)
h.check('a written change shows a sign', h.signs(), 1)

vim.cmd('silent !git -c user.email=spec@diff -c user.name=spec commit -qam third')
h.wait(1500)
h.check('signs clear after :!git commit', h.signs(), 0)

vim.cmd('silent !git reset -q --hard HEAD~1')
h.wait(1500)
h.check('the buffer follows the file after :!git reset', { h.lines(), h.signs() }, { 'one TWO three four', 0 })

h.finish()
