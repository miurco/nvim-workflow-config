-- Pins the enclosing class/function signature at the top while scrolling.
-- Trial: :TSContext toggle
vim.pack.add({ "https://github.com/nvim-treesitter/nvim-treesitter-context" })

require('treesitter-context').setup({
	max_lines = 3,
	trim_scope = 'outer',
	mode = 'cursor',
	separator = '─',
})
