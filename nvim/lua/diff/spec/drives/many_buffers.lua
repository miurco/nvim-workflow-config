local h = require('diff.spec.harness')

local BUFFERS = 60

local running, most_at_once, started = 0, 0, 0
local system = vim.system
vim.system = function(command, opts, on_exit)
	running, started = running + 1, started + 1
	most_at_once = math.max(most_at_once, running)
	return system(command, opts, function(out)
		running = running - 1
		on_exit(out)
	end)
end

require('diff')

local function with_signs()
	return #vim.tbl_filter(function(bufnr) return h.signs(bufnr) > 0 end, vim.api.nvim_list_bufs())
end

for index = 1, BUFFERS do
	vim.fn.writefile({ 'new' }, 'many' .. index .. '.txt')
	vim.cmd.edit('many' .. index .. '.txt')
	vim.cmd('doautocmd BufReadPost')
end
h.wait(3000)
h.check('opening many files never runs more than a few git processes at once', { most_at_once <= 8, running }, { true, 0 })
h.check('and every one of them still gets its signs', with_signs(), BUFFERS)

most_at_once, started = 0, 0
vim.cmd('doautocmd FocusGained')
h.wait(3000)
h.check('re-reading every baseline, as when a picker closes, is bounded the same way',
	{ most_at_once <= 8, started >= BUFFERS, running, with_signs() }, { true, true, 0, BUFFERS })

vim.cmd('silent! %bwipeout!')
for index = 1, BUFFERS do
	vim.fn.delete('many' .. index .. '.txt')
end
h.finish()
