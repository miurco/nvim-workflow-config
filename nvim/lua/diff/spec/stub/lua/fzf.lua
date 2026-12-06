local M = { calls = {}, pick = nil, key = '' }

function M.run(args, on_select, lines, opts)
	table.insert(M.calls, { args = args, lines = lines, opts = opts })
	if not M.pick then return end
	local expects_key = vim.iter(args):any(function(arg) return arg:find('^%-%-expect=') ~= nil end)
	local picks = type(M.pick) == 'table' and M.pick or { M.pick }
	on_select(expects_key and { M.key, unpack(picks) } or picks)
end

function M.last()
	return M.calls[#M.calls]
end

function M.has(arg)
	return vim.tbl_contains(M.last().args, arg)
end

function M.bind(key)
	return vim.iter(M.last().args):find(function(arg) return vim.startswith(arg, '--bind=' .. key .. ':') end)
end

function M.has_arg(pattern)
	return vim.iter(M.last().args):any(function(arg) return arg:find(pattern) ~= nil end)
end

return M
