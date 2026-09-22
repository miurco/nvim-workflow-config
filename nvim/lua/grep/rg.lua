-- Shell snippets that drive rg from fzf binds. {q} is fzf's query.
-- Toggled flags live in a state file, so they persist across sessions.

local state = vim.fn.shellescape(vim.fn.stdpath('state') .. '/grep_flags')
local flags = '$(cat ' .. state .. ' 2>/dev/null)'
local hidden = '--hidden --glob !.git'

local M = {}

M.search = '[ -z {q} ] || rg --column --line-number --no-heading --color=always --ignore-case ' .. flags .. ' -- {q} || true'
M.toggle_hidden = ('[ -s %s ] && : > %s || echo %s > %s'):format(state, state, vim.fn.shellescape(hidden), state)
M.hidden_status = ('[ -s %s ] && echo on || echo off'):format(state)

-- Escape rg's regex metacharacters so text is matched verbatim
function M.literal(text)
	return (text:gsub('[%^%$%.%*%+%?%(%)%[%]%{%}%|\\]', '\\%0'))
end

return M
