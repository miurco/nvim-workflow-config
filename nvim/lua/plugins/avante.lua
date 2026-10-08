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
})

require('avante').setup({
	provider = 'claude-code',
	acp_providers = {
		['claude-code'] = {
			env = {
				-- avante spawns the agent with PATH only; Claude Code needs HOME and
				-- USER to find the subscription login.
				HOME = os.getenv('HOME'),
				USER = os.getenv('USER'),
				ANTHROPIC_MODEL = 'claude-opus-5',
			},
		},
	},
	providers = {
		openrouter = {
			api_key_name = 'OPENROUTER_API_KEY_IKIGAI',
			model = 'anthropic/claude-sonnet-4.6',
		},
	},
})

-- avante's `providers.refresh` shadows the active provider, so the second
-- provider switch fails with "Failed to find provider". Keep the two in step.
local Config = require('avante.config')
local Providers = require('avante.providers')
local refresh = Providers.refresh
Providers.refresh = function(name)
	refresh(name)
	rawset(Config, 'provider', nil)
	Config._options.provider = name
end
