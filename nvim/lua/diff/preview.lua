local namespace = vim.api.nvim_create_namespace('diff.preview')

local highlights = { ['-'] = 'DiffSignDelete', ['+'] = 'DiffSignAdd' }

local M = {}
local open_window

local function widest(lines)
	local width = 1
	for _, line in ipairs(lines) do
		width = math.max(width, vim.fn.strdisplaywidth(line))
	end
	return width
end

local CLOSING_KEYS = { 'q', '<Esc>' }

local function close_when_cursor_leaves(source_bufnr, window)
	local function close()
		if vim.api.nvim_win_is_valid(window) then
			vim.api.nvim_win_close(window, true)
		end
	end

	vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI', 'InsertEnter', 'BufLeave' }, {
		buffer = source_bufnr,
		once = true,
		callback = close,
	})

	for _, key in ipairs(CLOSING_KEYS) do
		vim.keymap.set('n', key, close, { buffer = source_bufnr, nowait = true })
	end

	vim.api.nvim_create_autocmd('WinClosed', {
		pattern = tostring(window),
		once = true,
		callback = function()
			for _, key in ipairs(CLOSING_KEYS) do
				pcall(vim.keymap.del, 'n', key, { buffer = source_bufnr })
			end
		end,
	})
end

function M.show(lines)
	if open_window and vim.api.nvim_win_is_valid(open_window) then
		vim.api.nvim_win_close(open_window, true)
	end

	local bufnr = vim.api.nvim_create_buf(false, true)
	vim.bo[bufnr].bufhidden = 'wipe'
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)

	for index, line in ipairs(lines) do
		vim.api.nvim_buf_set_extmark(bufnr, namespace, index - 1, 0, {
			line_hl_group = highlights[line:sub(1, 1)],
		})
	end

	local window = vim.api.nvim_open_win(bufnr, false, {
		relative = 'cursor',
		row = 1,
		col = 0,
		width = math.min(widest(lines), vim.o.columns - 4),
		height = math.min(#lines, math.floor(vim.o.lines / 2)),
		style = 'minimal',
		border = 'rounded',
		focusable = false,
	})
	vim.wo[window].wrap = false

	close_when_cursor_leaves(vim.api.nvim_get_current_buf(), window)
	open_window = window
	return window
end

return M
