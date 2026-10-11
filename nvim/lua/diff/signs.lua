local namespace = vim.api.nvim_create_namespace('diff.signs')

local glyphs = {
	add          = { '│', 'DiffSignAdd' },
	change       = { '│', 'DiffSignChange' },
	delete       = { '_', 'DiffSignDelete' },
	topdelete    = { '‾', 'DiffSignDelete' },
	changedelete = { '~', 'DiffSignChange' },
}

require('diff.highlights').link({ DiffSignAdd = 'Added', DiffSignChange = 'Changed', DiffSignDelete = 'Removed' })

local M = {}

function M.clear(bufnr)
	vim.api.nvim_buf_clear_namespace(bufnr, namespace, 0, -1)
end

function M.place(bufnr, signs)
	M.clear(bufnr)
	local last_line = vim.api.nvim_buf_line_count(bufnr)

	for _, sign in ipairs(signs) do
		local glyph = glyphs[sign.kind]
		local within_buffer = sign.lnum >= 1 and sign.lnum <= last_line

		if glyph and within_buffer then
			vim.api.nvim_buf_set_extmark(bufnr, namespace, sign.lnum - 1, 0, {
				sign_text = glyph[1],
				sign_hl_group = glyph[2],
			})
		end
	end
end

return M
