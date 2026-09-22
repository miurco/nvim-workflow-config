-- avante.nvim: build its Rust helper on install/update
vim.api.nvim_create_autocmd('PackChanged', {
	callback = function(ev)
		if ev.data.spec.name == 'avante.nvim' and ev.data.kind ~= 'delete' then
			vim.system({ 'make' }, { cwd = ev.data.path }):wait()
		end
	end,
})

vim.pack.add({
	{ src = "https://github.com/yetone/avante.nvim", version = "main" },
	"https://github.com/MunifTanjim/nui.nvim",
	"https://github.com/MeanderingProgrammer/render-markdown.nvim",
})

require('render-markdown').setup({
	file_types = { 'markdown', 'Avante' },
})

-- Pickers (@ files, models, history) in our fzf float; preview only when items are files
local function fzf_selector(selector)
	local ids = {}
	for _, item in ipairs(selector.items) do ids[item.title] = item.id end
	local args = { '--multi', '--prompt=' .. selector.title .. ' ' }
	if selector.get_preview_content then
		table.insert(args, '--preview=bat --style=numbers --color=always -- {} 2>/dev/null')
	end
	require('fzf').run(args, function(titles)
		selector.on_select(vim.tbl_map(function(t) return ids[t] end, titles))
	end, vim.tbl_map(function(item) return item.title end, selector.items))
end

require('avante').setup({
	-- Use the local `claude` CLI via ACP, so no API key is needed.
	provider = 'claude-code',
	acp_providers = {
		['claude-code'] = {
			env = {
				-- avante spawns the agent with a bare environment (PATH only).
				-- Claude Code finds the subscription login through HOME and the
				-- keychain entry keyed by USER, so both must be passed through.
				HOME = os.getenv('HOME'),
				USER = os.getenv('USER'),
			},
		},
	},
	-- Keymaps default to <leader>a prefix: aa ask, ae edit, ar refresh, at toggle.
	-- <S-Tab> on a tool call expands its full input and output.
	selection = { hint_display = 'none' },
	windows = { sidebar_header = { align = 'left', rounded = false } },
	selector = { provider = fzf_selector },
})

-- Tool headers over ACP print the shell command twice and drop the one-line
-- description Claude Code sends. Show "kind: description" instead.
local render = require('avante.history.render')
local get_tool_display_name = render.get_tool_display_name
render.get_tool_display_name = function(message)
	local call = message.acp_tool_call
	local description = call and call.rawInput and call.rawInput.description
	if not description then return get_tool_display_name(message) end
	return (call.kind or 'tool') .. ': ' .. description
end

-- Highlights: sidebar on the editor background with visible separators,
-- tool state as coloured text rather than a filled block
vim.api.nvim_set_hl(0, 'AvanteSidebarNormal', { link = 'Normal' })
vim.api.nvim_set_hl(0, 'AvanteSidebarWinSeparator', { link = 'WinSeparator' })
vim.api.nvim_set_hl(0, 'AvanteSidebarWinHorizontalSeparator', { link = 'WinSeparator' })
vim.api.nvim_set_hl(0, 'AvanteStateSpinnerSucceeded', { link = 'DiagnosticOk' })
vim.api.nvim_set_hl(0, 'AvanteStateSpinnerFailed', { link = 'DiagnosticError' })
vim.api.nvim_set_hl(0, 'AvanteStateSpinnerGenerating', { link = 'DiagnosticInfo' })
