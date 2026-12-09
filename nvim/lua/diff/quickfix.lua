local file_window = require('file_window')

local STATE = { M = 'modified', A = 'added', R = 'renamed', ['?'] = 'not known to git yet' }
local GONE_FROM_DISK = 'D'

local M = {}

function M.list(title, files)
	local on_disk = vim.tbl_filter(function(file) return file.status ~= GONE_FROM_DISK end, files)
	if #on_disk == 0 then return vim.notify('none of the marked files is on disk') end
	local items = vim.tbl_map(function(file)
		return { filename = file.path, lnum = 1, text = STATE[file.status] or file.status }
	end, on_disk)
	vim.fn.setqflist({}, ' ', { title = title, items = items })
	file_window.enter()
	vim.cmd('copen | cfirst')
end

return M
