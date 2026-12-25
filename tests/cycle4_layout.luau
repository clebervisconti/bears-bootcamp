--!strict
--[[
	Cycle 4 layout checks (Studio Device Simulator findings, 24 Dec).
	Run: lune run tests/cycle4_layout.luau
]]

local HudSlots = require("../src/shared/Defense/HudSlots")
local UiAudit = require("../src/shared/Defense/UiAudit")

local failed = 0
local passed = 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end

local function rect(name: string, b: HudSlots.Box): UiAudit.Rect
	return { name = name, x = b.x, y = b.y, w = b.w, h = b.h }
end

-- Finding 1: hold button / prompt chip in the top objective slot.
-- Short screens measured or listed in the scope: canvas size, top-bar band
-- (viewport pixels) and the canvas origin in viewport pixels.
type Short = { name: string, w: number, h: number, band: HudSlots.Box, top: number }
local shorts: { Short } = {
	-- iPhone 7 landscape: viewport 667 x 375, canvas 666 x 316 (measured).
	{ name = "iphone7", w = 666, h = 316, band = { x = 104, y = 0, w = 459, h = 58 }, top = 58 },
	{ name = "568x320", w = 568, h = 262, band = { x = 104, y = 0, w = 360, h = 58 }, top = 58 },
	-- iPhone 16 Pro: canvas 750 x 343 (measured).
	{
		name = "iphone16pro",
		w = 750,
		h = 343,
		band = { x = 150, y = 0, w = 500, h = 58 },
		top = 58,
	},
	-- No usable band: falls back to the in-canvas trophy row.
	{ name = "noband_666", w = 666, h = 316, band = { x = 0, y = 0, w = 0, h = 0 }, top = 0 },
	{ name = "noband_568", w = 568, h = 320, band = { x = 0, y = 0, w = 0, h = 0 }, top = 0 },
}

for _, s in shorts do
	local slots = HudSlots.place(s.w, s.h)
	local controls: { UiAudit.Rect } = {}
	for _, key in { "build", "shop", "roles", "pause", "hotbar", "items", "life", "lives", "coins" } do
		local b = slots[key]
		if b and b.w > 0 then
			table.insert(controls, rect(key, b))
		end
	end
	for _, combo in { { true, false }, { false, true }, { true, true } } do
		local holdOn, chipOn = combo[1], combo[2]
		local t = HudSlots.topSlot(s.w, s.h, s.band, s.top, holdOn, chipOn)
		local tag = string.format("%s hold=%s chip=%s", s.name, tostring(holdOn), tostring(chipOn))
		for _, part in { { "hold", t.hold, holdOn }, { "chip", t.chip, chipOn } } do
			local name, b, want = part[1] :: string, part[2] :: HudSlots.Box, part[3] :: boolean
			if b.w > 0 then
				check(tag .. " " .. name .. " 44 px", b.h >= 44 and b.w >= 44)
				check(tag .. " " .. name .. " top edge", b.y + b.h <= s.h * 0.2)
				check(
					tag .. " " .. name .. " clear",
					UiAudit.clearOf(rect(name, b), controls, s.w, s.h) == ""
				)
				if t.inBand then
					-- Inside Roblox's free top-bar band (above the canvas).
					local vy = b.y + s.top
					check(
						tag .. " " .. name .. " in band",
						vy >= s.band.y and vy + b.h <= s.band.y + s.band.h
					)
					check(
						tag .. " " .. name .. " band x",
						b.x >= s.band.x and b.x + b.w <= s.band.x + s.band.w
					)
				end
			elseif want then
				-- Only the hold may give way, and only when both want the slot.
				check(tag .. " " .. name .. " shown", name == "hold" and holdOn and chipOn)
			end
		end
		if t.hold.w > 0 and t.chip.w > 0 then
			check(tag .. " hold vs chip", not HudSlots.overlaps(t.hold, t.chip))
		end
	end
	local none = HudSlots.topSlot(s.w, s.h, s.band, s.top, false, false)
	check(s.name .. " nothing wanted", none.hold.w == 0 and none.chip.w == 0)
