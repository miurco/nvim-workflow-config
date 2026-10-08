local namespace = vim.api.nvim_create_namespace('diff.window')

local highlights = {
	['-'] = 'DiffSignDelete', ['+'] = 'DiffSignAdd',
	D = 'DiffSignDelete', A = 'DiffSignAdd', M = 'DiffSignChange', R = 'DiffSignChange',
}

local PADDING = ' '
local BLEND = 10

local function link_highlights()
	vim.api.nvim_set_hl(0, 'DiffWindow', { link = 'NormalFloat', default = true })
	vim.api.nvim_set_hl(0, 'DiffWindowBorder', { link = 'FloatBorder', default = true })
end

link_highlights()

vim.api.nvim_create_autocmd('ColorScheme', {
	group = vim.api.nvim_create_augroup('diff.window', {}),
	callback = link_highlights,
})

local M = {}

local function widest(lines)
	local width = 1
	for _, line in ipairs(lines) do
		width = math.max(width, vim.fn.strdisplaywidth(line))
	end
	return width
end

local function padded(lines)
	return vim.tbl_map(function(line) return PADDING .. line .. PADDING end, lines)
end

local function fill(bufnr, lines)
	vim.bo[bufnr].modifiable = true
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, padded(lines))
	for index, line in ipairs(lines) do
		vim.api.nvim_buf_set_extmark(bufnr, namespace, index - 1, 0, {
			line_hl_group = highlights[line:sub(1, 1)],
		})
	end
	vim.bo[bufnr].modifiable = false
end

local function geometry(source_window, lnum, lines, title, footer)
	title, footer = PADDING .. title .. PADDING, PADDING .. footer .. PADDING
	return {
		relative = 'win',
		win = source_window,
		bufpos = { lnum - 1, 0 },
		row = 1,
		col = 0,
		width = math.min(widest(vim.list_extend(padded(lines), { title, footer })), vim.o.columns - 4),
		height = math.min(#lines, math.floor(vim.o.lines / 2)),
		title = title,
		title_pos = 'left',
		footer = footer,
		footer_pos = 'left',
	}
end

function M.open(source_window, lnum, lines, opts)
	local bufnr = vim.api.nvim_create_buf(false, true)
	vim.bo[bufnr].bufhidden = 'wipe'
	fill(bufnr, lines)

	local config = geometry(source_window, lnum, lines, opts.title, opts.footer)
	config.style, config.border = 'minimal', vim.g.border_style or 'rounded'
	local window = vim.api.nvim_open_win(bufnr, true, config)
	vim.wo[window].wrap = false
	vim.wo[window].winblend = BLEND
	vim.wo[window].winhighlight = 'Normal:DiffWindow,FloatBorder:DiffWindowBorder'

	local panel = {}

	function panel.close()
		if vim.api.nvim_win_is_valid(window) then
			vim.api.nvim_win_close(window, true)
		end
	end

	function panel.show(at_lnum, new_lines, title)
		fill(bufnr, new_lines)
		vim.api.nvim_win_set_config(window, geometry(source_window, at_lnum, new_lines, title, opts.footer))
		vim.api.nvim_win_set_cursor(window, { 1, 0 })
	end

	for key, action in pairs(opts.keys) do
		vim.keymap.set('n', key, action, { buffer = bufnr, nowait = true })
	end

	vim.api.nvim_create_autocmd('BufLeave', { buffer = bufnr, once = true, callback = panel.close })

	return panel
end

return M
