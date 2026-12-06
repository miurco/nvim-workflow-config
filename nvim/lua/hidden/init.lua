local STATE = vim.fn.stdpath('state')
local SWITCH = STATE .. '/hidden'
local FD = { '--hidden', '--exclude', '.git' }
local RG = { '--hidden', '--glob', '!.git' }

vim.fn.mkdir(STATE, 'p')

local switch = vim.fn.shellescape(SWITCH)

local function when_shown(flags)
	return '$([ -s ' .. switch .. ' ] && echo ' .. vim.fn.shellescape(table.concat(flags, ' ')) .. ')'
end

local M = {}

M.TOGGLED = 'HiddenToggled'
M.fd_sh = when_shown(FD)
M.rg_sh = when_shown(RG)
M.status_sh = ('[ -s %s ] && echo on || echo off'):format(switch)
M.toggle_sh = ('[ -s %s ] && : > %s || echo shown > %s'):format(switch, switch, switch)

function M.shown()
	return vim.fn.getfsize(SWITCH) > 0
end

function M.toggle()
	vim.fn.writefile(M.shown() and {} or { 'shown' }, SWITCH)
	vim.api.nvim_exec_autocmds('User', { pattern = M.TOGGLED })
end

function M.fd_flags()
	return M.shown() and FD or {}
end

return M
