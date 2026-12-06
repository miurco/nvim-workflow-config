local register = require('diff.register')
local window = require('diff.window')
local shortcuts = require('shortcuts')

local HIGHLIGHTS = { D = 'DiffSignDelete', A = 'DiffSignAdd', M = 'DiffSignChange', R = 'DiffSignChange' }
local KEYS = '<CR> open file   b base   y hash   q close'
shortcuts.window('git', 'commit window', KEYS)

local M = {}

function M.open(commit, actions)
	local source_window = vim.api.nvim_get_current_win()
	local lines = vim.tbl_map(function(file) return file.status .. '  ' .. file.relpath end, commit.files)
	local panel

	local function chosen()
		return commit.files[vim.fn.line('.')]
	end

	panel = window.open(source_window, vim.fn.line('.'), lines, {
		title = commit.hash .. ' · ' .. commit.subject,
		footer = KEYS,
		highlights = HIGHLIGHTS,
		keys = {
			['<CR>'] = function() local file = chosen(); panel.close(); actions.open(file.path, commit.hash) end,
			['b'] = function() panel.close(); actions.set_base(commit.hash) end,
			['y'] = function() register.yank(commit.hash); vim.notify(commit.hash .. ' yanked') end,
			['q'] = function() panel.close() end,
			['<Esc>'] = function() panel.close() end,
		},
	})
end

return M
