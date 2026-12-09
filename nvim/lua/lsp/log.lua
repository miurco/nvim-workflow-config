vim.lsp.log.set_level('TRACE')

vim.api.nvim_create_user_command('LspLog', function()
	vim.cmd('tabnew ' .. vim.lsp.log.get_filename())
end, { desc = 'Open LSP log file' })

vim.api.nvim_create_user_command('LspLogPath', function()
	print('LSP log file: ' .. vim.lsp.log.get_filename())
	print('Current log level: TRACE')
end, { desc = 'Show LSP log file path' })
