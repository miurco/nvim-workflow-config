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
	local buffer_start, buffer_count = hunk[3], hunk[4]
	if buffer_count == 0 then
		return lnum == math.max(buffer_start, 1)
	end
	return lnum >= buffer_start and lnum < buffer_start + buffer_count
end

local function prefixed(prefix, lines, start, count)
	local slice = {}
	for index = start, start + count - 1 do
		table.insert(slice, prefix .. lines[index])
	end
	return slice
end

function M.preview(baseline, buffer, lnum)
	local hunks = vim.text.diff(baseline, buffer, { result_type = 'indices' })

	for _, hunk in ipairs(hunks) do
		if covers(hunk, lnum) then
			local preview = prefixed('-', lines_of(baseline), hunk[1], hunk[2])
			return vim.list_extend(preview, prefixed('+', lines_of(buffer), hunk[3], hunk[4]))
		end
	end
	return nil
end

return M
