local M = { failures = 0 }

function M.press(keys)
	vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), 'mx', false)
end

function M.wait(ms)
	vim.wait(ms, function() return false end)
end

function M.open(file)
	vim.cmd('edit ' .. file)
	vim.cmd('doautocmd BufReadPost')
	M.wait(800)
end

function M.set_lines(lines)
	vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
	M.wait(300)
end

function M.lines(bufnr)
	return table.concat(vim.api.nvim_buf_get_lines(bufnr or 0, 0, -1, false), ' ')
end

function M.signs(bufnr)
	return #vim.api.nvim_buf_get_extmarks(bufnr or 0, vim.api.nvim_create_namespace('diff.signs'), 0, -1, {})
end

function M.float()
	for _, window in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_get_config(window).relative ~= '' then return window end
	end
end

function M.float_title()
	local window = M.float()
	return window and vim.trim(vim.api.nvim_win_get_config(window).title[1][1])
end

function M.float_lines()
	local window = M.float()
	if not window then return nil end
	return vim.tbl_map(vim.trim, vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(window), 0, -1, false))
end

function M.without_colour(line)
	return (line:gsub('\27%[[%d;]*m', ''))
end

function M.shortcuts(capability, label)
	for _, group in ipairs(require('shortcuts').groups()) do
		for _, row in ipairs(group.name == capability and group.rows or {}) do
			if row.label == label then return table.concat(row.shortcuts, '   ') end
		end
	end
end

function M.last_message()
	return vim.trim(vim.fn.execute('messages')):match('[^\n]*$')
end

function M.git(args)
	return vim.trim(vim.fn.system('git ' .. args))
end

function M.check(name, actual, expected)
	if vim.deep_equal(actual, expected) then
		io.write('\nok   ', name, '\n')
	else
		M.failures = M.failures + 1
		io.write('\nFAIL ', name, '\n  expected ', vim.inspect(expected), '\n  actual   ', vim.inspect(actual), '\n')
	end
end

function M.finish()
	vim.cmd(M.failures == 0 and 'qa!' or 'cq!')
end

return M
