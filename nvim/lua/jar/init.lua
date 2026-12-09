local function location(name)
	local archive, entry = name:match('^jar://(.-)!/(.+)$')
	if archive then return vim.uri_decode(archive), vim.uri_decode(entry) end
end

local function source(archive, entry)
	local unzipped = vim.system({ 'unzip', '-p', archive, entry }, { text = true }):wait()
	if unzipped.code ~= 0 then return nil end
	local text = unzipped.stdout:gsub('\r\n', '\n'):gsub('\n$', '')
	return vim.split(text, '\n', { plain = true })
end

local function show(bufnr, lines, entry)
	vim.bo[bufnr].buftype = 'nofile'
	vim.bo[bufnr].swapfile = false
	vim.bo[bufnr].modifiable = true
	vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
	vim.bo[bufnr].modifiable = false
	vim.bo[bufnr].filetype = vim.filetype.match({ filename = entry }) or ''
end

local function follow(origin, bufnr)
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = origin })) do
		vim.lsp.buf_attach_client(bufnr, client.id)
	end
end

local function read(bufnr, origin)
	local name = vim.api.nvim_buf_get_name(bufnr)
	local archive, entry = location(name)
	local lines = archive and source(archive, entry)
	if not lines then return vim.notify('not in the jar: ' .. (entry or name), vim.log.levels.WARN) end
	show(bufnr, lines, entry)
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
	pattern = 'jar://*',
	callback = function(event) read(event.buf, where_the_jump_started()) end,
})
