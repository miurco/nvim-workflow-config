-- Live fuzzy `:` completion, see :help cmdline-autocompletion
vim.opt.wildoptions:append('fuzzy')
vim.opt.wildmode = 'noselect:lastused,full'

vim.api.nvim_create_autocmd('CmdlineChanged', {
	group = vim.api.nvim_create_augroup('config.cmdline', {}),
	pattern = ':',
	callback = function() vim.fn.wildtrigger() end,
})
