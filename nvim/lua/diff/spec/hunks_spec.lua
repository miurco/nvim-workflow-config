local hunks = require('diff.hunks')

local baseline = 'one\ntwo\nthree\nfour\n'

local function preview(buffer, lnum)
	local list = hunks.list(baseline, buffer)
	local index = hunks.at(list, lnum)
	return index and hunks.lines(list[index], baseline, buffer)
end

local function signs(buffer)
	return vim.tbl_map(function(sign) return sign.lnum .. ':' .. sign.kind end, hunks.signs(hunks.list(baseline, buffer)))
end

local function revert(buffer, lnum)
	local list = hunks.list(baseline, buffer)
	return { hunks.revert(list[hunks.at(list, lnum)], baseline) }
end

local function base_range(buffer, first, last)
	return { hunks.base_range(hunks.list(baseline, buffer), first, last) }
end

local function inline(buffer)
	return hunks.inline(hunks.list(baseline, buffer), baseline, buffer)
end

local cases = {
	{
		name = 'inline: an edited line shows its base line above it, the part that changed marked on both',
		run = function() return inline('one\ntwo!\nthree\nfour\n') end,
		expected = { { removed = { 'two' }, lnum = 2, above = true, added = { 2, 2 }, parts = { { old = { 3, 3 }, new = { 3, 4 } } } } },
	},
	{
		name = 'inline: an added line has nothing above it',
		run = function() return inline('one\ntwo\nnew\nthree\nfour\n') end,
		expected = { { removed = {}, lnum = 3, above = true, added = { 3, 3 }, parts = {} } },
	},
	{
		name = 'inline: deleted lines show below the line they followed',
		run = function() return inline('one\nfour\n') end,
		expected = { { removed = { 'two', 'three' }, lnum = 1, above = false, parts = {} } },
	},
	{
		name = 'inline: lines deleted at the top show above line 1',
		run = function() return inline('two\nthree\nfour\n') end,
		expected = { { removed = { 'one' }, lnum = 1, above = true, parts = {} } },
	},
	{
		name = 'inline: lines too different to be the same line have no part marked',
		run = function() return inline('one\ncompletely else\nthree\nfour\n')[1].parts end,
		expected = { false },
	},
	{
		name = 'changed_part: the middle that differs, what the ends share left out',
		run = function() return hunks.changed_part('val amount = 10', 'val amount = 250') end,
		expected = { old = { 13, 14 }, new = { 13, 15 } },
	},
	{
		name = 'changed_part: never cuts a character in two',
		run = function() return hunks.changed_part('price é end', 'price è end') end,
		expected = { old = { 6, 8 }, new = { 6, 8 } },
	},
	{
		name = 'base_range is identity without hunks',
		run = function() return base_range(baseline, 2, 3) end,
		expected = { 2, 3 },
	},
	{
		name = 'base_range shifts lines below an addition up',
		run = function() return base_range('one\nnew\nnewer\ntwo\nthree\nfour\n', 4, 5) end,
		expected = { 2, 3 },
	},
	{
		name = 'base_range shifts lines below a deletion down',
		run = function() return base_range('one\nfour\n', 2, 2) end,
		expected = { 4, 4 },
	},
	{
		name = 'base_range widens to the whole base side of a hunk it touches',
		run = function() return base_range('one\nTWO\nTHREE\nextra\nfour\n', 3, 5) end,
		expected = { 2, 4 },
	},
	{
		name = 'base_range of only added lines is nil',
		run = function() return base_range('one\nnew\nnewer\ntwo\nthree\nfour\n', 2, 3) end,
		expected = {},
	},
	{
		name = 'base_range spanning an addition keeps the surrounding lines',
		run = function() return base_range('one\nnew\ntwo\nthree\nfour\n', 1, 3) end,
		expected = { 1, 2 },
	},
	{
		name = 'base_lines are the old text without prefix',
		run = function()
			local list = hunks.list(baseline, 'one\nTWO\nfour\n')
			return hunks.base_lines(list[1], baseline)
		end,
		expected = { 'two', 'three' },
	},
	{
		name = 'base_lines of an addition are empty',
		run = function()
			local list = hunks.list(baseline, 'one\ntwo\nnew\nthree\nfour\n')
			return hunks.base_lines(list[1], baseline)
		end,
		expected = {},
	},
	{
		name = 'revert of an edit replaces its buffer lines',
		run = function() return revert('one\nTWO\nTHREE\nextra\nfour\n', 2) end,
		expected = { 1, 4, { 'two', 'three' } },
	},
	{
		name = 'revert of an addition removes the lines',
		run = function() return revert('one\ntwo\nnew\nthree\nfour\n', 3) end,
		expected = { 2, 3, {} },
	},
	{
		name = 'revert of a deletion inserts below the gap line',
		run = function() return revert('one\nfour\n', 1) end,
		expected = { 1, 1, { 'two', 'three' } },
	},
	{
		name = 'revert of a deletion above line 1 inserts at the top',
		run = function() return revert('three\nfour\n', 1) end,
		expected = { 0, 0, { 'one', 'two' } },
	},
	{
		name = 'new lines are add signs',
		run = function() return signs('one\ntwo\nnew\nnewer\nthree\nfour\n') end,
		expected = { '3:add', '4:add' },
	},
	{
		name = 'a gap is one delete sign on the line above it',
		run = function() return signs('one\nfour\n') end,
		expected = { '1:delete' },
	},
	{
		name = 'a gap above line 1 is a topdelete sign',
		run = function() return signs('three\nfour\n') end,
		expected = { '1:topdelete' },
	},
	{
		name = 'paired lines are change signs, surplus new lines are add signs',
		run = function() return signs('one\nTWO\nTHREE\nextra\nfour\n') end,
		expected = { '2:change', '3:change', '4:add' },
	},
	{
		name = 'a hunk that shrank ends in changedelete',
		run = function() return signs('one\nTWO\nfour\n') end,
		expected = { '2:changedelete' },
	},
	{
		name = 'starts are the first line of each hunk',
		run = function() return hunks.starts(hunks.list(baseline, 'ONE\ntwo\nthree\nFOUR\nfive\n')) end,
		expected = { 1, 4 },
	},
	{
		name = 'list carries the first buffer line of each hunk',
		run = function() return hunks.list(baseline, 'one\nTWO\nfour\nnew\n') end,
		expected = {
			{ a_start = 2, a_count = 2, b_start = 2, b_count = 1, lnum = 2 },
			{ a_start = 4, a_count = 0, b_start = 4, b_count = 1, lnum = 4 },
		},
	},
	{
		name = 'a deletion above line 1 sits on line 1',
		run = function() return hunks.list(baseline, 'two\nthree\nfour\n')[1].lnum end,
		expected = 1,
	},
	{
		name = 'at finds the hunk covering the line',
		run = function() return hunks.at(hunks.list(baseline, 'one\nTWO\nTHREE\nfour\nnew\n'), 3) end,
		expected = 1,
	},
	{
		name = 'at falls forward to the next hunk',
		run = function() return hunks.at(hunks.list(baseline, 'ONE\ntwo\nthree\nFOUR\n'), 2) end,
		expected = 2,
	},
	{
		name = 'at wraps to the first hunk past the last one',
		run = function() return hunks.at(hunks.list(baseline, 'ONE\ntwo\nthree\nfour\n'), 3) end,
		expected = 1,
	},
	{
		name = 'at is nil without hunks',
		run = function() return hunks.at({}, 1) end,
		expected = nil,
	},
	{
		name = 'added line shows only the new text',
		run = function() return preview('one\ntwo\nnew\nthree\nfour\n', 3) end,
		expected = { '+new' },
	},
	{
		name = 'deleted lines show on the line they vanished below',
		run = function() return preview('one\nfour\n', 1) end,
		expected = { '-two', '-three' },
	},
	{
		name = 'edited hunk shows old then new',
		run = function() return preview('one\nTWO\nTHREE\nextra\nfour\n', 4) end,
		expected = { '-two', '-three', '+TWO', '+THREE', '+extra' },
	},
	{
		name = 'empty lines inside a hunk are kept',
		run = function() return preview('one\n\nthree\nfour\n', 2) end,
		expected = { '-two', '+' },
	},
}

local failures = 0
for _, case in ipairs(cases) do
	local ok, actual = pcall(case.run)
	if ok and vim.deep_equal(actual, case.expected) then
		print('ok   ' .. case.name)
	else
		failures = failures + 1
		print('FAIL ' .. case.name)
		print('  expected ' .. vim.inspect(case.expected))
		print('  actual   ' .. vim.inspect(actual))
	end
end

os.exit(failures == 0 and 0 or 1)
