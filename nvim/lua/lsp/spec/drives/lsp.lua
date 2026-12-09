local h = require('diff.spec.harness')
require('config.keymaps')
require('lsp')

local function configured()
	local names = vim.tbl_map(function(file) return vim.fn.fnamemodify(file, ':t:r') end, vim.api.nvim_get_runtime_file('lsp/*.lua', true))
	table.sort(names)
	return names
end

local function starts_for(filetype)
	return vim.tbl_filter(function(name)
		return vim.lsp.is_enabled(name) and vim.tbl_contains(vim.lsp.config[name].filetypes, filetype)
	end, configured())
end

h.check('each language server is configured in its own file', configured(),
	{ 'bashls', 'clangd', 'docker_language_server', 'gopls', 'jdtls', 'kotlin_language_server', 'lua_ls', 'pyright', 'rust_analyzer', 'ts_ls' })

h.check('each file says how its server is started',
	vim.tbl_filter(function(name) return type(vim.lsp.config[name].cmd) ~= 'table' end, configured()), {})

h.check('a server starts by itself for bash, C, C++, Docker, Go, Kotlin, Python, Rust and TypeScript',
	{
		sh = starts_for('sh'), c = starts_for('c'), cpp = starts_for('cpp'), dockerfile = starts_for('dockerfile'),
		go = starts_for('go'), kotlin = starts_for('kotlin'), python = starts_for('python'), rust = starts_for('rust'),
		typescript = starts_for('typescript'),
	},
	{
		sh = { 'bashls' }, c = { 'clangd' }, cpp = { 'clangd' }, dockerfile = { 'docker_language_server' },
		go = { 'gopls' }, kotlin = { 'kotlin_language_server' }, python = { 'pyright' }, rust = { 'rust_analyzer' },
		typescript = { 'ts_ls' },
	})

h.check('the servers for Lua and Java wait to be asked', { starts_for('lua'), starts_for('java') }, { {}, {} })

local function server()
	return {
		request = function(method, _, callback)
			local answers = {
				initialize = { capabilities = {
					hoverProvider = true,
					definitionProvider = true,
					declarationProvider = true,
					workspaceSymbolProvider = true,
					inlayHintProvider = true,
					documentHighlightProvider = true,
					signatureHelpProvider = { triggerCharacters = { '(' } },
					completionProvider = { triggerCharacters = { '.' } },
					semanticTokensProvider = { full = true, legend = { tokenTypes = {}, tokenModifiers = {} } },
				} },
				['textDocument/completion'] = { isIncomplete = false, items = { { label = 'format' }, { label = 'forEach' } } },
			}
			callback(nil, answers[method])
			return true, 1
		end,
		notify = function() return true end,
		is_closing = function() return false end,
		terminate = function() end,
	}
end

h.open('f.txt')
local client = vim.lsp.get_client_by_id(vim.lsp.start({ name = 'stand-in', cmd = server, root_dir = vim.fn.getcwd() }))
h.wait(300)

local function key(mode, lhs)
	local mapping = vim.fn.maparg(lhs, mode, false, true)
	if vim.tbl_isempty(mapping) then return 'none' end
	return (mapping.buffer == 1 and 'this buffer: ' or 'everywhere: ') .. (mapping.desc or '')
end

h.check("Neovim's own keys work as they come, with nothing of ours in front of them",
	{ key('n', 'grn'), key('n', 'gra'), key('n', 'grr'), key('n', 'gri'), key('n', 'grt'), key('n', 'grx'), key('n', 'gO'), key('i', '<C-S>'), key('n', 'K'), key('n', 'gr') },
	{
		'everywhere: vim.lsp.buf.rename()', 'everywhere: vim.lsp.buf.code_action()', 'everywhere: vim.lsp.buf.references()',
		'everywhere: vim.lsp.buf.implementation()', 'everywhere: vim.lsp.buf.type_definition()', 'everywhere: vim.lsp.codelens.run()',
		'everywhere: vim.lsp.buf.document_symbol()', 'everywhere: vim.lsp.buf.signature_help()', 'this buffer: vim.lsp.buf.hover()', 'none',
	})

h.check('the keys already in use keep their meaning in a buffer with a server',
	{ key('n', '<C-k>'), key('n', '<leader>q'), key('x', '<leader>f') },
	{ 'everywhere: Navigate up', 'everywhere: Save and close buffer', 'none' })

local own = {}
for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(0, 'n')) do
	if mapping.lhs ~= 'K' then table.insert(own, mapping.lhs:gsub('^ ', '<leader>') .. ' ' .. mapping.desc) end
end
table.sort(own)
h.check('five keys of our own sit next to them',
	own, { '<leader>f format the document', '<leader>th inlay hints, on / off', '<leader>ws search the workspace symbols', 'gD go to the declaration', 'gd go to the definition' })

h.check("the shortcuts page lists the keys, Neovim's first and then ours", h.shortcuts('lsp', 'entry'), table.concat({
	'K what is under the cursor', 'CTRL-] go to the definition', 'grr references', 'gri implementations', 'grt type definition',
	'grn rename', 'gra code action', 'grx run the code lens', 'gO symbols of the document', 'CTRL-S signature help, while typing',
	'gq format what a motion covers', ']d [d next / previous diagnostic', 'CTRL-W d the diagnostic under the cursor',
	'gd go to the definition', 'gD go to the declaration', '<leader>f format the document',
	'<leader>ws search the workspace symbols', '<leader>th inlay hints, on / off',
}, '   '))

h.check('the colours stay with treesitter', client.server_capabilities.semanticTokensProvider, nil)

local menu
function _G.note_the_menu()
	vim.wait(500, function() return vim.fn.pumvisible() == 1 end)
	menu = vim.fn.complete_info({ 'pum_visible', 'items' })
end
h.press('ofoo.<Cmd>lua note_the_menu()<CR><Esc>')
h.check('the completion menu opens after a trigger character',
	{ menu.pum_visible, vim.tbl_map(function(item) return item.word end, menu.items) }, { 1, { 'forEach', 'format' } })

h.finish()
