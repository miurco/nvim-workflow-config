local hunks = require('diff.hunks')

local baseline = 'one\ntwo\nthree\nfour\n'

local cases = {
	{
		name = 'added line shows only the new text',
		buffer = 'one\ntwo\nnew\nthree\nfour\n',
		lnum = 3,
		expected = { '+new' },
	},
	{
		name = 'deleted lines show on the line they vanished below',
		buffer = 'one\nfour\n',
		lnum = 1,
		expected = { '-two', '-three' },
	},
	{
		name = 'lines deleted above line 1 show on line 1',
		buffer = 'two\nthree\nfour\n',
		lnum = 1,
		expected = { '-one' },
	},
	{
		name = 'edited line shows old then new',
		buffer = 'one\nTWO\nthree\nfour\n',
		lnum = 2,
		expected = { '-two', '+TWO' },
	},
	{
		name = 'any line of a multi-line hunk shows the whole hunk',
		buffer = 'one\nTWO\nTHREE\nextra\nfour\n',
		lnum = 4,
		expected = { '-two', '-three', '+TWO', '+THREE', '+extra' },
	},
	{
		name = 'unchanged line has no preview',
		buffer = 'one\nTWO\nthree\nfour\n',
		lnum = 3,
		expected = nil,
	},
	{
		name = 'empty lines inside a hunk are kept',
		buffer = 'one\n\nthree\nfour\n',
		lnum = 2,
		expected = { '-two', '+' },
	},
}

local failures = 0
for _, case in ipairs(cases) do
	local actual = hunks.preview(baseline, case.buffer, case.lnum)
	if vim.deep_equal(actual, case.expected) then
		print('ok   ' .. case.name)
	else
		failures = failures + 1
		print('FAIL ' .. case.name)
		print('  expected ' .. vim.inspect(case.expected))
		print('  actual   ' .. vim.inspect(actual))
	end
end

os.exit(failures == 0 and 0 or 1)
