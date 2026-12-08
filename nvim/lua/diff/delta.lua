local tints = require('diff.tints')

local TEXT = '#f8f8f2'
local FRAME = '#565f89'
local NUMBER = '#4f5258'
local REMOVED_NUMBER, ADDED_NUMBER = '#a3525a', '#5d8a5e'

local STYLES = {
	['file-style'] = TEXT,
	['file-decoration-style'] = FRAME .. ' ul',
	['hunk-header-decoration-style'] = FRAME .. ' box',
	['hunk-header-line-number-style'] = FRAME,
	['line-numbers-left-style'] = NUMBER,
	['line-numbers-right-style'] = NUMBER,
	['line-numbers-zero-style'] = NUMBER,
	['line-numbers-minus-style'] = REMOVED_NUMBER,
	['line-numbers-plus-style'] = ADDED_NUMBER,
	['minus-style'] = 'syntax ' .. tints.REMOVED,
	['minus-emph-style'] = 'syntax ' .. tints.REMOVED_PART,
	['minus-empty-line-marker-style'] = 'normal ' .. tints.REMOVED,
	['plus-style'] = 'syntax ' .. tints.ADDED,
	['plus-emph-style'] = 'syntax ' .. tints.ADDED_PART,
	['plus-empty-line-marker-style'] = 'normal ' .. tints.ADDED,
}

local flags = { 'delta', '--paging=never', '--line-numbers', '--width=$FZF_PREVIEW_COLUMNS' }
for name, style in vim.spairs(STYLES) do
	table.insert(flags, '--' .. name .. '=' .. vim.fn.shellescape(style))
end

return { in_a_preview = table.concat(flags, ' ') }
