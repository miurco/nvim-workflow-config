local M = {}

local function added(buffer_start, buffer_count)
	local signs = {}
	for lnum = buffer_start, buffer_start + buffer_count - 1 do
		table.insert(signs, { lnum = lnum, kind = 'add' })
	end
	return signs
end

local function deleted(buffer_start)
	local gap_is_above_first_line = buffer_start == 0
	if gap_is_above_first_line then
		return { { lnum = 1, kind = 'topdelete' } }
	end
	return { { lnum = buffer_start, kind = 'delete' } }
end

local function edited(baseline_count, buffer_start, buffer_count)
	local paired = math.min(baseline_count, buffer_count)
	local signs = {}
	for lnum = buffer_start, buffer_start + paired - 1 do
		table.insert(signs, { lnum = lnum, kind = 'change' })
	end

	local surplus = buffer_count - paired
	vim.list_extend(signs, added(buffer_start + paired, surplus))

	local lines_vanished = baseline_count > buffer_count
	if lines_vanished then
		signs[#signs].kind = 'changedelete'
	end
	return signs
end

function M.signs(baseline, buffer)
	local all = {}
	local hunks = vim.text.diff(baseline, buffer, { result_type = 'indices' })

	for index, hunk in ipairs(hunks) do
		local baseline_count, buffer_start, buffer_count = hunk[2], hunk[3], hunk[4]
		local signs
		if baseline_count == 0 then
			signs = added(buffer_start, buffer_count)
		elseif buffer_count == 0 then
			signs = deleted(buffer_start)
		else
			signs = edited(baseline_count, buffer_start, buffer_count)
		end

		for _, sign in ipairs(signs) do
			sign.hunk = index
			table.insert(all, sign)
		end
	end
	return all
end

function M.starts(signs)
	local lnums, previous_hunk = {}, nil
	for _, sign in ipairs(signs) do
		if sign.hunk ~= previous_hunk then
			table.insert(lnums, sign.lnum)
			previous_hunk = sign.hunk
		end
	end
	return lnums
end

local function lines_of(text)
	local lines = vim.split(text, '\n', { plain = true })
	if lines[#lines] == '' then table.remove(lines) end
	return lines
end

local function covers(hunk, lnum)
	if hunk.b_count == 0 then return lnum == hunk.lnum end
	return lnum >= hunk.b_start and lnum < hunk.b_start + hunk.b_count
end

local function prefixed(prefix, lines, start, count)
	local slice = {}
	for index = start, start + count - 1 do
		table.insert(slice, prefix .. lines[index])
	end
	return slice
end

function M.list(baseline, buffer)
	local list = {}
	for _, hunk in ipairs(vim.text.diff(baseline, buffer, { result_type = 'indices' })) do
		table.insert(list, {
			a_start = hunk[1], a_count = hunk[2], b_start = hunk[3], b_count = hunk[4],
			lnum = math.max(hunk[3], 1),
		})
	end
	return list
end

function M.at(list, lnum)
	if #list == 0 then return nil end
	for index, hunk in ipairs(list) do
		if covers(hunk, lnum) or hunk.lnum > lnum then return index end
	end
	return 1
end

function M.lines(hunk, baseline, buffer)
	local lines = prefixed('-', lines_of(baseline), hunk.a_start, hunk.a_count)
	return vim.list_extend(lines, prefixed('+', lines_of(buffer), hunk.b_start, hunk.b_count))
end

return M
