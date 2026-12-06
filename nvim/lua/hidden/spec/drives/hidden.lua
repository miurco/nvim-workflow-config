local h = require('diff.spec.harness')
local hidden = require('hidden')

vim.fn.mkdir('zone/.git', 'p')
vim.fn.writefile({ 'needle' }, 'zone/.git/config')
vim.fn.writefile({ 'needle' }, 'zone/.env')
vim.fn.writefile({ 'needle' }, 'zone/plain.txt')

local heard = 0
vim.api.nvim_create_autocmd('User', { pattern = hidden.TOGGLED, callback = function() heard = heard + 1 end })

local function sh(command)
	return vim.fn.systemlist({ 'sh', '-c', command })
end

local function files()
	return sh('cd zone && fd --type f --no-ignore ' .. hidden.fd_sh .. ' | sort')
end

local function files_with_needle()
	return sh('cd zone && rg --files-with-matches --no-ignore ' .. hidden.rg_sh .. ' needle | sort')
end

h.check('hidden files start out of sight', { hidden.shown(), sh(hidden.status_sh) }, { false, { 'off' } })
h.check('off: fd and rg leave dotfiles out', { files(), files_with_needle() }, { { 'plain.txt' }, { 'plain.txt' } })
h.check('off: the editor gives fd no extra flags', hidden.fd_flags(), {})

hidden.toggle()
h.check('toggled from the editor, a picker sees it on', { hidden.shown(), sh(hidden.status_sh) }, { true, { 'on' } })
h.check('on: fd and rg include dotfiles, never .git', { files(), files_with_needle() }, { { '.env', 'plain.txt' }, { '.env', 'plain.txt' } })
h.check('on: the editor passes fd the same flags as a picker does', hidden.fd_flags(), { '--hidden', '--exclude', '.git' })

sh(hidden.toggle_sh)
h.check('toggled from a picker, the editor sees it off', hidden.shown(), false)
sh(hidden.toggle_sh)
h.check('and on again', hidden.shown(), true)
hidden.toggle()
h.check('the editor turns it back off', { hidden.shown(), sh(hidden.status_sh) }, { false, { 'off' } })
h.check('each flip from the editor is announced, so open windows can follow', heard, 2)

vim.fn.delete('zone', 'rf')
h.finish()
