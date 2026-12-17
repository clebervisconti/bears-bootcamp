--!strict
--[[
	Match HUD boxes in screen pixels. MatchChrome applies these.
	Lives sit on the same row as health, to its right, and every box stays
	inside the canvas without covering another.
]]

local HudSlots = {}

export type Box = {
	x: number,
	y: number,
	w: number,
	h: number,
}

local GAP = 8
local MARGIN = 12

local function box(x: number, y: number, w: number, h: number): Box
	return { x = x, y = y, w = w, h = h }
end

function HudSlots.gap(): number
	return GAP
end

function HudSlots.overlaps(a: Box, b: Box): boolean
	if a.w <= 0 or a.h <= 0 or b.w <= 0 or b.h <= 0 then
		return false
	end
	return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

function HudSlots.inside(item: Box, width: number, height: number): boolean
	return item.x >= 0
		and item.y >= 0
		and item.w > 0
		and item.h > 0
		and item.x + item.w <= width + 0.5
		and item.y + item.h <= height + 0.5
end

function HudSlots.place(width: number, height: number): { [string]: Box }
	local w = math.max(1, width)
	local h = math.max(1, height)
	local short = h < 430
	local narrow = w < 520

	local trophyH = if short then 56 else 72
	local rowH = if short then 36 else 44
	local localeW = if narrow then 104 else 128
	local localeH = if short then 32 else 36
	local coinW = if narrow then 84 else 120
	local livesW = if narrow then 96 else 116
	local toastH = if short then 52 else 56
	local stepH = if short then 44 else 56
	local dockH = if short then 44 else 48
	local toolH = if short then 40 else 44

	local locale = box(w - MARGIN - localeW, 8, localeW, localeH)
	local bandRight = math.max(MARGIN + 80, locale.x - GAP)
	local trophyW = math.min(300, bandRight - MARGIN)
	local trophy = box(math.floor((MARGIN + bandRight - trophyW) / 2), 8, trophyW, trophyH)
	if HudSlots.overlaps(trophy, locale) or trophy.x + trophy.w > locale.x - GAP then
		trophy.w = math.max(64, locale.x - GAP - MARGIN)
		trophy.x = MARGIN
	end

	local rowY = trophy.y + trophy.h + GAP
	local lifeW = math.min(220, math.max(120, math.floor(w * 0.28)))
	local coins = box(w - MARGIN - coinW, rowY, coinW, rowH)
	local function used(lw: number, vw: number, cw: number): number
		return MARGIN + lw + GAP + vw + GAP + cw + MARGIN
	end
	while used(lifeW, livesW, coinW) > w and lifeW > 110 do
		lifeW -= 2
	end
	while used(lifeW, livesW, coinW) > w and livesW > 88 do
		livesW -= 2
	end
	while used(lifeW, livesW, coinW) > w and coinW > 72 do
		coinW -= 2
	end
	while used(lifeW, livesW, coinW) > w and lifeW > 72 do
		lifeW -= 2
	end
	coins.w = coinW
	coins.x = w - MARGIN - coinW
	local life = box(MARGIN, rowY, lifeW, rowH)
	local lives = box(life.x + life.w + GAP, rowY, livesW, rowH)
	if lives.x + lives.w + GAP > coins.x then
		local overflow = (lives.x + lives.w + GAP) - coins.x
		life.w = math.max(64, life.w - overflow)
		lives.x = life.x + life.w + GAP
		if lives.x + lives.w > coins.x - GAP then
			lives.w = math.max(64, coins.x - GAP - lives.x)
		end
	end

	local toast = box(MARGIN, rowY + rowH + GAP, math.max(64, w - MARGIN * 2), toastH)
	local step = box(MARGIN, toast.y + toast.h + GAP, math.max(64, w - MARGIN * 2), stepH)
	local dockW = math.min(352, math.max(64, w - MARGIN * 2))
	local dock = box(math.floor((w - dockW) / 2), step.y + step.h + GAP, dockW, dockH)
	local toolW = math.min(240, math.max(64, math.floor(w * 0.4)))
	local tool = box(math.floor((w - toolW) / 2), h - MARGIN - toolH, toolW, toolH)
	if dock.y + dock.h + GAP > tool.y then
		local block = dock.y + dock.h + GAP + toolH + MARGIN - h
		if block > 0 then
			local shrink = math.ceil(block / 3)
			toast.h = math.max(36, toast.h - shrink)
			step.y = toast.y + toast.h + GAP
			step.h = math.max(36, step.h - shrink)
			dock.y = step.y + step.h + GAP
			dock.h = math.max(36, dock.h - shrink)
			tool.y = math.max(dock.y + dock.h + GAP, h - MARGIN - toolH)
		end
	end

	return {
		life = life,
		lives = lives,
		coins = coins,
		trophy = trophy,
		locale = locale,
		toast = toast,
		step = step,
		dock = dock,
		tool = tool,
	}
end

return HudSlots
