-- ═══════════════════════════════════════════════════════════
-- LEADER KEY
-- ═══════════════════════════════════════════════════════════
-- Set leader to <Space> - must be done before any keymaps are defined
-- Changed from backslash to avoid conflict with tmux prefix key
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- add to cwd ** so that it could find recursively without specifying the relative path 
vim.opt.path:append({"**", "/usr/include", vim.fn.stdpath('config') .. "/**"})

-- Sync clipboard between OS and Neovim. See `:help 'clipboard'`
vim.opt.clipboard = "unnamedplus"

-- grep options
vim.opt.grepprg = "rg --vimgrep --smart-case"
vim.opt.grepformat = "%f:%l:%c:%m"
	-- %f - filename where the match was found
	-- %l - line number of the match
	-- %c - column number of the match
	-- %m - text of the matched line


-- fold options
vim.opt.foldmethod='indent'
	-- za : Toggle the fold under the cursor (open if closed, close if open).
	-- zR : Open all folds in the file.
	-- zM : Close all folds in the file.
	-- zc : Close the fold under the cursor.
	-- zo : Open the fold under the cursor.


vim.opt.foldlevel=99

vim.opt.termguicolors = true
vim.opt.hlsearch = false -- Disable search highlighting

-- Global UI preferences
vim.g.border_style = 'rounded' -- Options: 'rounded', 'single', 'double', 'shadow', 'none'

-- Faster CursorHold events (default is 4000ms)
-- Used for LSP document highlights and other CursorHold triggers, and not only. It's a global config/option
vim.opt.updatetime = 300 -- 300ms

vim.o.smartindent = true
vim.o.autoindent = true
vim.o.wrap = true
vim.o.cursorline = true
-- only in the focused window
vim.api.nvim_create_autocmd({ 'WinEnter', 'WinLeave' }, {
	group = vim.api.nvim_create_augroup('config.cursorline', {}),
	callback = function(ev) vim.wo.cursorline = ev.event == 'WinEnter' end,
})
vim.o.signcolumn= "yes"
vim.o.laststatus = 3
vim.o.pumblend = 20
vim.opt.completeopt = { 'menuone', 'noselect', 'popup' }


vim.opt.ignorecase = true
vim.opt.smartcase = true
