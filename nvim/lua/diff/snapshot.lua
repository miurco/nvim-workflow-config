local shortcuts = require('shortcuts')

local M = {}

shortcuts.window('git', 'snapshot buffer', 'f files   q back')

function M.create(name, path, text, on_close)
	local bufnr = vim.api.nvim_create_buf(true, true)
	vim.api.nvim_buf_set_name(bufnr, name)
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, vim.split(text:gsub('\n$', ''), '\n', { plain = true }))
	vim.bo[bufnr].modifiable = false
	vim.bo[bufnr].bufhidden = 'wipe'
	vim.bo[bufnr].filetype = vim.filetype.match({ filename = path }) or ''
	for _, key in ipairs({ '<Esc>', 'q' }) do
		vim.keymap.set('n', key, function()
			vim.api.nvim_buf_delete(bufnr, {})
			if on_close then on_close() end
		end, { buffer = bufnr, nowait = true })
	end
	return bufnr
end

return M
