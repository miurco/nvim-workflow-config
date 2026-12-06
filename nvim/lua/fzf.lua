-- Runs fzf in a centered float and hands the selected lines to on_select.
-- `lines` feeds fzf's input; without it, fzf uses its own source (e.g. reload binds).

local M = {}

function M.run(args, on_select, lines, opts)
	opts = opts or {}
	if opts.cwd and vim.fn.isdirectory(opts.cwd) == 0 then return vim.notify('no directory ' .. opts.cwd) end
	local out, input = vim.fn.tempname(), vim.fn.tempname()
	if lines then vim.fn.writefile(lines, input) end
	local stdin = lines and ' < ' .. vim.fn.shellescape(input) or ''
	local buf = vim.api.nvim_create_buf(false, true)
	local width = math.floor(vim.o.columns * (opts.width or 0.9))
	local height = math.floor(vim.o.lines * (opts.height or 0.85))
	local win = vim.api.nvim_open_win(buf, true, {
		relative = 'editor',
		style = 'minimal',
		border = vim.g.border_style,
		title = opts.title and ' ' .. opts.title .. ' ' or nil,
		title_pos = opts.title and 'left' or nil,
		width = width,
		height = height,
		row = math.floor((vim.o.lines - height) / 2) - 1,
		col = math.floor((vim.o.columns - width) / 2),
	})
	if opts.winhighlight then vim.wo[win].winhighlight = opts.winhighlight end
	if opts.winblend then vim.wo[win].winblend = opts.winblend end
	vim.fn.jobstart({ 'sh', '-c', 'fzf "$@"' .. stdin .. ' > ' .. vim.fn.shellescape(out), 'fzf', unpack(args) }, {
		term = true,
		cwd = opts.cwd,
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
