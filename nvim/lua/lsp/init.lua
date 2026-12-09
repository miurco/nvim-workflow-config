local STARTS_WITH_ITS_FILETYPE = {
	'bashls',
	'clangd',
	'docker_language_server',
	'gopls',
	'kotlin_language_server',
	'rust_analyzer',
	'ts_ls',
}

vim.lsp.enable(STARTS_WITH_ITS_FILETYPE)

require('lsp.on_attach')
require('lsp.log')
