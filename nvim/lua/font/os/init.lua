-- Platform control channel to Ghostty. Every file in this directory
-- implements the same surface so the backends never branch on the OS:
--   ghostty_action(action, on_done)  run one Ghostty keybind action
--                                    (reload_config, set_font_size:16, ...)
--                                    and call on_done(ok, message)
local platform = vim.fn.has("mac") == 1 and "macos" or "linux"
return require("font.os." .. platform)
