--!strict
--[[
	Where the touch Atirar button goes (scope §10.3, E15-S2). Pure: boxes in
	one shared absolute space (GuiObject.AbsolutePosition), so the Roblox
	JumpButton in PlayerGui.TouchGui and our ScreenGui (CoreUISafeInsets) can be
	compared even though the two ScreenGuis have different insets. MatchChrome
	converts the result back into the HUD's own canvas.

	Rule: Atirar never overlaps Pular and keeps at least 12 px between them,
	never covers the top-right rail, and stays inside the HUD canvas.
]]

export type Box = { x: number, y: number, w: number, h: number }

local TouchFit = {}

TouchFit.JumpGap = 12
TouchFit.Gap = 8
TouchFit.Margin = 8

function TouchFit.overlaps(a: Box, b: Box): boolean
	if a.w <= 0 or a.h <= 0 or b.w <= 0 or b.h <= 0 then
		return false
	end
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- The centre band that must stay empty during play (scope §10): x 33-67 %,
-- y 20-78 % of the canvas. Passed to fire() as an area to avoid.
function TouchFit.centerBand(canvas: Box): Box
	return {
		x = canvas.x + canvas.w * 0.33,
		y = canvas.y + canvas.h * 0.2,
		w = canvas.w * 0.34,
		h = canvas.h * 0.58,
	}
end

-- Clear distance between two boxes along the axis that separates them
-- (negative when they overlap).
function TouchFit.gap(a: Box, b: Box): number
	local dx = math.max(b.x - (a.x + a.w), a.x - (b.x + b.w))
	local dy = math.max(b.y - (a.y + a.h), a.y - (b.y + b.h))
	return math.max(dx, dy)
end

local function inside(item: Box, canvas: Box, margin: number): boolean
	return item.x >= canvas.x + margin - 0.5
		and item.y >= canvas.y + margin - 0.5
		and item.x + item.w <= canvas.x + canvas.w - margin + 0.5
		and item.y + item.h <= canvas.y + canvas.h - margin + 0.5
end

local function clear(item: Box, avoid: { Box }, gap: number): boolean
	for _, other in avoid do
		if other.w > 0 and other.h > 0 and TouchFit.gap(item, other) < gap then
			return false
		end
	end
	return true
end

-- canvas: the HUD ScreenGui rectangle. jump: the live JumpButton (nil when
-- there is no TouchGui yet). avoid: other controls (top-right rail).
function TouchFit.fire(canvas: Box, size: { w: number, h: number }, jump: Box?, avoid: { Box }): Box
	local m = TouchFit.Margin
	local w, h = size.w, size.h
	local bottom = canvas.y + canvas.h - m - h
	local right = canvas.x + canvas.w - m - w
	if not jump or jump.w <= 0 or jump.h <= 0 then
		return { x = right, y = bottom, w = w, h = h }
	end
	local g = TouchFit.JumpGap
	local function ok(item: Box): boolean
		return inside(item, canvas, m)
			and TouchFit.gap(item, jump) >= g
			and clear(item, avoid, TouchFit.Gap)
	end
	local centerY = jump.y + jump.h / 2 - h / 2
	local candidates: { Box } = {
		-- Left of Pular, level with its middle.
		{ x = jump.x - g - w, y = math.clamp(centerY, canvas.y + m, bottom), w = w, h = h },
		-- Left of Pular, on the bottom row.
		{ x = jump.x - g - w, y = bottom, w = w, h = h },
		-- Above Pular, right-aligned with it.
		{ x = math.min(right, jump.x + jump.w - w), y = jump.y - g - h, w = w, h = h },
	}
	for _, item in candidates do
		if ok(item) then
			return item
		end
	end
	-- Slide left along the bottom until nothing is hit.
	local x = jump.x - g - w
	while x >= canvas.x + m do
		local item = { x = x, y = bottom, w = w, h = h }
		if ok(item) then
			return item
		end
		x -= 4
	end
	-- Last resort: above the jump button even if it touches the rail gap.
	return {
		x = math.max(canvas.x + m, jump.x + jump.w - w),
		y = math.max(canvas.y + m, jump.y - g - h),
		w = w,
		h = h,
	}
end

-- Right edge the hotbar (rows top..bottom) may use: left of Atirar and of
-- Pular when they share those rows, with a gap.
function TouchFit.hotbarRight(
	canvasRight: number,
	top: number,
	bottom: number,
	fire: Box?,
	jump: Box?
): number
	local limit = canvasRight - 12
	local function rows(b: Box): boolean
		return b.w > 0 and b.y < bottom + TouchFit.Gap and top - TouchFit.Gap < b.y + b.h
	end
	if fire and rows(fire) then
		limit = math.min(limit, fire.x - TouchFit.Gap)
	end
	if jump and rows(jump) then
		limit = math.min(limit, jump.x - TouchFit.JumpGap)
	end
	return limit
end

return TouchFit
