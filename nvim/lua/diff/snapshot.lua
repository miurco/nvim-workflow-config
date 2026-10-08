local M = {}

function M.create(name, path, text)
	local bufnr = vim.api.nvim_create_buf(true, true)
	vim.api.nvim_buf_set_name(bufnr, name)
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, vim.split(text:gsub('\n$', ''), '\n', { plain = true }))
	vim.bo[bufnr].modifiable = false
	vim.bo[bufnr].bufhidden = 'wipe'
	vim.bo[bufnr].filetype = vim.filetype.match({ filename = path }) or ''
	return bufnr
end

return M
