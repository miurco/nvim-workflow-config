local M = {}

local function line_of(buffer)
	local name = buffer.name == '' and '[No Name]' or vim.fn.fnamemodify(buffer.name, ':~:.')
	local unsaved = buffer.changed == 1 and ' [+]' or ''
	return table.concat({ buffer.bufnr, buffer.lnum, buffer.name, name .. unsaved }, '\t')
end

function M.of(buffers, current)
	local ordered = vim.list_slice(buffers)
	table.sort(ordered, function(a, b)
		if (a.bufnr == current) ~= (b.bufnr == current) then return b.bufnr == current end
		if a.lastused ~= b.lastused then return a.lastused > b.lastused end
		return a.bufnr > b.bufnr
	end)
	return vim.tbl_map(line_of, ordered)
end

return M
