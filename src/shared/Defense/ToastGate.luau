--!strict
--[[
	Cycle 7c item 5: a refused buy repeated fast (a held button, a bot, a
	child tapping) must not resend the same toast every 0.25 s. The toast is
	already on screen for 2.2 s, so the same refusal is sent again only after
	Gap seconds. A buy that works, or a different reason, always shows.
]]

local ToastGate = {}

ToastGate.Gap = 1.5

-- prev: when this refusal was last sent to this bear (nil = never).
function ToastGate.allow(prev: number?, now: number, gap: number?): boolean
	if prev == nil then
		return true
	end
	return now - prev >= (gap or ToastGate.Gap)
end

-- Key for one bear and one refusal reason.
function ToastGate.key(userId: number, reason: string): string
	return string.format("%d:%s", userId, reason)
end

return ToastGate
