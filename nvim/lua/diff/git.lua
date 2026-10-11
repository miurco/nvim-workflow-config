local M = {}

local STAGED = 'index'

local repository_roots = {}

local function object_name(base, relpath)
	if base == STAGED then
		return ':' .. relpath
	end
	return base .. ':' .. relpath
end

local function git(cwd, args, on_done)
	local command = { 'git', '-C', cwd }
	vim.list_extend(command, args)
	vim.system(command, { text = true }, function(out)
		vim.schedule(function() on_done(out) end)
	end)
end

local function repository_root(directory, on_done)
	local known = repository_roots[directory]
	if known ~= nil then return on_done(known or nil) end

	git(directory, { 'rev-parse', '--show-toplevel' }, function(out)
		local root = out.code == 0 and vim.trim(out.stdout) or false
		repository_roots[directory] = root
		on_done(root or nil)
	end)
end

function M.baseline(path, base, on_done)
	repository_root(vim.fs.dirname(path), function(root)
		if not root then return on_done(nil) end

		local relpath = vim.fs.relpath(root, path)
		if not relpath then return on_done(nil) end

		git(root, { 'show', object_name(base, relpath) }, function(out)
			local unknown_to_this_revision = out.code ~= 0
			on_done(unknown_to_this_revision and '' or out.stdout)
		end)
	end)
end

local LOG_FORMAT = '--format=%h%x09%ar%x09%an%x09%s'

local function commits(root, args, on_done)
	git(root, vim.list_extend({ 'log', '--no-patch', LOG_FORMAT }, args), function(out)
		on_done(out.code == 0 and vim.split(vim.trim(out.stdout), '\n', { plain = true }) or {})
	end)
end

local function in_repository(path, on_done)
	repository_root(vim.fs.dirname(path), function(root)
		local relpath = root and vim.fs.relpath(root, path)
		if not relpath then return on_done(nil) end
		on_done(root, relpath)
	end)
end

function M.commit_of(base)
	return base == STAGED and 'HEAD' or base
end

function M.line_history(path, base, first, last, on_done)
	in_repository(path, function(root, relpath)
		if not root then return on_done({}) end
		commits(root, { '-L' .. first .. ',' .. last .. ':' .. relpath, M.commit_of(base) }, on_done)
	end)
end

function M.log(path, on_done)
	in_repository(path, function(root)
		if not root then return on_done({}) end
		commits(root, { '-n', '300' }, on_done)
	end)
end

local function parse_commit(root, stdout)
	local lines = vim.split(vim.trim(stdout), '\n', { plain = true })
	local hash, subject = lines[1]:match('^(%x+)\t(.*)$')
	local files = {}
	for index = 2, #lines do
		local fields = vim.split(lines[index], '\t', { plain = true })
		if #fields >= 2 then
			local relpath = fields[#fields]
			table.insert(files, { status = fields[1]:sub(1, 1), relpath = relpath, path = root .. '/' .. relpath })
		end
	end
	return { hash = hash, subject = subject, files = files }
end

function M.commit(path, revision, on_done)
	in_repository(path, function(root)
		if not root then return on_done(nil) end
		git(root, { 'show', '--name-status', '--format=%h%x09%s', M.commit_of(revision) }, function(out)
			on_done(out.code == 0 and parse_commit(root, out.stdout) or nil)
		end)
	end)
end

function M.describe(path, revision, on_done)
	in_repository(path, function(root)
		if not root then return on_done(nil) end
		git(root, { 'log', '-1', '--format=%h%x09%s%x09%ar', revision }, function(out)
			if out.code ~= 0 then return on_done(nil) end
			local hash, subject, age = vim.trim(out.stdout):match('^(%x+)\t(.*)\t(.*)$')
			on_done(hash and { text = hash .. ' ' .. subject, age = age })
		end)
	end)
end

function M.commit_patch(path, revision, into, on_done)
	in_repository(path, function(root)
		if not root then return on_done(nil) end
		git(root, { 'format-patch', '-1', '-o', into, revision }, function(out)
			on_done(out.code == 0 and vim.trim(out.stdout) or nil)
		end)
	end)
end

function M.working_patch(path, base, into, on_done)
	in_repository(path, function(root, relpath)
		if not root then return on_done(nil) end
		local against = base == STAGED and { '--' } or { base, '--' }
		git(root, vim.list_extend({ 'diff' }, vim.list_extend(against, { relpath })), function(out)
			if out.code ~= 0 or out.stdout == '' then return on_done(nil) end
			local file = into .. '/' .. vim.fs.basename(path) .. '.' .. base:gsub('[^%w%.%-]', '_') .. '.patch'
			vim.fn.writefile(vim.split(out.stdout:gsub('\n$', ''), '\n', { plain = true }), file)
			on_done(file)
		end)
	end)
end

function M.file_history(path, on_done)
	in_repository(path, function(root, relpath)
		if not root then return on_done({}) end
		commits(root, { '--follow', '--', relpath }, on_done)
	end)
end

function M.canonical(base, in_directory, on_done)
	if base == STAGED then return on_done(base) end
	git(in_directory, { 'rev-parse', base .. '^{commit}', 'HEAD^{commit}' }, function(out)
		if out.code ~= 0 then return on_done(nil) end
		local shas = vim.split(vim.trim(out.stdout), '\n')
		on_done(shas[1] == shas[2] and 'HEAD' or base)
	end)
end

function M.revisions(in_directory)
	local refs = vim.fn.systemlist({
		'git', '-C', in_directory, 'for-each-ref', '--sort=-committerdate',
		'--format=%(refname:short)', 'refs/heads', 'refs/remotes', 'refs/tags',
	})
	local always_available = { STAGED, 'HEAD' }

	if vim.v.shell_error ~= 0 then return always_available end
	return vim.list_extend(always_available, refs)
end

return M