end

-- The old spot above the hotbar really was in the centre band on 666 x 316
-- (measured x=164 y=208 w=220 h=44): the check must catch it.
check(
	"old hold spot caught",
	UiAudit.clearOf({ name = "HoldSkip", x = 164, y = 208, w = 220, h = 44 }, {}, 666, 316) ~= ""
)

-- Finding 2: the act card (CartelaAto) stays on an edge on every screen;
-- on short screens it sits in the top edge band (top 20 %).
local screens = {
	{ 666, 316 },
	{ 568, 320 },
	{ 750, 343 },
	{ 667, 375 },
	{ 780, 360 },
	{ 844, 390 },
	{ 1080, 752 },
	{ 1081, 603 },
	{ 1920, 1020 },
	{ 1280, 720 },
}
for _, sz in screens do
	local w, h = sz[1], sz[2]
	local slots = HudSlots.place(w, h)
	local card = slots.card
	local tag = string.format("card %dx%d", w, h)
	check(tag .. " exists", card.w >= 120 and card.h >= 26)
	check(tag .. " not centre", UiAudit.clearOf(rect("card", card), {}, w, h) == "")
	for _, key in { "life", "lives", "coins", "build", "shop", "roles", "pause" } do
		check(tag .. " vs " .. key, not HudSlots.overlaps(card, slots[key]))
	end
	if h < 430 then
		check(tag .. " top band", card.y + card.h <= h * 0.2)
	end
end

-- Finding 3: the left column stays clear of the REAL thumbstick ring.
-- iPad 9 ring measured about x 58-206, y 566-712 on the 1080 x 752 canvas.
local rings = {
	{ name = "ipad9", w = 1080, h = 752, ring = { x = 58, y = 566, w = 148, h = 146 } },
	{ name = "iphone7", w = 666, h = 316, ring = { x = 30, y = 196, w = 100, h = 100 } },
	{ name = "iphone16pro", w = 750, h = 343, ring = { x = 40, y = 210, w = 110, h = 110 } },
	{ name = "1080p", w = 1920, h = 1020, ring = { x = 80, y = 760, w = 200, h = 200 } },
}
for _, r in rings do
	local slots = HudSlots.place(r.w, r.h, r.ring)
	local tag = "stick " .. r.name
	local ringRect = rect("ring", r.ring)
	for _, key in { "items", "line", "sign" } do
		local b = slots[key]
		if b.w > 0 then
			check(tag .. " " .. key .. " clear of ring", UiAudit.gap(rect(key, b), ringRect) >= 4)
			check(
				tag .. " " .. key .. " not centre",
				UiAudit.clearOf(rect(key, b), {}, r.w, r.h) == ""
			)
		end
	end
	if slots.items.w > 0 and slots.line.w > 0 then
		check(tag .. " line above items", slots.line.y + slots.line.h <= slots.items.y)
	end
	-- Without the ring the old layout is unchanged.
	local plain = HudSlots.place(r.w, r.h)
	local lower = HudSlots.place(r.w, r.h, { x = 0, y = r.h + 10, w = 100, h = 100 })
	check(tag .. " ring below changes nothing", lower.items.y == plain.items.y)
end
-- The iPad 9 case that printed PASS in cycle 3 must now be caught.
do
	local plain = HudSlots.place(1080, 752)
	check(
		"ipad9 old row touched ring",
		UiAudit.gap(rect("items", plain.items), rect("ring", rings[1].ring)) < 4
	)
end

