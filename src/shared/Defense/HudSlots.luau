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

-- Cycle 7b item 3: the act card gives way. On short screens it shares the
-- trophy row with the hold button / prompt chip (iPhone 7: HoldSkip
-- x 252 w 232, card x 366 w 190, both y 4). Keep the card if it is clear of
-- every busy box, else the alt box (the toast slot) if that is clear, else
-- no box (the card is not shown: the hold is the step to take now).
function HudSlots.cardAvoid(card: Box, busy: { Box }, alt: Box): Box
	local function clear(b: Box): boolean
		if b.w <= 0 or b.h <= 0 then
			return false
		end
		for _, o in busy do
			if HudSlots.overlaps(b, o) then
				return false
			end
		end
		return true
	end
	if clear(card) then
		return card
	end
	if clear(alt) then
		return alt
	end
	return box(0, 0, 0, 0)
end

-- Cycle 7c item 1: the hold button above the hotbar must stay out of the
-- centre band (x 33-67 %, y 20-78 %, as UiAudit). Xbox 1919 x 992 at
-- k 1.93: hold y 766 h 85, band bottom 773.8. Keep the hold if it is clear;
-- else shrink it down to start under the band (bottom unchanged, so the gap
-- to the hotbar stays) when minH still fits; else beside the hotbar on the
-- left, then the right, bottoms aligned; else unchanged.
function HudSlots.holdClearBand(
	hold: Box,
	hotbar: Box,
	width: number,
	height: number,
	minH: number
): Box
	local band = box(width * 0.33, height * 0.2, width * 0.34, height * 0.58)
	local function inBand(b: Box): boolean
		return b.x < band.x + band.w
			and band.x < b.x + b.w
			and b.y < band.y + band.h
			and band.y < b.y + b.h
	end
	if hold.w <= 0 or hold.h <= 0 or not inBand(hold) then
		return hold
	end
	local top = math.floor(band.y + band.h) + 2
	local bottom = hold.y + hold.h
	if bottom - top >= minH then
		return box(hold.x, top, hold.w, bottom - top)
	end
	if hotbar.w > 0 and hotbar.h > 0 then
		local y = math.min(height - MARGIN - hold.h, hotbar.y + hotbar.h - hold.h)
		local left = box(hotbar.x - 2 * GAP - hold.w, y, hold.w, hold.h)
		if left.x >= MARGIN and not inBand(left) then
			return left
		end
		local right = box(hotbar.x + hotbar.w + 2 * GAP, y, hold.w, hold.h)
		if right.x + right.w <= width - MARGIN and not inBand(right) then
			return right
		end
	end
	return hold
end

function HudSlots.inside(item: Box, width: number, height: number): boolean
	return item.x >= 0
		and item.y >= 0
		and item.w > 0
		and item.h > 0
		and item.x + item.w <= width + 0.5
		and item.y + item.h <= height + 0.5
end

-- Right edge kept for Atirar + Pular by the short-screen compact hotbar.
HudSlots.CompactRightKeep = 219 + 8

