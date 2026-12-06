local hidden = require('hidden')

local M = {}

M.search = '[ -z {q} ] || rg --column --line-number --no-heading --color=always --ignore-case ' .. hidden.rg_sh .. ' -- {q} || true'

function M.literal(text)
	return (text:gsub('[%^%$%.%*%+%?%(%)%[%]%{%}%|\\]', '\\%0'))
end

return M
