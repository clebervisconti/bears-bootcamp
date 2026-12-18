--!strict
--[[
	Match HUD boxes in screen pixels. MatchChrome applies these.
	The canvas is already inside the top-bar safe area.

	During a fight the only chrome is a top-left vital cluster, a thin
	wave pill on the top edge, and a slim button rail on the right.
	Menus use the left drawer, which stops before the center third.
]]

local HudSlots = {}

export type Box = {
	x: number,
	y: number,
	w: number,
	h: number,
}

local GAP = 6
local MARGIN = 8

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
	local rowH = if short then 30 else 34
	local railW = if w < 480 then 76 else 92
	local railX = w - MARGIN - railW

	local lifeW = if w < 700 then 136 else 160
	local livesW = 96
	local coinW = 108
	local toolW = 210

	local life = box(MARGIN, 4, lifeW, rowH)
	local lives = box(life.x + life.w + GAP, 4, livesW, rowH)
	local coins = box(lives.x + lives.w + GAP, 4, coinW, rowH)
	local pillH = 26

	local function row1Right(): number
		local right = MARGIN
		for _, item in { life, lives, coins } do
			if item.y < 4 + pillH and 4 < item.y + item.h then
				right = math.max(right, item.x + item.w)
			end
		end
		return right
	end

	if railX - GAP - (row1Right() + GAP) < 120 then
		coins.x = MARGIN
		coins.y = 4 + rowH + 4
		if railX - GAP - (row1Right() + GAP) < 100 then
			lives.x = MARGIN
			lives.y = coins.y
			coins.x = lives.x + lives.w + GAP
			if coins.x + coins.w > railX - GAP then
				coins.w = math.max(96, railX - GAP - coins.x)
			end
		end
	end

	local row2 = 4 + rowH + 4
	local toolH = if short then 24 else 26
	local tool = box(MARGIN, row2, math.min(toolW, railX - GAP - MARGIN), toolH)
	local function onRow2(item: Box): boolean
		return item.y >= row2 - 1
	end
	if onRow2(lives) or onRow2(coins) then
		local right = MARGIN
		if onRow2(lives) then
			right = math.max(right, lives.x + lives.w)
		end
		if onRow2(coins) then
			right = math.max(right, coins.x + coins.w)
		end
		tool.x = right + GAP
		tool.y = row2
		tool.w = toolW
		if tool.x + tool.w > railX - GAP then
			tool.w = math.max(100, railX - GAP - tool.x)
		end
		if tool.w < 150 then
			tool.x = MARGIN
			tool.y = row2
			tool.w = math.min(toolW, railX - GAP - MARGIN)
			local drop = tool.y + tool.h + 4
			local centerY = h * 0.2
			if drop + rowH <= centerY then
				if onRow2(lives) then
					lives.y = drop
				end
				if onRow2(coins) then
					coins.y = drop
				end
			else
				if onRow2(lives) then
					lives.y = row2
				end
				if onRow2(coins) then
					coins.y = row2
				end
				right = MARGIN
				if onRow2(lives) then
					right = math.max(right, lives.x + lives.w)
				end
				if onRow2(coins) then
					right = math.max(right, coins.x + coins.w)
				end
				tool.x = right + GAP
				tool.y = row2
				tool.w = math.max(100, railX - GAP - tool.x)
			end
		end
	end

	local freeL = row1Right() + GAP
	local freeR = railX - GAP
	local freeW = math.max(0, freeR - freeL)
	local pillW = math.min(280, freeW)
	local centered = math.floor((w - pillW) / 2)
	local pillX = if centered >= freeL and centered + pillW <= freeR then centered else freeL
	local trophy = box(pillX, 4, math.max(0, pillW), pillH)

	local toastW = math.min(280, freeW)
	local toast = box(freeL + math.floor((freeW - toastW) / 2), trophy.y + trophy.h + 4, toastW, 26)
	local function hitsVitals(item: Box): boolean
		return HudSlots.overlaps(item, life)
			or HudSlots.overlaps(item, lives)
			or HudSlots.overlaps(item, coins)
			or HudSlots.overlaps(item, tool)
			or HudSlots.overlaps(item, trophy)
	end
	if hitsVitals(toast) or toast.y + toast.h > h * 0.2 then
		toast.w = 0
		toast.h = 0
	end

	local railTop = 4
	local railBottom = h - 88
	local names = { "pause", "build", "actions", "roles", "shop", "week" }
	local avail = math.max(30, railBottom - railTop)
	local btnH = math.clamp(math.floor((avail - GAP * 5) / 6), 24, 36)
	local slots: { [string]: Box } = {}
	for index, name in names do
		slots[name] = box(railX, railTop + (index - 1) * (btnH + GAP), railW, btnH)
	end

	local topBand = math.max(life.y + life.h, lives.y + lives.h, coins.y + coins.h, tool.y + tool.h, trophy.y + trophy.h)
	if toast.h > 0 then
		topBand = math.max(topBand, toast.y + toast.h)
	end
	local drawerTop = topBand + 8
	local drawerW = math.min(260, math.floor(w * 0.32) - MARGIN)
	local limit = math.floor(w * 0.33) - MARGIN - 6
	if drawerW > limit then
		drawerW = limit
	end
	if w >= 900 then
		drawerW = math.min(260, limit)
	end
	local drawer = box(MARGIN, drawerTop, math.max(1, drawerW), math.max(60, h - 8 - drawerTop))

	slots.life = life
	slots.lives = lives
	slots.coins = coins
	slots.tool = tool
	slots.trophy = trophy
	slots.toast = toast
	slots.drawer = drawer
	return slots
end

return HudSlots
