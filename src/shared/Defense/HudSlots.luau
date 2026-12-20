--!strict
--[[
	Match HUD boxes in screen pixels. MatchChrome applies these.
	The canvas is already inside the top-bar safe area.

	During a fight the chrome is a top-left vital cluster, a thin wave
	pill, four buttons tucked at the top-right, and a hotbar on the
	bottom edge. 	Menus use the left drawer, which stops before the
	center third and above the hotbar.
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
	-- Desktop rail is wide enough for "Funções · Construtor" beside the key pill.
	local railW = if w < 480 then 120 elseif w < 900 then 168 else 204
	local railX = w - MARGIN - railW

	local lifeW = if w < 700 then 136 else 160
	local livesW = 96
	local coinW = 108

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

	-- The pistol and the knife live on the bottom hotbar, not beside Vida.
	local tool = box(0, 0, 0, 0)

	local freeL = row1Right() + GAP
	local freeR = railX - GAP
	local freeW = math.max(0, freeR - freeL)
	local pillW = math.min(420, freeW)
	local centered = math.floor((w - pillW) / 2)
	local pillX = if centered >= freeL and centered + pillW <= freeR then centered else freeL
	local trophy = box(pillX, 4, math.max(0, pillW), pillH)

	local toastW = math.min(420, freeW)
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

	-- Four buttons, tucked at the top-right: Construir, Loja, Funções, Pausa.
	local names = { "build", "shop", "roles", "pause" }
	local btnH = if short then 30 else 34
	local slots: { [string]: Box } = {}
	for index, name in names do
		slots[name] = box(railX, 4 + (index - 1) * (btnH + GAP), railW, btnH)
	end

	-- Bottom edge, between the thumbstick and Atirar. Never the sightline.
	local crowded = w <= 1100 or h <= 720
	local leftKeep = if crowded then 156 else 24
	local rightKeep = if crowded then 274 else 160
	local hotH = if short then 40 else 44
	local span = (w - rightKeep) - leftKeep
	local hotW = math.min(420, math.max(0, span - 16))
	local hotX = leftKeep + math.max(0, math.floor((span - hotW) / 2))
	local hotY = h - 8 - hotH
	if hotW < 72 then
		hotW = 0
		hotH = 0
	end
	local hotbar = box(hotX, hotY, hotW, hotH)

	local topBand = math.max(
		life.y + life.h,
		lives.y + lives.h,
		coins.y + coins.h,
		tool.y + tool.h,
		trophy.y + trophy.h
	)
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
	-- The left drawer stays above the hotbar and scrolls. On a short phone
	-- it covers the thumbstick only while open; MatchChrome hides the stick then.
	local floorY = math.min(h - 8, hotbar.y - 8)
	local drawer = box(MARGIN, drawerTop, math.max(1, drawerW), math.max(60, floorY - drawerTop))

	slots.life = life
	slots.lives = lives
	slots.coins = coins
	slots.tool = tool
	slots.trophy = trophy
	slots.toast = toast
	slots.hotbar = hotbar
	slots.drawer = drawer
	return slots
end

return HudSlots
