local SHARE_THAT_MAKES_LINES_ALIKE = 0.4

local M = {}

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

local function added(start, count)
	local signs = {}
	for lnum = start, start + count - 1 do
		table.insert(signs, { lnum = lnum, kind = 'add' })
	end
	return signs
end

local function deleted(hunk)
	local gap_is_above_first_line = hunk.b_start == 0
	return { { lnum = hunk.lnum, kind = gap_is_above_first_line and 'topdelete' or 'delete' } }
end

local function edited(hunk)
	local paired = math.min(hunk.a_count, hunk.b_count)
	local signs = {}
	for lnum = hunk.b_start, hunk.b_start + paired - 1 do
		table.insert(signs, { lnum = lnum, kind = 'change' })
	end
	vim.list_extend(signs, added(hunk.b_start + paired, hunk.b_count - paired))

	local lines_vanished = hunk.a_count > hunk.b_count
	if lines_vanished then
		signs[#signs].kind = 'changedelete'
	end
	return signs
end

local function signs_of(hunk)
	if hunk.a_count == 0 then return added(hunk.b_start, hunk.b_count) end
	if hunk.b_count == 0 then return deleted(hunk) end
	return edited(hunk)
end

function M.signs(list)
	local all = {}
	for _, hunk in ipairs(list) do
		vim.list_extend(all, signs_of(hunk))
	end
	return all
end

function M.starts(list)
	return vim.tbl_map(function(hunk) return hunk.lnum end, list)
end

local function covers(hunk, lnum)
	if hunk.b_count == 0 then return lnum == hunk.lnum end
	return lnum >= hunk.b_start and lnum < hunk.b_start + hunk.b_count
end

function M.at(list, lnum)
	if #list == 0 then return nil end
	for index, hunk in ipairs(list) do
		if covers(hunk, lnum) or hunk.lnum > lnum then return index end
	end
	return 1
end

local function ends_before(hunk, lnum)
	if hunk.b_count == 0 then return hunk.b_start < lnum end
	return hunk.b_start + hunk.b_count - 1 < lnum
end

local function to_base(list, lnum, edge)
	local shift = 0
	for _, hunk in ipairs(list) do
		if covers(hunk, lnum) then
			if edge == 'first' then return hunk.a_count == 0 and hunk.a_start + 1 or hunk.a_start end
			return hunk.a_start + hunk.a_count - 1
		end
		if ends_before(hunk, lnum) then shift = shift + hunk.a_count - hunk.b_count end
	end
	return lnum + shift
end

function M.base_range(list, first, last)
	local base_first, base_last = to_base(list, first, 'first'), to_base(list, last, 'last')
	if base_first > base_last then return nil end
	return base_first, base_last
end

local function lines_of(text)
	local lines = vim.split(text, '\n', { plain = true })
	if lines[#lines] == '' then table.remove(lines) end
	return lines
end

local function prefixed(prefix, lines, start, count)
	local slice = {}
	for index = start, start + count - 1 do
		table.insert(slice, prefix .. lines[index])
	end
	return slice
end

function M.base_lines(hunk, baseline)
	return prefixed('', lines_of(baseline), hunk.a_start, hunk.a_count)
end

function M.revert(hunk, baseline)
	local start = hunk.b_count == 0 and hunk.b_start or hunk.b_start - 1
	return start, start + hunk.b_count, M.base_lines(hunk, baseline)
end

local function is_inside_a_character(text, index)
	local byte = text:byte(index)
	return byte ~= nil and byte >= 0x80 and byte < 0xC0
end

local function shared_ends(old, new)
	local limit = math.min(#old, #new)
	local prefix, suffix = 0, 0
	while prefix < limit and old:byte(prefix + 1) == new:byte(prefix + 1) do prefix = prefix + 1 end
	while prefix > 0 and is_inside_a_character(old, prefix + 1) do prefix = prefix - 1 end
	while suffix < limit - prefix and old:byte(#old - suffix) == new:byte(#new - suffix) do suffix = suffix + 1 end
	while suffix > 0 and is_inside_a_character(old, #old - suffix + 1) do suffix = suffix - 1 end
	return prefix, suffix
end

function M.changed_part(old, new)
	local prefix, suffix = shared_ends(old, new)
	local alike = prefix + suffix >= SHARE_THAT_MAKES_LINES_ALIKE * math.max(#old, #new)
	if not alike then return false end
	return { old = { prefix, #old - suffix }, new = { prefix, #new - suffix } }
end

local function where_removed_lines_show(hunk)
	if hunk.b_count > 0 then return hunk.b_start, true end
	if hunk.b_start == 0 then return 1, true end
	return hunk.b_start, false
end

function M.inline(list, baseline, buffer)
	local base, disk = lines_of(baseline), lines_of(buffer)
	return vim.tbl_map(function(hunk)
		local lnum, above = where_removed_lines_show(hunk)
		local parts = {}
		for offset = 0, math.min(hunk.a_count, hunk.b_count) - 1 do
			table.insert(parts, M.changed_part(base[hunk.a_start + offset], disk[hunk.b_start + offset]))
		end
		return {
			removed = M.base_lines(hunk, baseline),
			lnum = lnum,
			above = above,
			added = hunk.b_count > 0 and { hunk.b_start, hunk.b_start + hunk.b_count - 1 } or nil,
			parts = parts,
		}
	end, list)
end

function M.lines(hunk, baseline, buffer)
	local lines = prefixed('-', lines_of(baseline), hunk.a_start, hunk.a_count)
	return vim.list_extend(lines, prefixed('+', lines_of(buffer), hunk.b_start, hunk.b_count))
end

return M
