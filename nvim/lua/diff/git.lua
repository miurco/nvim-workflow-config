local M = {}

local STAGED = 'index'
local UNTRACKED = '?'
local LOG_FORMAT = '--format=%h%x09%ar%x09%an%x09%s'

local MOST_AT_ONCE = 8

local repository_roots = {}
local waiting, running = {}, 0

local function start_the_next()
	if running >= MOST_AT_ONCE or #waiting == 0 then return end
	local call = table.remove(waiting, 1)
	vim.system(call.command, { text = true }, function(out)
		vim.schedule(function()
			running = running - 1
			start_the_next()
			call.on_done(out)
		end)
	end)
	running = running + 1
end

local function git(cwd, args, on_done)
	table.insert(waiting, { command = vim.list_extend({ 'git', '-C', cwd }, args), on_done = on_done })
	start_the_next()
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

local function file(root, status, relpath)
	return { status = status, relpath = relpath, path = root .. '/' .. relpath }
end

local function files_in(root, lines)
	local files = {}
	for _, line in ipairs(lines) do
		local fields = vim.split(line, '\t', { plain = true })
		if #fields >= 2 then table.insert(files, file(root, fields[1]:sub(1, 1), fields[#fields])) end
	end
	return files
end

local function parse_commit(root, lines)
	local hash, subject = lines[1]:match('^(%x+)\t(.*)$')
	return { hash = hash, subject = subject, files = files_in(root, vim.list_slice(lines, 2)) }
end

function M.commit(path, revision, on_done)
	in_repository(path, on_done, function(root)
		git(root, { 'show', '--name-status', '--format=%h%x09%s', M.commit_of(revision) }, function(out)
			on_done(out.code == 0 and parse_commit(root, lines_of(out)) or nil)
		end)
	end)
end

function M.compared_with(base)
	return base == STAGED and {} or { base }
end

function M.changes(directory, base, on_done)
	repository_root(directory, function(root)
		if not root then return on_done(nil) end
		git(root, vim.list_extend({ 'diff', '--name-status' }, M.compared_with(base)), function(tracked)
			git(root, { 'ls-files', '--others', '--exclude-standard' }, function(untracked)
				local files = files_in(root, lines_of(tracked))
				for _, relpath in ipairs(lines_of(untracked)) do
					if relpath ~= '' then table.insert(files, file(root, UNTRACKED, relpath)) end
				end
				on_done({ root = root, files = files })
			end)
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
