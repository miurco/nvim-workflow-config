-- nvim-treesitter `main` branch: it only installs parsers and queries.
-- Highlighting, folding and indentation are enabled through Neovim's own API.
local ts = require('nvim-treesitter')

local languages = {
	'lua', 'vim', 'vimdoc', 'query',  -- Neovim essentials
	'kotlin', 'java',                  -- Main languages
	'c', 'cpp', 'rust',                -- Systems languages
	'javascript', 'typescript',        -- Web
	'python', 'bash',                  -- Scripting
	'json', 'yaml', 'toml',            -- Config files
	'markdown', 'markdown_inline',     -- Documentation
}

ts.install(languages)

-- Parsers must match the plugin version; keep them in sync whenever it updates.
vim.api.nvim_create_autocmd('PackChanged', {
	callback = function(ev)
		if ev.data.spec.name == 'nvim-treesitter' and ev.data.kind == 'update' then
			vim.cmd('TSUpdate')
		end
	end,
})

vim.api.nvim_create_autocmd('FileType', {
	callback = function(ev)
		-- Only start when a parser for this filetype is actually installed.
		local lang = vim.treesitter.language.get_lang(ev.match)
		if not lang then
			return
		end
		local ok_add, has_parser = pcall(vim.treesitter.language.add, lang)
		if not ok_add or not has_parser then
			return
		end
		-- Skip very large files (performance)
		local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(ev.buf))
		if ok and stats and stats.size > 100 * 1024 then
			return
		end
		vim.treesitter.start(ev.buf, lang)
		vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
	end,
})
