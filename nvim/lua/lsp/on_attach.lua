local keys = require('lsp.keys')

local function colours_stay_with_treesitter(client)
	client.server_capabilities.semanticTokensProvider = nil
end

local function complete_after_a_trigger_character(client, bufnr)
	if not client:supports_method('textDocument/completion') then return end
	vim.lsp.completion.enable(true, client.id, bufnr, { autotrigger = true })
end

local symbol_highlights = vim.api.nvim_create_augroup('lsp_document_highlight', { clear = false })

local function highlight_the_symbol_under_the_cursor(client, bufnr)
	if not client:supports_method('textDocument/documentHighlight') then return end
	vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
		group = symbol_highlights,
		buffer = bufnr,
		callback = vim.lsp.buf.document_highlight,
	})
	vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
		group = symbol_highlights,
		buffer = bufnr,
		callback = vim.lsp.buf.clear_references,
	})
end

vim.api.nvim_create_autocmd('LspAttach', {
	group = vim.api.nvim_create_augroup('lsp.on_attach', { clear = true }),
	callback = function(event)
		local client = vim.lsp.get_client_by_id(event.data.client_id)
		if not client then return end
		colours_stay_with_treesitter(client)
		complete_after_a_trigger_character(client, event.buf)
		highlight_the_symbol_under_the_cursor(client, event.buf)
		keys.set_ours(event.buf)
	end,
})
