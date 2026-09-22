-- Renders the cmdline and its completion menu centered; behaviour lives in config/cmdline.lua
vim.pack.add({
	"https://github.com/folke/noice.nvim",
	"https://github.com/MunifTanjim/nui.nvim",
})

require('noice').setup({
	cmdline = { view = 'cmdline_popup' },
	popupmenu = { enabled = true, backend = 'nui' },
	messages = { enabled = false },
	notify = { enabled = false },
	lsp = {
		progress = { enabled = false },
		hover = { enabled = false },
		signature = { enabled = false },
		message = { enabled = false },
	},
	views = {
		cmdline_popup = { border = { style = vim.g.border_style } },
		popupmenu = {
			border = { style = 'none', padding = { 0, 1 } },
			win_options = { winblend = vim.o.pumblend },
		},
	},
})

-- noice reuses one nui menu while the cmdline is open, and nui fixes the item
-- width on first mount, so later longer items get truncated. Remount per show.
local popupmenu = require('noice.ui.popupmenu.nui')
local show = popupmenu.show
popupmenu.show = function(state)
	popupmenu.on_hide()
	show(state)
end
