--!strict
--[[
	Match HUD boxes in screen pixels. MatchChrome applies these.
	The canvas is already inside the top-bar safe area. Every box keeps
	padding, and the center of the screen stays empty.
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
local TOP = 8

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
	local narrow = w < 700

	local rowH = if short then 40 else 44
	local pauseW = if narrow then 76 else 88
	local livesW = if narrow then 100 else 120
	local coinW = if narrow then 112 else 136
	local lifeW = math.min(240, math.max(96, math.floor(w * 0.28)))

	local function rowWidth(pause: number, life: number, lives: number, coins: number): number
		return MARGIN + pause + GAP + life + GAP + lives + GAP + coins + MARGIN
	end

	while rowWidth(pauseW, lifeW, livesW, coinW) > w and lifeW > 72 do
		lifeW -= 2
	end
	while rowWidth(pauseW, lifeW, livesW, coinW) > w and pauseW > 64 do
		pauseW -= 2
	end
	while rowWidth(pauseW, lifeW, livesW, coinW) > w and coinW > 96 do
		coinW -= 2
	end
	while rowWidth(pauseW, lifeW, livesW, coinW) > w and livesW > 88 do
		livesW -= 2
	end
	while rowWidth(pauseW, lifeW, livesW, coinW) > w and lifeW > 64 do
		lifeW -= 2
	end

	local pause = box(MARGIN, TOP, pauseW, rowH)
	local life = box(pause.x + pause.w + GAP, TOP, lifeW, rowH)
	local lives = box(life.x + life.w + GAP, TOP, livesW, rowH)
	local coins = box(w - MARGIN - coinW, TOP, coinW, rowH)

	local trophyH = if short then 36 else 44
	local trophyW = math.min(280, math.max(64, w - MARGIN * 2))
	local trophy = box(math.floor((w - trophyW) / 2), TOP + rowH + GAP, trophyW, trophyH)

	local toastH = 32
	local toastW = math.min(420, math.max(64, w - MARGIN * 2))
	local toast = box(math.floor((w - toastW) / 2), trophy.y + trophy.h + GAP, toastW, toastH)

	local edgeH = if short then 40 else 44
	local helpW = if narrow then 76 else 84
	local buildW = if narrow then 112 else 128
	local edgeY = toast.y + toast.h + GAP
	local help = box(MARGIN, edgeY, helpW, edgeH)
	local build = box(w - MARGIN - buildW, edgeY, buildW, edgeH)

	local toolH = if short then 40 else 44
	local tool = box(0, h - MARGIN - toolH, 0, toolH)
	local side = helpW + buildW + GAP * 2
	tool.w = math.min(280, math.max(96, w - MARGIN * 2 - side))
	tool.x = math.floor((w - tool.w) / 2)

	local function edgeHitsTool(): boolean
		return help.y + help.h + GAP > tool.y
	end
	if edgeHitsTool() then
		local block = help.y + help.h + GAP - tool.y
		trophy.h = math.max(28, trophy.h - math.ceil(block / 2))
		toast.y = trophy.y + trophy.h + GAP
		toast.h = math.max(28, toast.h - math.ceil(block / 2))
		edgeY = toast.y + toast.h + GAP
		help.y = edgeY
		build.y = edgeY
	end
	if help.x + help.w + GAP > build.x then
		local share = math.max(64, math.floor((w - MARGIN * 2 - GAP) / 2))
		help.w = math.min(help.w, share)
		build.w = math.min(build.w, share)
		build.x = w - MARGIN - build.w
	end

	return {
		pause = pause,
		life = life,
		lives = lives,
		coins = coins,
		trophy = trophy,
		toast = toast,
		help = help,
		build = build,
		tool = tool,
	}
end

return HudSlots
