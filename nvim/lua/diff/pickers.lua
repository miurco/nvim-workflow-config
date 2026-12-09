local delta = require('diff.delta')
local fzf = require('fzf')
local window = require('diff.window')
local shortcuts = require('shortcuts')

local COMMIT_FORMAT = "--format='%C(yellow)%h%Creset %s%n%an, %ar%n'"
local HISTORY_KEYS = 'enter: compare   ctrl-o: open file at commit   ctrl-p: toggle preview'
local LOG_KEYS = 'enter: files of the commit   ctrl-p: toggle preview'
local CHANGES_KEYS = 'tab: mark   enter: quickfix   ctrl-d ctrl-u: scroll'
local STATUS_COLOUR = { A = 32, ['?'] = 32, M = 33, R = 33, D = 31 }
shortcuts.window('git', 'history picker', HISTORY_KEYS)
shortcuts.window('git', 'project log', LOG_KEYS)
shortcuts.window('git', 'changes picker', CHANGES_KEYS)

local M = {}

local function run(title, args, lines, float, on_pick)
	local opts = vim.tbl_extend('force', window.STYLE, float, { title = title })
	fzf.run(vim.list_extend({ '--layout=reverse' }, args), on_pick, lines, opts)
end

function M.revision(title, revisions, on_pick)
	run(title, { '--prompt=base> ' }, revisions, { width = 0.5, height = 0.4 }, function(selected)
		on_pick(selected[1])
	end)
end

local function commits(title, lines, preview, header, on_pick)
	local args = vim.list_extend({ '--prompt=history> ', '--delimiter=\t', '--preview-window=right,55%', '--expect=ctrl-o', header }, preview)
	run(title, args, lines, { width = 0.85, height = 0.6 }, function(selected)
		on_pick(selected[1], selected[2]:match('^%x+'))
	end)
end

function M.commit(title, lines, preview, on_pick)
	commits(title, lines, preview, '--header=' .. HISTORY_KEYS, on_pick)
end

function M.log(title, lines, preview, on_pick)
	commits(title, lines, preview, '--header=' .. LOG_KEYS, on_pick)
end

local function change_line(file)
	return ('\27[%dm%s\27[0m\t%s'):format(STATUS_COLOUR[file.status] or 0, file.status, file.relpath)
end

local function files_of(lines, files)
	local by_line = {}
	for _, file in ipairs(files) do by_line[file.status .. '\t' .. file.relpath] = file end
	return vim.tbl_map(function(line) return by_line[line] end, lines)
end

function M.changes(title, changes, compared_with, on_pick)
	local revision = table.concat(vim.tbl_map(vim.fn.shellescape, compared_with), ' ')
	local diff = 'git diff ' .. revision .. ' -- {2} | ' .. delta.in_a_preview
	local whole_file = 'bat --style=numbers --color=always -- {2}'
	run(title, {
		'--ansi',
		'--multi',
		'--prompt=changes> ',
		'--delimiter=\t',
		'--tabstop=4',
		'--with-shell=sh -c',
		'--footer=' .. CHANGES_KEYS,
		"--preview=if [ {1} = '?' ]; then " .. whole_file .. '; else ' .. diff .. '; fi',
		'--preview-window=right,60%',
		'--bind=ctrl-d:preview-half-page-down,ctrl-u:preview-half-page-up',
	}, vim.tbl_map(change_line, changes.files), { cwd = changes.root }, function(lines)
		on_pick(files_of(lines, changes.files))
	end)
end

local function quoted(text)
	return "'" .. text:gsub("'", "'\\''") .. "'"
end

local function toggling(first, second)
	local function switch_to(view)
		local command = view.command:gsub('{1}', '\\{1}')
		return 'change-preview~' .. command .. '~+change-preview-label~ ' .. view.label .. ' ~'
	end
	local script = 'if [ "$FZF_PREVIEW_LABEL" = " ' .. second.label .. ' " ]; then printf %s ' .. quoted(switch_to(first))
		.. '; else printf %s ' .. quoted(switch_to(second)) .. '; fi'
	return { '--preview=' .. first.command, '--preview-label= ' .. first.label .. ' ', '--bind=ctrl-p:transform:' .. script }
end

local function show(directory, args)
	return 'git -C ' .. vim.fn.shellescape(directory) .. ' show --color=always ' .. COMMIT_FORMAT .. ' {1} ' .. args
end

function M.stat_preview(directory, file)
	local patch = file and ('-- ' .. vim.fn.shellescape(file)) or ''
	return toggling({ label = 'stat', command = show(directory, '--stat') }, { label = 'patch', command = show(directory, patch) })
end

function M.lines_preview(directory, file, from, first, last)
	local range = '-L' .. first .. ',' .. last .. ':' .. vim.fn.shellescape(file)
	local section_of_commit = [[awk -v h={1} '/^\033\[33m/ { p = index($0, h) > 0 } p']]
	local lines = 'git -C ' .. vim.fn.shellescape(directory) .. ' log ' .. range
		.. ' --color=always ' .. COMMIT_FORMAT .. ' ' .. from .. ' | ' .. section_of_commit
	return toggling({ label = 'lines', command = lines }, { label = 'file', command = show(directory, '-- ' .. vim.fn.shellescape(file)) })
end

return M
