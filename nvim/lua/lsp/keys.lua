local shortcuts = require('shortcuts')

local NEOVIM_OWN = {
	{ key = 'K', does = 'what is under the cursor' },
	{ key = 'CTRL-]', does = 'go to the definition' },
	{ key = 'grr', does = 'references' },
	{ key = 'gri', does = 'implementations' },
	{ key = 'grt', does = 'type definition' },
	{ key = 'grn', does = 'rename' },
	{ key = 'gra', does = 'code action' },
	{ key = 'grx', does = 'run the code lens' },
	{ key = 'gO', does = 'symbols of the document' },
	{ key = 'CTRL-S', does = 'signature help, while typing' },
	{ key = 'gq', does = 'format what a motion covers' },
	{ key = ']d [d', does = 'next / previous diagnostic' },
	{ key = 'CTRL-W d', does = 'the diagnostic under the cursor' },
}

local function format_the_document()
	vim.lsp.buf.format({ timeout_ms = 3000 })
end

local function toggle_the_inlay_hints()
	local shown = vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })
	vim.lsp.inlay_hint.enable(not shown, { bufnr = 0 })
end

local OURS = {
	{ key = 'gd', does = 'go to the definition', action = vim.lsp.buf.definition },
	{ key = 'gD', does = 'go to the declaration', action = vim.lsp.buf.declaration },
	{ key = '<leader>f', does = 'format the document', action = format_the_document },
	{ key = '<leader>ws', does = 'search the workspace symbols', action = vim.lsp.buf.workspace_symbol },
	{ key = '<leader>th', does = 'inlay hints, on / off', action = toggle_the_inlay_hints },
}

for _, listed in ipairs(vim.list_extend(vim.deepcopy(NEOVIM_OWN), OURS)) do
	shortcuts.entry('lsp', listed.key, listed.does)
end

local M = {}

function M.set_ours(bufnr)
	for _, ours in ipairs(OURS) do
		vim.keymap.set('n', ours.key, ours.action, { buffer = bufnr, silent = true, desc = ours.does })
	end
end

return M
