
-- vim.pack.add({"https://github.com/gbprod/yanky.nvim"})
-- vim.pack.add({"https://github.com/m4xshen/autoclose.nvim"})

-- vim.pack.add({"https://github.com/nvim-telescope/telescope.nvim"})
-- vim.pack.add({"https://github.com/lewis6991/gitsigns.nvim"})
-- vim.pack.add({"https://github.com/kdheepak/lazygit.nvim"})
-- vim.pack.add({"https://github.com/mgierada/lazydocker.nvim"})

-- vim.pack.add({"https://github.com/shortcuts/no-neck-pain.nvim"})

-- ai completion source plugin
-- vim.pack.add({"https://github.com/milanglacier/minuet-ai.nvim"})

-- ai code completion
-- vim.pack.add({"https://github.com/supermaven-inc/supermaven-nvim"})

vim.pack.add({"https://github.com/nvim-lua/plenary.nvim"})
vim.pack.add({{ src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" }})


require('config.options')
require('config.keymaps')
require('config.cmdline')
require('config.find')
-- require('config.commands')
-- require('config.autocmds')
require('lsp')

vim.cmd.colorscheme('monokai')

vim.opt.number = true
-- vim.opt.relativenumber = true

-- Apply custom highlight overrides
require('config.highlights')


-- require('plugins.autoclose')
-- require('plugins.telescope')
-- require('plugins.yanky')
-- require('plugins.gitsigns')
-- require('plugins.lazygit')
-- require('plugins.lazydocker')
require('plugins.treesitter')
require('plugins.treesitter_context')
-- require('plugins.no_neck_pain')
-- require('plugins.supermaven')
require('plugins.avante')
require('plugins.noice')

-- :BufStyle, per-window bold/italic/underline via 'winhighlight'
require('config.bufstyle')

-- :Font / :FontSize, split by renderer and platform under lua/font/
require('font')

-- :Grep / <leader>/
require('grep')

require('find')

require('buffers')

require('explore')

require('jar')

-- Change signs in the gutter; :DiffBase picks the revision
require('diff')

require('statusline')
