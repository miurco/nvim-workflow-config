local M = {}

function M.target(starts, from, direction)
	if #starts == 0 then return nil end

	if direction > 0 then
		for _, lnum in ipairs(starts) do
			if lnum > from then return lnum end
		end
		local wrap_to_first = starts[1]
		return wrap_to_first
	end

	for i = #starts, 1, -1 do
		if starts[i] < from then return starts[i] end
	end
	local wrap_to_last = starts[#starts]
	return wrap_to_last
end

return M
