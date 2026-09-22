-- Window styling --------------------------------------------------------
-- Terminal Neovim cannot change the font face per window: the terminal
-- draws the glyphs. Changing the font itself is :Font (see lua/font/).
--
-- What works everywhere is per-window styling of the base text through
-- 'winhighlight'. Try it live:  :BufStyle italic   /  :BufStyle none

local buf_styles = {
	none = {},
	italic = { italic = true },
	bold = { bold = true },
	bolditalic = { bold = true, italic = true },
	underline = { underline = true },
}

-- Copy Normal's colours into each style group so the window keeps its
-- background and foreground; only the style attributes change.
local function define_style_groups()
	local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
	for name, attrs in pairs(buf_styles) do
		local hl = { fg = normal.fg, bg = normal.bg }
		for k, v in pairs(attrs) do hl[k] = v end
		vim.api.nvim_set_hl(0, "BufStyle_" .. name, hl)
	end
end
define_style_groups()
vim.api.nvim_create_autocmd("ColorScheme", { callback = define_style_groups })

-- :BufStyle {none|italic|bold|bolditalic|underline}
-- Applies to the current window only. Other windows are untouched.
vim.api.nvim_create_user_command("BufStyle", function(opts)
	local name = opts.args ~= "" and opts.args or "none"
	if not buf_styles[name] then
		vim.notify("BufStyle: unknown style '" .. name .. "'", vim.log.levels.ERROR)
		return
	end
	vim.wo.winhighlight = name == "none" and "" or ("Normal:BufStyle_" .. name)
end, {
	nargs = "?",
	complete = function() return vim.tbl_keys(buf_styles) end,
	desc = "Style the current window's base text",
})
