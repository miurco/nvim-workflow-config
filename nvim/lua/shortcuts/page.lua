local MARGIN, INDENT, GAP = ' ', '   ', '   '

local M = { GAP = GAP }

local function label_width(groups)
	local width = 0
	for _, group in ipairs(groups) do
		for _, row in ipairs(group.rows) do
			width = math.max(width, #row.label)
		end
	end
	return width
end

local function flowed(shortcuts, room)
	local texts = {}
	for _, shortcut in ipairs(shortcuts) do
		local joined = texts[#texts] and texts[#texts] .. GAP .. shortcut
		if joined and vim.fn.strdisplaywidth(joined) <= room then
			texts[#texts] = joined
		else
			table.insert(texts, shortcut)
		end
	end
	return texts
end

function M.lines(groups, width)
	local labels = label_width(groups)
	local room = width - #INDENT - labels - #GAP
	local lines, marks = {}, {}

	local function add(line, from, text, highlight)
		table.insert(lines, line)
		table.insert(marks, { line = #lines - 1, from = from, to = from + #text, highlight = highlight })
	end

	for index, group in ipairs(groups) do
		if index > 1 then table.insert(lines, '') end
		add(MARGIN .. group.name, #MARGIN, group.name, 'Title')
		for _, row in ipairs(group.rows) do
			for nth, text in ipairs(flowed(row.shortcuts, room)) do
				local label = nth == 1 and row.label or ''
				local line = INDENT .. label .. (' '):rep(labels - #label) .. GAP .. text
				if nth == 1 then add(line, #INDENT, label, 'Comment') else table.insert(lines, line) end
			end
		end
	end
	return { lines = lines, marks = marks }
end

return M
