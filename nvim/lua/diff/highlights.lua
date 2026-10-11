local group = vim.api.nvim_create_augroup('diff.highlights', {})

local M = {}

function M.link(links)
	local function apply()
		for name, to in pairs(links) do
			vim.api.nvim_set_hl(0, name, { link = to, default = true })
		end
	end
	apply()
	vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = apply })
end

return M
