local fzf = require('fzf')

local COMMIT_FORMAT = "--format='%C(yellow)%h%Creset %s%n%an, %ar%n'"
local STYLE = {
	winhighlight = 'Normal:DiffWindow,FloatBorder:DiffWindowBorder,FloatTitle:DiffWindowBorder',
	winblend = 10,
}

local M = {}

local function run(title, args, lines, size, on_pick)
	local opts = vim.tbl_extend('force', STYLE, size, { title = title })
	fzf.run(vim.list_extend({ '--layout=reverse' }, args), on_pick, lines, opts)
end

function M.revision(title, revisions, on_pick)
	run(title, { '--prompt=base> ' }, revisions, { width = 0.5, height = 0.4 }, function(selected)
		on_pick(selected[1])
	end)
end

local function commits(title, lines, preview, header, on_pick)
	local args = { '--prompt=history> ', '--delimiter=\t', preview, '--preview-window=right,55%', '--expect=ctrl-o', header }
	run(title, args, lines, { width = 0.85, height = 0.6 }, function(selected)
		on_pick(selected[1], selected[2]:match('^%x+'))
	end)
end

function M.commit(title, lines, preview, on_pick)
	commits(title, lines, preview, '--header=enter: compare   ctrl-o: open file at commit', on_pick)
end

function M.log(title, lines, preview, on_pick)
	commits(title, lines, preview, '--header=enter: files of the commit', on_pick)
end

function M.stat_preview(directory)
	return '--preview=git -C ' .. vim.fn.shellescape(directory) .. ' show --stat --color=always ' .. COMMIT_FORMAT .. ' {1}'
end

function M.lines_preview(directory, file, from, first, last)
	local range = '-L' .. first .. ',' .. last .. ':' .. vim.fn.shellescape(file)
	local section_of_commit = [[awk -v h={1} '/^\033\[33m/ { p = index($0, h) > 0 } p']]
	return '--preview=git -C ' .. vim.fn.shellescape(directory) .. ' log ' .. range
		.. ' --color=always ' .. COMMIT_FORMAT .. ' ' .. from .. ' | ' .. section_of_commit
end

return M
