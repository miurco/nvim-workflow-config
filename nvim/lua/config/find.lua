-- :find backed by fd (honours .gitignore), <leader>f on a selection

vim.o.findfunc = function(arg)
	local files = vim.fn.systemlist({ 'fd', '--type', 'f', '--color', 'never' })
	return arg == '' and files or vim.fn.matchfuzzy(files, arg)
end

-- Visual selection -> ":find <selection>", left open for the live menu
vim.keymap.set('x', '<leader>f', function()
	local region = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = vim.fn.mode() })
	vim.api.nvim_feedkeys(vim.keycode('<Esc>') .. ':find ' .. vim.trim(region[1]), 'n', false)
end, { desc = 'Find selection' })
