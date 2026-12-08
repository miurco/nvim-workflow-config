local PINK = '#f92672'
local GREEN = '#a6e22e'
local ORANGE = '#fd971f'
local BLUE = '#66d9ef'
local YELLOW = '#e6db74'
local PURPLE = '#be84ff'
local WHITE = '#f8f8f2'
local GREY = '#75715e'

local FOREGROUNDS = {
	Comment = GREY,
	String = YELLOW,
	Constant = PURPLE,
	Statement = PINK,
	Operator = PINK,
	PreProc = PINK,
	Function = GREEN,
	Identifier = WHITE,
	Type = WHITE,
	Special = BLUE,
	Delimiter = WHITE,
	['@variable'] = WHITE,
	['@variable.parameter'] = ORANGE,
	['@type.builtin'] = BLUE,
	['@constant.builtin'] = PURPLE,
	['@function.call'] = WHITE,
	['@function.method.call'] = WHITE,
	['@function.builtin'] = WHITE,
	['@attribute'] = WHITE,
	['@module'] = WHITE,
	['@declared'] = GREEN,
}

vim.cmd.highlight('clear')
vim.g.colors_name = 'monokai'

local plain = vim.api.nvim_get_hl(0, { name = 'Normal' })
vim.api.nvim_set_hl(0, 'Normal', { fg = WHITE, bg = plain.bg })

for group, foreground in pairs(FOREGROUNDS) do
	vim.api.nvim_set_hl(0, group, { fg = foreground })
end
