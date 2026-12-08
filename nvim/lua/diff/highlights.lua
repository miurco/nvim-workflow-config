local group = vim.api.nvim_create_augroup('diff.highlights', {})

local M = {}

local function now_and_after_a_colourscheme(apply)
	apply()
	vim.api.nvim_create_autocmd('ColorScheme', { group = group, callback = apply })
end

function M.link(links)
	now_and_after_a_colourscheme(function()
		for name, to in pairs(links) do
			vim.api.nvim_set_hl(0, name, { link = to, default = true })
		end
	end)
end

function M.tint(backgrounds)
	now_and_after_a_colourscheme(function()
		for name, background in pairs(backgrounds) do
			vim.api.nvim_set_hl(0, name, { bg = background, default = true })
		end
	end)
end

return M
