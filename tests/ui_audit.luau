--!strict
--[[
	UI audit geometry (E15-S3): small targets, overlaps (nested buttons are
	not overlaps), jump-vs-shoot gap, centre band. Also feeds the real HUD
	boxes (HudSlots) for 9 screens plus a JumpButton and Atirar placed by
	TouchFit, so the audit and the layout agree.
	Run: lune run tests/ui_audit.luau
]]

local UiAudit = require("../src/shared/Defense/UiAudit")
local HudSlots = require("../src/shared/Defense/HudSlots")
local TouchFit = require("../src/shared/Defense/TouchFit")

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

-- Synthetic cases.
local r = UiAudit.run({
	{ name = "A", x = 0, y = 0, w = 48, h = 48 },
	{ name = "B", x = 40, y = 0, w = 48, h = 48 },
}, 1000, 600, false)
check("overlap found", #r.overlaps == 1 and r.overlaps[1].area == 8 * 48)
check("overlap fails", not r.pass)

r = UiAudit.run({
	{ name = "Pai", x = 0, y = 0, w = 100, h = 60 },
	{ name = "Filho", x = 10, y = 10, w = 50, h = 44, parent = 1 },
}, 1000, 600, false)
check("nested is not an overlap", #r.overlaps == 0 and r.pass)

r = UiAudit.run({ { name = "Mini", x = 0, y = 0, w = 32, h = 32 } }, 1000, 600, false)
check("small target found", #r.small == 1 and not r.pass)

r = UiAudit.run({
	{ name = "Pular", x = 900, y = 500, w = 70, h = 70, role = "jump" },
	{ name = "Atirar", x = 780, y = 510, w = 112, h = 48, role = "shoot" },
}, 1000, 600, false)
check("jump/shoot gap 8 measured", r.jumpShootGap == 8)
check("gap under 12 fails", not r.pass)

r = UiAudit.run({
	{ name = "Pular", x = 900, y = 500, w = 70, h = 70, role = "jump" },
	{ name = "Atirar", x = 770, y = 510, w = 112, h = 48, role = "shoot" },
}, 1000, 600, false)
check("gap 18 passes", r.jumpShootGap == 18 and r.pass)

r = UiAudit.run({ { name = "Meio", x = 480, y = 280, w = 60, h = 48 } }, 1000, 600, false)
check("centre button flagged in play", #r.center == 1 and not r.pass)
r = UiAudit.run({ { name = "Meio", x = 480, y = 280, w = 60, h = 48 } }, 1000, 600, true)
check("centre allowed for modal", #r.center == 0 and r.pass)

-- Cycle 3: the JUMP_SHOOT line by input and context.
local none = UiAudit.run({}, 1000, 600, false)
local line, ok = UiAudit.jumpShoot(none, { input = "KeyboardAndMouse", skip = "" })
check("desktop is n/a", line == "JUMP_SHOOT n/a (KeyboardAndMouse)" and ok)
line, ok = UiAudit.jumpShoot(none, { input = "Gamepad", skip = "" })
check("gamepad is n/a", line == "JUMP_SHOOT n/a (Gamepad)" and ok)
line, ok = UiAudit.jumpShoot(none, { input = "Touch", skip = "" })
check("touch play without both fails", not ok and string.find(line, "FAIL", 1, true) ~= nil)
line, ok = UiAudit.jumpShoot(none, { input = "Touch", skip = "pausa" })
check("touch pause is n/a", ok and line == "JUMP_SHOOT n/a (Touch, pausa)")
local onlyJump = UiAudit.run(
	{ { name = "Pular", x = 900, y = 500, w = 70, h = 70, role = "jump" } },
	1000,
	600,
	false
)
line, ok = UiAudit.jumpShoot(onlyJump, { input = "Touch", skip = "" })
check("touch without Atirar fails", not ok and string.find(line, "sem Atirar", 1, true) ~= nil)
local pair = UiAudit.run({
	{ name = "Pular", x = 900, y = 500, w = 70, h = 70, role = "jump" },
	{ name = "Atirar", x = 770, y = 510, w = 112, h = 48, role = "shoot" },
}, 1000, 600, false)
line, ok = UiAudit.jumpShoot(pair, { input = "Touch", skip = "" })
check("touch pair passes", ok and line == "JUMP_SHOOT gap=18")
local close = UiAudit.run({
	{ name = "Pular", x = 900, y = 500, w = 70, h = 70, role = "jump" },
	{ name = "Atirar", x = 780, y = 510, w = 112, h = 48, role = "shoot" },
}, 1000, 600, false)
line, ok = UiAudit.jumpShoot(close, { input = "Touch", skip = "" })
check("touch close pair fails", not ok)

-- Cycle 3: campaign widgets (labels) in the centre band and over buttons.
local wr = UiAudit.widgets({
	{ name = "CampanhaHud/TeamList", x = 800, y = 200, w = 180, h = 94 },
	{ name = "CampanhaHud/Meio", x = 480, y = 280, w = 60, h = 30 },
	{ name = "CampanhaHud/Espectador", x = 8, y = 300, w = 200, h = 44 },
}, {
	{ name = "SchoolHud/PauseButton", x = 800, y = 150, w = 180, h = 48 },
	{ name = "SchoolHud/Atirar", x = 850, y = 280, w = 112, h = 48 },
	{ name = "CampanhaHud/Espectador/Anterior", x = 8, y = 300, w = 44, h = 44 },
}, 1000, 600, false)
check("label in the centre flagged", #wr.center == 1 and wr.center[1].name == "CampanhaHud/Meio")
check("label over a button flagged", #wr.overlaps == 1 and wr.overlaps[1].b == "SchoolHud/Atirar")
local wm = UiAudit.widgets(
	{ { name = "X/Meio", x = 480, y = 280, w = 60, h = 30 } },
	{},
	1000,
	600,
	true
)
check("label centre allowed in a modal", #wm.center == 0)
-- Real boxes: team list, item row, bear line never in the centre band.
for _, sz in { { 1920, 1080 }, { 1081, 603 }, { 844, 390 }, { 667, 375 }, { 568, 320 } } do
	local bx = HudSlots.place(sz[1], sz[2])
	local ws = {}
	for _, key in { "team", "items", "line" } do
		local bb = bx[key]
		if bb.w > 0 then
			table.insert(ws, { name = key, x = bb.x, y = bb.y, w = bb.w, h = bb.h })
		end
	end
	local rep = UiAudit.widgets(ws, {}, sz[1], sz[2], false)
	check(string.format("%dx%d campaign widgets leave the centre", sz[1], sz[2]), #rep.center == 0)
end

-- Real layout: HUD buttons, item row and a touch jump button + Atirar.
local screens = {
	{ 1920, 1080 },
	{ 1280, 720 },
	{ 1081, 661 },
	{ 1024, 768 },
	{ 844, 390 },
	{ 780, 360 },
	{ 667, 375 },
	{ 568, 320 },
}
for _, s in screens do
	local w, h = s[1], s[2]
	local tag = string.format("%dx%d", w, h)
	local b = HudSlots.place(w, h)
	local rects: { UiAudit.Rect } = {}
	for _, name in { "build", "shop", "roles", "pause" } do
		local box = b[name]
		table.insert(rects, { name = name, x = box.x, y = box.y, w = box.w, h = box.h })
	end
	-- Roblox's jump button on phones: about 70-90 px at the bottom-right.
	local jumpSize = if h < 500 then 70 else 90
	local jump = { x = w - jumpSize - 24, y = h - jumpSize - 20, w = jumpSize, h = jumpSize }
	local canvas = { x = 0, y = 0, w = w, h = h }
	local fire = TouchFit.fire(
		canvas,
		{ w = 112, h = 48 },
		jump,
		{ b.build, b.shop, b.roles, b.pause, TouchFit.centerBand(canvas) }
	)
	if b.hotbar.w > 0 then
		local gap = 6
		-- MatchChrome stops the hotbar before Atirar and Pular (TouchFit).
		local right = TouchFit.hotbarRight(w, b.hotbar.y, b.hotbar.y + b.hotbar.h, fire, jump)
		local hotW = math.min(b.hotbar.w, right - b.hotbar.x)
		local each = math.floor((hotW - gap * 2) / 3)
		for i = 1, 3 do
			table.insert(rects, {
				name = "hotbar" .. i,
				x = b.hotbar.x + (i - 1) * (each + gap),
				y = b.hotbar.y,
				w = each,
				h = b.hotbar.h,
			})
		end
	end
	if b.items.w > 0 then
		local column = b.itemColumn.x == 1
		for i = 1, 3 do
			local off = (i - 1) * ((if column then b.itemSize.h else b.itemSize.w) + HudSlots.gap())
			table.insert(rects, {
				name = "item" .. i,
				x = b.items.x + (if column then 0 else off),
				y = b.items.y + (if column then off else 0),
				w = b.itemSize.w,
				h = b.itemSize.h,
			})
		end
	end
	table.insert(
		rects,
		{ name = "Pular", x = jump.x, y = jump.y, w = jump.w, h = jump.h, role = "jump" }
	)
	if fire then
		table.insert(
			rects,
			{ name = "Atirar", x = fire.x, y = fire.y, w = fire.w, h = fire.h, role = "shoot" }
		)
	end
	local report = UiAudit.run(rects, w, h, false)
	for _, o in report.overlaps do
		print(string.format("  %s overlap %s/%s %d", tag, o.a, o.b, o.area))
	end
	for _, c in report.center do
		print(string.format("  %s centre %s at %d,%d %dx%d", tag, c.name, c.x, c.y, c.w, c.h))
	end
	for _, small in report.small do
		print(string.format("  %s small %s %dx%d", tag, small.name, small.w, small.h))
	end
	check(tag .. " no overlaps", #report.overlaps == 0)
	-- Cycle 3: the compact short-screen hotbar fixes the 36 px slots on
	-- 568 x 320, so every screen must now have >= 44 px targets.
	check(tag .. " every target >= 44 px", #report.small == 0)
	check(tag .. " no centre buttons", #report.center == 0)
	check(tag .. " Atirar placed", fire ~= nil)
	check(
		tag .. " jump/shoot gap >= 12",
		report.jumpShootGap ~= nil and (report.jumpShootGap :: number) >= 12
	)
end

print(string.format("ui audit checks passed (%d)", passed))
if failed > 0 then
	error(string.format("%d ui audit checks failed", failed))
end