-- Short screens (canvas height < 430) in the campaign (cycle 4, finding 1):
-- the hold button ("Segure para...") and the prompt/progress chip live in
-- the top objective slot, never above the hotbar (that reached the centre
-- band on 666 x 316 / 568 x 320). Preferred: Roblox's top-bar band
-- (GuiService.TopbarInset, free of Roblox's own buttons by definition), in
-- place of the objective pill. Fallback when that band is too small: the
-- in-canvas trophy slot row (y 4, 44 tall, inside the top 20 %).
-- All boxes are returned in canvas pixels; canvasTop is the canvas origin in
-- viewport pixels, so boxes in the top-bar band have a negative y.
export type TopSlot = { hold: Box, chip: Box, inBand: boolean }
HudSlots.ChipShare = 0.6

function HudSlots.topSlot(
	canvasW: number,
	canvasH: number,
	band: Box,
	canvasTop: number,
	holdOn: boolean,
	chipOn: boolean
): TopSlot
	local none = box(0, 0, 0, 0)
	local out: TopSlot = { hold = none, chip = none, inBand = false }
	if not holdOn and not chipOn then
		return out
	end
	local H = 44
	local area: Box
	if band.h >= H + 4 and band.w >= 200 then
		local y = band.y + math.floor((band.h - H) / 2) - canvasTop
		area = box(band.x + 8, y, band.w - 16, H)
		out.inBand = true
	else
		local slots = HudSlots.place(canvasW, canvasH)
		local t = slots.trophy
		area = box(t.x, 4, t.w, H)
	end
	local maxW = 300
	if holdOn and chipOn then
		-- Cycle 6 B16: the prompt (what is right here, the next step) is the
		-- big one; the hold is the smaller one beside it, or gives way.
		local free = area.w - 8
		local chipW = math.min(maxW, math.floor(free * HudSlots.ChipShare))
		local holdW = math.min(maxW, free - chipW)
		if holdW >= 120 and chipW >= 120 then
			local total = chipW + holdW + 8
			local x0 = area.x + math.floor((area.w - total) / 2)
			out.chip = box(x0, area.y, chipW, H)
			out.hold = box(x0 + chipW + 8, area.y, holdW, H)
		else
			-- No room for both: the prompt is what can be done right now.
			local wOne = math.min(maxW, area.w)
			out.chip = box(area.x + math.floor((area.w - wOne) / 2), area.y, wOne, H)
		end
	else
		local wOne = math.min(maxW, area.w)
		local b = box(area.x + math.floor((area.w - wOne) / 2), area.y, wOne, H)
		if holdOn then
			out.hold = b
		else
			out.chip = b
		end
	end
	return out
end

-- stick: Roblox's real touch thumbstick ring in canvas pixels, when known
-- (cycle 4 finding 3: on iPad 9 it reaches about 186 px above the bottom,
-- higher than the 156 px zone). The left-edge column (items, bear line,
-- sign) then stays 8 px above it.
-- rail (campaign, cycle 4 finding 5): which of the four rail buttons are
-- shown (hidden ones get an empty box, shown ones stack from the top) and
-- whether entries are compact (RailRule.CompactWidth px wide).
export type RailOpts = { show: { [string]: boolean }, compactW: number? }

local function placeRaw(
	width: number,
	height: number,
	stick: Box?,
	rail: RailOpts?
): { [string]: Box }
	local w = math.max(1, width)
	local h = math.max(1, height)
	local short = h < 430
	local rowH = if short then 30 else 34
	-- Touch targets: 44 px minimum, 48 preferred (scope §10.2, E15-S4).
	-- Desktop rail is wide enough for "Funções · Construtor" beside the key pill.
	local railW = if w < 480 then 120 elseif w < 900 then 168 else 204
	local teamW = railW
	if rail and rail.compactW then
		railW = math.min(railW, rail.compactW)
	end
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
	local btnH = if short then 44 else 48
	local slots: { [string]: Box } = {}
	local stackAt = 0
	for _, name in names do
		if rail and rail.show[name] == false then
			slots[name] = box(0, 0, 0, 0)
		else
			slots[name] = box(railX, 4 + stackAt * (btnH + GAP), railW, btnH)
			stackAt += 1
		end
	end
	-- Bottom of the rail (the team list starts under it).
	local railBottom = 4 + stackAt * (btnH + GAP) - GAP

	-- Bottom edge, between the thumbstick and Atirar. Never the sightline.
	local crowded = w <= 1100 or h <= 720
	local leftKeep = if crowded then 156 else 24
	local rightKeep = if crowded then 274 else 160
	local hotH = if short then 44 else 48
	local span = (w - rightKeep) - leftKeep
	local hotW = math.min(420, math.max(0, span - 16))
	local hotX = leftKeep + math.max(0, math.floor((span - hotW) / 2))
	-- Compact layout on short screens (cycle 3, E15, working default): when
	-- the 274 px Atirar keep-out leaves slots under 44 px (568 x 320: 36 px),
	-- the hotbar takes 3 x 44 + 2 gaps, starting right after the thumbstick
	-- keep-out, as long as it ends before the measured Atirar + Pular
	-- footprint (Atirar 112 + gap 12 + Pular 70 + Roblox's 25 px margin
	-- = 219 px, plus 8). The thumbstick keep-out is unchanged, and MatchChrome
	-- still stops the hotbar before the live Atirar/Pular (TouchFit).
	local minHot = 3 * 44 + 2 * GAP
	if short and hotW < minHot then
		local compactX = leftKeep + 8
		if compactX + minHot <= w - HudSlots.CompactRightKeep then
			hotX = compactX
			hotW = minHot
		end
	end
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

	-- Campaign item row (E6): kit, suco, arremessável. Left edge, above the
	-- thumbstick zone (156 px), outside the centre band, far from Pular and
	-- Atirar. Horizontal when there is room, else a column. 44/48 px targets.
	local itemH = if short then 44 else 48
	local stickTop = h - 156 - 8
	if stick and stick.w > 0 and stick.h > 0 and stick.x < w * 0.5 then
		stickTop = math.min(stickTop, stick.y - 8)
	end
	local itemsMaxW = math.floor(w * 0.33) - MARGIN - 6
	local itemW = math.min(72, math.floor((itemsMaxW - GAP * 2) / 3))
	local items: Box
	local itemDir = "row"
	if itemW >= 44 then
		items = box(MARGIN, stickTop - itemH, itemW * 3 + GAP * 2, itemH)
	else
		itemDir = "column"
		itemW = itemH
		items = box(MARGIN, stickTop - (itemH * 3 + GAP * 2), itemW, itemH * 3 + GAP * 2)
	end
	if items.y < topBand + 8 then
		items = box(0, 0, 0, 0)
	end
	-- Bear lines (E12): one short caption above the item row, bottom-left.
	local lineH = 26
	local lineW = math.max(0, math.min(360, math.floor(w * 0.33) - MARGIN - 6))
	local lineY = (if items.h > 0 then items.y else stickTop) - 8 - lineH
	local line = box(MARGIN, lineY, lineW, lineH)
	if line.y < topBand + 8 then
		line = box(0, 0, 0, 0)
	end
	-- Teammate list (E11-S2): right edge under the four rail buttons, above
	-- Pular/Atirar (bottom 96 px kept: Roblox's jump button is 70-90 px with a
	-- 20 px margin). Rows are 22 px labels with a 2 px gap, at most 4 (the
	-- other bears). Zero rows on very short screens: then no list.
	-- teamRow: w = number of rows, h = row height.
	local teamRow = 22
	local teamTop = railBottom + GAP
	local teamFloor = h - 96
	local teamRows = math.clamp(math.floor((teamFloor - teamTop + 2) / (teamRow + 2)), 0, 4)
	local team = box(w - MARGIN - teamW, teamTop, teamW, teamRows * (teamRow + 2) - 2)
	if teamRows == 0 then
		team = box(0, 0, 0, 0)
	end
	slots.team = team
	slots.teamRow = box(0, 0, teamRows, teamRow)
	-- Horde warning sign (cycle 3): under the toast slot while it still ends
	-- inside the top 20 %, else the bear-line slot on the left edge (the
	-- line gives way while the sign shows).
	local sign = box(0, 0, 0, 0)
	if toast.h > 0 then
		local sy = toast.y + toast.h + 4
		if sy + 26 <= h * 0.2 then
			sign = box(toast.x, sy, toast.w, 26)
		end
	end
	if sign.w == 0 and line.w > 0 then
		sign = box(line.x, line.y, line.w, line.h)
	end
	slots.sign = sign
	slots.items = items
	slots.itemSize = box(0, 0, itemW, itemH)
	slots.itemColumn = box(0, 0, if itemDir == "column" then 1 else 0, 0)
	slots.line = line

	-- Act card (CartelaAto). Tall screens: under the vitals, left of the
	-- centre band, 52 px (title + line). Short screens (cycle 4 finding 2):
	-- the in-canvas trophy row of the top edge band (title only, 28 px);
	-- under the vitals it reached y 76 on 666 x 316, inside the band.
	local vitalsBottom = math.max(life.y + life.h, lives.y + lives.h, coins.y + coins.h)
	local cardW = math.max(150, math.min(320, math.floor(w * 0.33) - 14))
	local card = box(MARGIN, vitalsBottom + 8, cardW, 52)
	if short then
		if trophy.w >= 120 then
			card = box(trophy.x, 4, trophy.w, 28)
		elseif toast.h > 0 then
			card = box(toast.x, toast.y, toast.w, toast.h)
		else
			card = box(0, 0, 0, 0)
		end
	end
	slots.card = card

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

-- Big screens (cycle 4 finding 6): TV / gamepad at about 1080p and large
-- desktop canvases. The layout is computed on a virtual canvas of
-- (size - 2 * pad) / k and every box is multiplied by k and shifted by the
-- pad, so the overlap rules are exactly those of the smaller canvas (e.g.
-- 1920 x 1020 at k = 1.5 lays out as about 1203 x 640). pad keeps a TV safe
-- margin. k = 1 and pad = 0 return the plain layout.
export type Scale = { k: number, padX: number, padY: number }

-- Cycle 6 B3/B14: TV / gamepad at about 1.9 (was 1.4-1.6: slot and item
-- names read too small across the room), and big non-touch canvases (a
-- 7-inch 1080p handheld without touch looks like a desktop) close to it.
HudSlots.TvK = { per = 560, min = 1.6, max = 2.0 }
HudSlots.BigK = { per = 620, min = 1.4, max = 1.75 }
function HudSlots.scaleFor(viewW: number, viewH: number, tenFoot: boolean, gamepad: boolean): Scale
	if (tenFoot or gamepad) and viewH >= 900 then
		local k = math.clamp(viewH / HudSlots.TvK.per, HudSlots.TvK.min, HudSlots.TvK.max)
		-- TV safe area: about 3 % per side on a ten-foot interface.
		local padX = if tenFoot then math.floor(viewW * 0.03) else 0
		local padY = if tenFoot then math.floor(viewH * 0.03) else 0
		return { k = k, padX = padX, padY = padY }
	end
	if viewW >= 1600 and viewH >= 900 then
		return {
			k = math.clamp(viewH / HudSlots.BigK.per, HudSlots.BigK.min, HudSlots.BigK.max),
			padX = 0,
			padY = 0,
		}
	end
	return { k = 1, padX = 0, padY = 0 }
end

-- Cycle 6 B14: smallest text a child must read. Big screens (scaled HUD):
-- 2.2 % of the screen height; tablets (touch, 700+ px tall): 12 px; else 0.
HudSlots.TextShare = 0.022
HudSlots.TabletText = 12
function HudSlots.textFloor(viewH: number, k: number, touch: boolean): number
	if k > 1 then
		return math.ceil(viewH * HudSlots.TextShare)
	end
	if touch and viewH >= 700 then
		return HudSlots.TabletText
	end
	return 0
end

-- A raised size only where one line still fits the label's height.
function HudSlots.floored(size: number, floor: number, boxH: number): number
	if floor <= size then
		return size
	end
	local fits = math.floor(boxH / 1.15)
	return math.max(size, math.min(floor, fits))
end

-- Boxes that are not rectangles on the canvas: teamRow (w = row count,
-- h = row height), itemSize (a size), itemColumn (a flag).
local SIZE_ONLY = { itemSize = true }
local FLAGS = { itemColumn = true }

function HudSlots.place(
	width: number,
	height: number,
	stick: Box?,
	rail: RailOpts?,
	scale: Scale?
): { [string]: Box }
	if not scale or (scale.k == 1 and scale.padX == 0 and scale.padY == 0) then
		return placeRaw(width, height, stick, rail)
	end
	local k = math.max(0.5, scale.k)
	local px, py = scale.padX, scale.padY
	local vw = (width - 2 * px) / k
	local vh = (height - 2 * py) / k
	local vStick: Box? = nil
	if stick then
		vStick = box((stick.x - px) / k, (stick.y - py) / k, stick.w / k, stick.h / k)
	end
	local virtual = placeRaw(vw, vh, vStick, rail)
	local out: { [string]: Box } = {}
	for name, b in virtual do
		if FLAGS[name] then
			out[name] = b
		elseif name == "teamRow" then
			out[name] = box(0, 0, b.w, math.floor(b.h * k))
		elseif SIZE_ONLY[name] then
			out[name] = box(0, 0, math.floor(b.w * k), math.floor(b.h * k))
		elseif b.w <= 0 or b.h <= 0 then
			out[name] = box(0, 0, 0, 0)
		else
			local r = box(
				math.floor(px + b.x * k),
				math.floor(py + b.y * k),
				math.floor(b.w * k),
				math.floor(b.h * k)
			)
			-- The pad shifts left-edge widgets right; keep them out of the
			-- centre band (x 33 %, y 20-78 %) as on the unscaled canvas.
			local bandL = math.floor(width * 0.33) - 1
			local inBandY = r.y < height * 0.78 and r.y + r.h > height * 0.2
			if inBandY and r.x < bandL and r.x + r.w > bandL then
				r.w = bandL - r.x
			end
			out[name] = r
		end
	end
	return out
end

return HudSlots
