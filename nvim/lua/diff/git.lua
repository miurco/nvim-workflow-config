local M = {}

local STAGED = 'index'
local LOG_FORMAT = '--format=%h%x09%ar%x09%an%x09%s'

local repository_roots = {}

local function git(cwd, args, on_done)
	local command = vim.list_extend({ 'git', '-C', cwd }, args)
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

local function in_repository(path, on_done, work)
	repository_root(vim.fs.dirname(path), function(root)
		local relpath = root and vim.fs.relpath(root, path)
		if relpath then return work(root, relpath) end
		on_done(nil)
	end)
end

local function lines_of(out)
	return out.code == 0 and vim.split(vim.trim(out.stdout), '\n', { plain = true }) or {}
end

local function commits(path, on_done, args)
	in_repository(path, function() on_done({}) end, function(root, relpath)
		git(root, vim.list_extend({ 'log', '--no-patch', LOG_FORMAT }, args(relpath)), function(out)
			on_done(lines_of(out))
		end)
	end)
end

function M.commit_of(base)
	return base == STAGED and 'HEAD' or base
end

function M.baseline(path, base, on_done)
	in_repository(path, on_done, function(root, relpath)
		git(root, { 'show', (base == STAGED and '' or base) .. ':' .. relpath }, function(out)
			on_done(out.code == 0 and out.stdout or '')
		end)
	end)
end

function M.line_history(path, base, first, last, on_done)
	commits(path, on_done, function(relpath)
		return { '-L' .. first .. ',' .. last .. ':' .. relpath, M.commit_of(base) }
	end)
end

function M.file_history(path, on_done)
	commits(path, on_done, function(relpath) return { '--follow', '--', relpath } end)
end

function M.log(path, on_done)
	commits(path, on_done, function() return { '-n', '300' } end)
end

local function parse_commit(root, lines)
	local hash, subject = lines[1]:match('^(%x+)\t(.*)$')
	local files = {}
	for index = 2, #lines do
		local fields = vim.split(lines[index], '\t', { plain = true })
		local relpath = fields[#fields]
		if #fields >= 2 then
			table.insert(files, { status = fields[1]:sub(1, 1), relpath = relpath, path = root .. '/' .. relpath })
		end
	end
	return { hash = hash, subject = subject, files = files }
end

function M.commit(path, revision, on_done)
	in_repository(path, on_done, function(root)
		git(root, { 'show', '--name-status', '--format=%h%x09%s', M.commit_of(revision) }, function(out)
			on_done(out.code == 0 and parse_commit(root, lines_of(out)) or nil)
		end)
	end)
end

function M.describe(path, revision, on_done)
	in_repository(path, on_done, function(root)
		git(root, { 'log', '-1', '--format=%h%x09%s%x09%ar', revision }, function(out)
			local hash, subject, age = vim.trim(out.stdout):match('^(%x+)\t(.*)\t(.*)$')
			on_done(out.code == 0 and hash and { text = hash .. ' ' .. subject, age = age } or nil)
		end)
	end)
end

function M.commit_patch(path, revision, into, on_done)
	in_repository(path, on_done, function(root)
		git(root, { 'format-patch', '-1', '-o', into, revision }, function(out)
			on_done(out.code == 0 and vim.trim(out.stdout) or nil)
		end)
	end)
end

function M.working_patch(path, base, into, on_done)
	in_repository(path, on_done, function(root, relpath)
		local args = { 'diff', '--', relpath }
		if base ~= STAGED then table.insert(args, 2, base) end
		git(root, args, function(out)
			if out.code ~= 0 or out.stdout == '' then return on_done(nil) end
			local file = into .. '/' .. vim.fs.basename(path) .. '.' .. base:gsub('[^%w%.%-]', '_') .. '.patch'
			vim.fn.writefile(vim.split(out.stdout:gsub('\n$', ''), '\n', { plain = true }), file)
			on_done(file)
		end)
	end)
end

function M.canonical(base, directory, on_done)
	if base == STAGED then return on_done(base) end
	git(directory, { 'rev-parse', base .. '^{commit}', 'HEAD^{commit}' }, function(out)
		local shas = lines_of(out)
		on_done(shas[1] and (shas[1] == shas[2] and 'HEAD' or base))
	end)
end

function M.revisions(directory)
	local refs = vim.fn.systemlist({
		'git', '-C', directory, 'for-each-ref', '--sort=-committerdate',
		'--format=%(refname:short)', 'refs/heads', 'refs/remotes', 'refs/tags',
	})
	local always_available = { STAGED, 'HEAD' }

	if vim.v.shell_error ~= 0 then return always_available end
	return vim.list_extend(always_available, refs)
end

return M
