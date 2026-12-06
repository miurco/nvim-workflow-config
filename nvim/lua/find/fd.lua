local hidden = require('hidden')

local M = {}

M.every = 'fd --type f --color never ' .. hidden.fd_sh .. ' | sort'
M.matching = M.every .. ' | rg --smart-case --no-line-number --color=always -- {q} 2>/dev/null || true'

return M
