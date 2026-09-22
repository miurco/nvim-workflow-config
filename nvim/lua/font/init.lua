-- Fonts -------------------------------------------------------------------
-- The font is chosen by the process that paints the pixels: the terminal.
-- Terminal Neovim cannot change it itself, so :Font rewrites the terminal's
-- config and asks it to reload. Only Ghostty is supported.
--
-- Layout:
--   font/catalog.lua       installed families (fontconfig), platform neutral
--   font/backends/*.lua    one file per terminal: detect(), apply(family, size)
--   font/os/*.lua          one file per platform: the control channel to Ghostty

local catalog = require("font.catalog")
local ghostty = require("font.backends.ghostty")
local backends = { ghostty }

local function current_backend()
	for _, b in ipairs(backends) do
		if b.detect() then return b end
	end
end

-- Font names contain spaces, so completion matches the whole typed argument
-- and replaces only the current word.
local function complete_family(arglead, cmdline)
	local typed = cmdline:match("^%s*%S+%s+(.*)$") or ""
	local before = typed:sub(1, #typed - #arglead)
	local matches = {}
	for _, family in ipairs(catalog.installed()) do
		if family:lower():sub(1, #typed) == typed:lower() then
			table.insert(matches, family:sub(#before + 1))
		end
	end
	return matches
end

-- :Font {family}[:hN]   e.g.  :Font JetBrainsMono Nerd Font:h14
vim.api.nvim_create_user_command("Font", function(opts)
	local family, size = opts.args:match("^(.-):h(%d+%.?%d*)$")
	family = family or opts.args
	local backend = current_backend()
	if not backend then
		vim.notify(
			"Font: no backend for TERM_PROGRAM=" .. tostring(vim.env.TERM_PROGRAM)
				.. "; change the font in the terminal's settings",
			vim.log.levels.WARN
		)
		return
	end
	backend.apply(family, size)
end, {
	nargs = "+",
	complete = complete_family,
	desc = "Set the terminal font (Ghostty)",
})

-- :FontSize {N}  Ghostty only: instant, per-terminal, no config write.
vim.api.nvim_create_user_command("FontSize", function(opts)
	if not ghostty.detect() then
		vim.notify("FontSize: only implemented for Ghostty", vim.log.levels.WARN)
		return
	end
	ghostty.set_size(opts.args, function(ok, err)
		if not ok then vim.notify("FontSize: " .. err, vim.log.levels.ERROR) end
	end)
end, { nargs = 1, desc = "Set the Ghostty font size for this terminal" })
