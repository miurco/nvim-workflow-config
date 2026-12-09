local LONGEST_WAIT_FOR_THE_DECOMPILER = 5000

local function entry_at(uri)
	local archive, path = uri:match('^jar://(.-)!/(.+)$')
	return { uri = uri, archive = vim.uri_decode(archive), path = vim.uri_decode(path) }
end

local function lines_of(text)
	local without_the_last_newline = text:gsub('\r\n', '\n'):gsub('\n$', '')
	return vim.split(without_the_last_newline, '\n', { plain = true })
end

local function unzipped(entry)
	local unzip = vim.system({ 'unzip', '-p', entry.archive, entry.path }, { text = true }):wait()
	if unzip.code == 0 then return lines_of(unzip.stdout), vim.filetype.match({ filename = entry.path }) end
end

local function decompiles(client)
	local commands = vim.tbl_get(client.server_capabilities, 'executeCommandProvider', 'commands') or {}
	return vim.tbl_contains(commands, 'decompile')
end

local function decompiled(entry, origin)
	local request = { command = 'decompile', arguments = { entry.uri } }
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = origin })) do
		local answer = decompiles(client)
			and client:request_sync('workspace/executeCommand', request, LONGEST_WAIT_FOR_THE_DECOMPILER, origin)
		local class = answer and answer.result
		if class then return lines_of(class.code), class.language end
	end
end

local function source(entry, origin)
	local compiled = entry.path:match('%.class$') ~= nil
	if compiled then return decompiled(entry, origin) end
	return unzipped(entry)
end

local function show(bufnr, lines, filetype)
	vim.bo[bufnr].buftype = 'nofile'
	vim.bo[bufnr].swapfile = false
	vim.bo[bufnr].modifiable = true
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
	vim.bo[bufnr].modifiable = false
	vim.bo[bufnr].filetype = filetype or ''
end

local function follow(origin, bufnr)
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = origin })) do
		vim.lsp.buf_attach_client(bufnr, client.id)
	end
end

local function read(bufnr, origin)
	local entry = entry_at(vim.api.nvim_buf_get_name(bufnr))
	local lines, filetype = source(entry, origin)
	if not lines then return vim.notify('no source for ' .. entry.path, vim.log.levels.WARN) end
	show(bufnr, lines, filetype)
	follow(origin, bufnr)
end

local group = vim.api.nvim_create_augroup('jar', { clear = true })
local last_left

local function where_the_jump_started()
	local read_before_it_is_shown = vim.fn.win_gettype() == 'autocmd'
	if not read_before_it_is_shown then return last_left end
	local window_of_the_jump = vim.fn.win_getid(vim.fn.winnr('#'))
	return vim.api.nvim_win_get_buf(window_of_the_jump)
end

vim.api.nvim_create_autocmd('BufLeave', {
	group = group,
	callback = function(event) last_left = event.buf end,
})

vim.api.nvim_create_autocmd('BufReadCmd', {
	group = group,
	pattern = 'jar://*!/*',
	callback = function(event) read(event.buf, where_the_jump_started()) end,
})
