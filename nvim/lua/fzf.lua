-- Runs fzf in a centered float and hands the selected lines to on_select.
-- `lines` feeds fzf's input; without it, fzf uses its own source (e.g. reload binds).

local M = {}

function M.run(args, on_select, lines)
	local out, input = vim.fn.tempname(), vim.fn.tempname()
	if lines then vim.fn.writefile(lines, input) end
	local stdin = lines and ' < ' .. vim.fn.shellescape(input) or ''
	local buf = vim.api.nvim_create_buf(false, true)
	local width, height = math.floor(vim.o.columns * 0.9), math.floor(vim.o.lines * 0.85)
	vim.api.nvim_open_win(buf, true, {
		relative = 'editor',
		style = 'minimal',
		border = vim.g.border_style,
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2) - 1,
		col = math.floor((vim.o.columns - width) / 2),
	})
	vim.fn.jobstart({ 'sh', '-c', 'fzf "$@"' .. stdin .. ' > ' .. vim.fn.shellescape(out), 'fzf', unpack(args) }, {
		term = true,
		on_exit = function()
			vim.api.nvim_buf_delete(buf, { force = true })
			local selected = vim.fn.filereadable(out) == 1 and vim.fn.readfile(out) or {}
			vim.fn.delete(out)
			vim.fn.delete(input)
			if selected[1] then on_select(selected) end
		end,
	})
	vim.cmd.startinsert()
end

return M
