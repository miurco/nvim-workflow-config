local tints = require('diff.tints')

local namespace = vim.api.nvim_create_namespace('diff.inline')
local OVER_THE_SYNTAX = 200

require('diff.highlights').tint({
	DiffInlineAdded = tints.ADDED,
	DiffInlineAddedPart = tints.ADDED_PART,
	DiffInlineRemoved = tints.REMOVED,
	DiffInlineRemovedPart = tints.REMOVED_PART,
})

local M = {}

local function is_a_range(range)
	return range[2] > range[1]
end

local function removed_line(text, part, tab)
	local pieces = { { text, 'DiffInlineRemoved' } }
	if part and is_a_range(part.old) then
		pieces = {
			{ text:sub(1, part.old[1]), 'DiffInlineRemoved' },
			{ text:sub(part.old[1] + 1, part.old[2]), 'DiffInlineRemovedPart' },
			{ text:sub(part.old[2] + 1), 'DiffInlineRemoved' },
		}
	end
	table.insert(pieces, { (' '):rep(vim.o.columns), 'DiffInlineRemoved' })
	return vim.tbl_map(function(piece) return { (piece[1]:gsub('\t', tab)), piece[2] } end, pieces)
end

local function show_removed(bufnr, change)
	if #change.removed == 0 then return end
	local tab = (' '):rep(vim.bo[bufnr].tabstop)
	local lines = {}
	for index, text in ipairs(change.removed) do
		table.insert(lines, removed_line(text, change.parts[index], tab))
	end
	vim.api.nvim_buf_set_extmark(bufnr, namespace, change.lnum - 1, 0, { virt_lines = lines, virt_lines_above = change.above })
end

local function tint_added(bufnr, change)
	if not change.added then return end
	for lnum = change.added[1], change.added[2] do
		local part = change.parts[lnum - change.added[1] + 1]
		vim.api.nvim_buf_set_extmark(bufnr, namespace, lnum - 1, 0, {
			end_row = lnum, hl_group = 'DiffInlineAdded', hl_eol = true, priority = OVER_THE_SYNTAX,
		})
		if part and is_a_range(part.new) then
			vim.api.nvim_buf_set_extmark(bufnr, namespace, lnum - 1, part.new[1], {
				end_col = part.new[2], hl_group = 'DiffInlineAddedPart', priority = OVER_THE_SYNTAX + 1,
			})
		end
	end
end

function M.clear(bufnr)
	vim.api.nvim_buf_clear_namespace(bufnr, namespace, 0, -1)
end

function M.draw(bufnr, changes)
	M.clear(bufnr)
	for _, change in ipairs(changes) do
		show_removed(bufnr, change)
		tint_added(bufnr, change)
	end
end

return M