-- Finding 4: labels never wrap inside a word. Fake GothamBold metrics:
-- about 0.62 x size per character (upper bound for these words).
local TextFit = require("../src/shared/Defense/TextFit")
local function fake(text: string, size: number): number
	return (utf8.len(text) or #text) * size * 0.62
end
-- 69 px slot on iPhone 7, touch: caption = 69 - (6 + 8) = 55 px, 40 px tall.
check("recarregar breaks at 13", TextFit.brokenWord("Recarregar", 13, fake, 55) ~= nil)
local text, size, ok = TextFit.choose(
	{ "Recarregar", "Recarga" },
	{ 13, 12, 11, 10, 9 },
	fake,
	55,
	40
)
check("short label fits", ok and TextFit.brokenWord(text, size, fake, 55) == nil)
check("short label chosen or smaller", text == "Recarga" or size < 13)
local t2, s2, ok2 = TextFit.choose({ "Recarregar", "Recarga" }, { 13, 12 }, fake, 130, 40)
check("desktop keeps full text", ok2 and t2 == "Recarregar" and s2 == 13)
check("two lines counted", TextFit.lines("Pistola\n12 / 30", 13, fake, 70) == 2)
local _, _, ok3 = TextFit.choose({ "Supercalifragilistico" }, { 10 }, fake, 20, 20)
check("nothing fits flagged", ok3 == false)

-- Finding 5: campaign rail shows only what can be used now.
local RailRule = require("../src/shared/Campaign/RailRule")
local function showOf(cs: string?, ph: string?, open: string?): { [string]: boolean }
	local v = RailRule.visible(cs, ph, open)
	return { build = v.build, shop = v.shop, roles = v.roles, pause = v.pause }
end
for _, cs in { "Traversal", "Climax", "Escape" } do
	local v = showOf(cs, "wave", nil)
	check("rail " .. cs .. " pause only", v.pause and not v.build and not v.shop and not v.roles)
end
local fw = showOf("Finale", "wave", nil)
check("rail finale wave pause only", fw.pause and not fw.build)
for _, cs in { "Resting", "ClimaxPrep", "FinalePrep" } do
	local v = showOf(cs, "build", nil)
	check("rail " .. cs .. " all", v.pause and v.build and v.shop and v.roles)
end
local fb = showOf("Finale", "break", nil)
check("rail finale break all", fb.build and fb.shop and fb.roles)
local open = showOf("Traversal", "wave", "shop")
check("rail open drawer stays", open.shop and not open.build)
-- Geometry: traversal on 666 x 316 is one compact 96 x 44 Pausa at the top.
for _, sz in { { 666, 316 }, { 568, 320 }, { 750, 343 } } do
	local w, h = sz[1], sz[2]
	local opts = { show = showOf("Traversal", "wave", nil), compactW = RailRule.CompactWidth }
	local slots = HudSlots.place(w, h, nil, opts)
	local tag = string.format("rail %dx%d", w, h)
	check(
		tag .. " pause compact",
		slots.pause.w <= 96 and slots.pause.w >= 44 and slots.pause.h >= 44
	)
	check(tag .. " pause at top", slots.pause.y == 4)
	check(tag .. " others hidden", slots.build.w == 0 and slots.shop.w == 0 and slots.roles.w == 0)
	local area = slots.pause.w * slots.pause.h
	check(tag .. " rail small", area <= 96 * 48)
	local rest =
		HudSlots.place(w, h, nil, { show = showOf("Resting", "build", nil), compactW = 96 })
	local controls = {}
	for _, key in { "build", "shop", "roles", "pause" } do
		local b = rest[key]
		check(tag .. " rest " .. key .. " 44", b.w >= 44 and b.w <= 96 and b.h >= 44)
		check(
			tag .. " rest " .. key .. " not centre",
			UiAudit.clearOf(rect(key, b), {}, w, h) == ""
		)
		table.insert(controls, rect(key, b))
	end
	for i = 1, #controls do
		for j = i + 1, #controls do
			check(tag .. " rest no overlap " .. i .. j, UiAudit.gap(controls[i], controls[j]) > 0)
		end
	end
	if rest.team.w > 0 then
		for _, c in controls do
			check(tag .. " team clear of " .. c.name, UiAudit.gap(rect("team", rest.team), c) > 0)
		end
	end
end
-- Defense (no rail options) is unchanged.
local def = HudSlots.place(666, 316)
check("defense rail unchanged", def.pause.w == 168 and def.pause.y == 4 + 3 * (44 + 6))

-- Finding 6: big screens. Scale rule and the overlap math at the scaled size.
do
	local tv = HudSlots.scaleFor(1920, 1080, true, true)
	-- Cycle 6 B3/B14: TV about 1.9, big non-touch canvases close to it.
	check("tv k 1.6-2.0", tv.k >= 1.6 and tv.k <= 2.0)
	check("tv safe pad", tv.padX >= 50 and tv.padY >= 30)
	local ally = HudSlots.scaleFor(1920, 1080, false, true)
	check("handheld gamepad k", ally.k >= 1.4 and ally.padX == 0)
	local desk = HudSlots.scaleFor(1920, 1020, false, false)
	check("desktop big k 1.4-1.75", desk.k >= 1.4 and desk.k <= 1.75)
	local small = HudSlots.scaleFor(1081, 603, false, false)
	check("desktop small k 1", small.k == 1)
	local phone = HudSlots.scaleFor(666, 316, false, false)
	check("phone k 1", phone.k == 1)
	local pad720 = HudSlots.scaleFor(1280, 720, false, true)
	check("gamepad 720p k 1", pad720.k == 1)
end
local bigScreens = {
	{ name = "xbox1080", w = 1920, h = 1080, tv = true, pad = true },
	{ name = "ally1080", w = 1920, h = 1080, tv = false, pad = true },
	{ name = "tv4k", w = 3840, h = 2160, tv = true, pad = true },
	{ name = "desk1080", w = 1920, h = 1020, tv = false, pad = false },
	{ name = "desk1440", w = 2560, h = 1380, tv = false, pad = false },
}
local plainKeys = {
	"life",
	"lives",
	"coins",
	"build",
	"shop",
	"roles",
	"pause",
	"hotbar",
	"items",
	"line",
	"card",
	"team",
}
for _, sc in bigScreens do
	local scale = HudSlots.scaleFor(sc.w, sc.h, sc.tv, sc.pad)
	for _, cs in { "Traversal", "Resting" } do
		local opts =
			{ show = showOf(cs, if cs == "Resting" then "build" else "wave", nil), compactW = nil }
		local slots = HudSlots.place(sc.w, sc.h, nil, opts, scale)
		local tag = string.format("scaled %s %s", sc.name, cs)
		check(tag .. " life taller", slots.life.h >= math.floor(34 * scale.k) - 1)
		local list = {}
		for _, key in plainKeys do
			local b = slots[key]
			if b and b.w > 0 then
				check(
					tag .. " " .. key .. " inside safe",
					b.x >= scale.padX
						and b.y >= scale.padY
						and b.x + b.w <= sc.w - scale.padX + 1
						and b.y + b.h <= sc.h - scale.padY + 1
				)
				check(
					tag .. " " .. key .. " not centre",
					key == "card" or UiAudit.clearOf(rect(key, b), {}, sc.w, sc.h) == ""
				)
				table.insert(list, rect(key, b))
			end
		end
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i], list[j]
				-- The act card shows only for 4 s at the start, over nothing else.
				if a.name ~= "card" and b.name ~= "card" then
					check(tag .. " " .. a.name .. " vs " .. b.name, not HudSlots.overlaps(a, b))
				end
			end
		end
	end
end

if failed > 0 then
	print(string.format("cycle4 layout: %d failed, %d passed", failed, passed))
	error("cycle4 layout checks failed")
end
print(string.format("cycle4 layout checks passed (%d)", passed))
