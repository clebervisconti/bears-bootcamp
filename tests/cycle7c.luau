--!strict
-- Cycle 7c items 1-5 (pure rules and wiring).
local fs = require("@lune/fs")
local HudSlots = require("../src/shared/Defense/HudSlots")
local UiAudit = require("../src/shared/Defense/UiAudit")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
local function has(path: string, needle: string): boolean
	return string.find(fs.readFile(path), needle, 1, true) ~= nil
end
local function centerHits(b: HudSlots.Box, w: number, h: number): number
	local r =
		UiAudit.run({ { name = "HoldSkip", x = b.x, y = b.y, w = b.w, h = b.h } }, w, h, false)
	return #r.center
end

-- Item 1: the hold button stays out of the centre band on TV / big screens.
do
	-- Xbox drive on 0ed2a58: canvas 1919 x 992, HoldSkip x 659 y 766 w 389 h 85.
	local W, H = 1919, 992
	local hold = { x = 659, y = 766, w = 389, h = 85 }
	local hotbar = { x = 440, y = 863, w = 810, h = 92 }
	check("xbox old hold is in the band", centerHits(hold, W, H) == 1)
	local floorPx = HudSlots.textFloor(H, 1.93, false)
	local minH = math.max(44, math.ceil(floorPx * 1.6))
	local got = HudSlots.holdClearBand(hold, hotbar, W, H, minH)
	check("xbox hold out of the band", centerHits(got, W, H) == 0)
	check("xbox hold keeps its bottom", got.y + got.h == hold.y + hold.h)
	check("xbox hold over the hotbar", got.y + got.h <= hotbar.y - 6)
	check("xbox hold tall enough", got.h >= minH and got.h >= 44)
	check("xbox hold text floor fits", HudSlots.floored(12, floorPx, got.h) >= floorPx)
	check("xbox hold same width", got.w == hold.w and got.x == hold.x)

	-- No room under the band: beside the hotbar, left first, then right.
	local tight = { x = 659, y = 740, w = 389, h = 60 }
	local side = HudSlots.holdClearBand(tight, { x = 640, y = 812, w = 640, h = 92 }, W, H, 60)
	check("side hold out of the band", centerHits(side, W, H) == 0)
	check("side hold left of the hotbar", side.x + side.w <= 640 - 6)
	check("side hold bottom on the hotbar", side.y + side.h == 812 + 92)
	local right = HudSlots.holdClearBand(tight, { x = 200, y = 812, w = 600, h = 92 }, W, H, 60)
	check("right hold out of the band", centerHits(right, W, H) == 0)
	check("right hold right of the hotbar", right.x >= 800 + 6 and right.x + right.w <= W - 8)

	-- Already clear: unchanged (phones keep their place; touch layouts).
	local phone = { x = 156, y = 230, w = 220, h = 48 }
	local same = HudSlots.holdClearBand(phone, { x = 156, y = 290, w = 300, h = 44 }, 844, 390, 44)
	check(
		"clear hold unchanged",
		same.x == 156 and same.y == 230 and same.w == 220 and same.h == 48
	)
	check(
		"hidden hold unchanged",
		HudSlots.holdClearBand({ x = 0, y = 0, w = 0, h = 0 }, hotbar, W, H, 44).w == 0
	)

	-- Other screens the drives use: big desktop and handheld stay clear.
	for _, c in { { 1280, 720, 1 }, { 1918, 1078, 1.74 }, { 1919, 992, 1.93 }, { 2560, 1400, 2 } } do
		local w, h, k = c[1], c[2], c[3]
		local hh = math.floor(48 * k)
		local hot = {
			x = math.floor(w * 0.23),
			y = h - math.floor(56 * k),
			w = math.floor(420 * k),
			h = hh,
		}
		local hb = {
			x = math.floor(w / 2 - 110 * k),
			y = hot.y - 12 - hh,
			w = math.floor(220 * k),
			h = hh,
		}
		local fp = HudSlots.textFloor(h, k, false)
		local out = HudSlots.holdClearBand(hb, hot, w, h, math.max(44, math.ceil(fp * 1.6)))
		check(string.format("hold clear %dx%d", w, h), centerHits(out, w, h) == 0)
		check(string.format("hold over hotbar %dx%d", w, h), not HudSlots.overlaps(out, hot))
	end

	local mc = "src/client/MatchChrome.luau"
	check("client uses it", has(mc, "holdBox = HudSlots.holdClearBand("))
	check(
		"campaign only",
		has(mc, "if campaignNow() then\n\t\t\t\tlocal floorPx = HudSlots.textFloor(")
	)
	check(
		"ready follows the hold",
		has(mc, "readySide = if holdBox.x < hotbar.AbsolutePosition.X - guiX then -1 else 1")
	)
end

-- Item 2: no spawn behind the shut cantina rolling door; no-path campaign
-- bodies are re-placed once, not dropped.
do
	local Greybox = require("../src/shared/Campaign/Greybox")
	local Layout = require("../src/shared/Campaign/Act1Layout")
	local SpawnReach = require("../src/shared/Campaign/SpawnReach")
	local picks = { banheiro = 1, biblioteca = 1 }
	local shut = { [SpawnReach.Shutter] = true }
	local open2 = SpawnReach.rooms(Greybox, Layout, 2, picks)
	local shut2 = SpawnReach.rooms(Greybox, Layout, 2, picks, shut)
	check("shutter is the cantina door", SpawnReach.Shutter == "PEnrolar")
	check("open door: west corridor ok", open2.CorredorOeste == true)
	check("shut door: west corridor out", shut2.CorredorOeste == nil)
	check("shut door: cantina ok", shut2.Cantina == true)
	check("shut door: kitchen ok", shut2.Cozinha == true and shut2.PatioInterno == true)
	local behind, before = 0, 0
	for _, p in Layout.ZombiePoints do
		if p.chapter == 2 then
			local room = SpawnReach.roomAt(Greybox, Layout, p.x, p.z)
			if p.x > 463 then
				behind += 1
				check(string.format("no spawn behind the door %d,%d", p.x, p.z), not shut2[room])
				check(string.format("spawn after the door %d,%d", p.x, p.z), open2[room] == true)
			else
				before += 1
				check(string.format("spawn before the door %d,%d", p.x, p.z), shut2[room] == true)
			end
		end
	end
	check("three points behind the door", behind == 3)
	check("onda points before the door", before >= 2)
	-- Chapters 1 and 3 do not change with the door shut.
	for _, c in { 1, 3 } do
		local a = SpawnReach.rooms(Greybox, Layout, c, picks)
		local b = SpawnReach.rooms(Greybox, Layout, c, picks, shut)
		for _, p in Layout.ZombiePoints do
			if p.chapter == c then
				local room = SpawnReach.roomAt(Greybox, Layout, p.x, p.z)
				check(string.format("chapter %d point %d,%d same", c, p.x, p.z), a[room] == b[room])
			end
		end
	end
	local cs = "src/server/Campaign/CampaignService.luau"
	check(
		"both sets kept",
		has(
			cs,
			"shut = SpawnReach.rooms(Greybox, Layout, c, picks, { [SpawnReach.Shutter] = true }),"
		)
	)
	check(
		"door picks the set",
		has(cs, "DirectorService.setSpawnable(s.chapter, if rollingOpen then s.open else s.shut)")
	)
	check(
		"door change re-applies",
		has(cs, "if open ~= rollingOpen then\n\t\trollingOpen = open\n\t\tapplySpawnable()")
	)
	local zs = "src/server/Defense/ZombieService.luau"
	check("campaign no-path re-placed", has(zs, 'replaceAgent(agent, os.clock(), "sem caminho")'))
	check(
		"only with the campaign hook",
		has(
			zs,
			"and agent.pathFails >= STUCK_FAILS\n\t\t\t\tand replaceHook\n\t\t\t\tand not agent.wander\n"
		)
	)
	check(
		"defense still drops",
		has(zs, "elseif agent.placed and agent.pathFails >= STUCK_FAILS then")
	)
end

-- Item 3: a dropped carry item can be picked up wherever bears walk; the
-- lantern stays with a falling bear.
do
	local ChapterRule = require("../src/shared/Campaign/ChapterRule")
	for _, st in { "Traversal", "ClimaxPrep", "Climax", "FinalePrep", "Finale", "Escape" } do
		check("pickup in " .. st, ChapterRule.carryPickup(st))
	end
	for _, st in { "Resting", "Lost", "Won" } do
		check("no pickup in " .. st, not ChapterRule.carryPickup(st))
	end
	check("no pickup without state", not ChapterRule.carryPickup(nil))
	check("lantern kept on a fall", not ChapterRule.dropOnFall("lanterna"))
	check("crank drops on a fall", ChapterRule.dropOnFall("manivela"))
	check("fuel drops on a fall", ChapterRule.dropOnFall("galao"))
	local cs = "src/server/Campaign/CampaignService.luau"
	check(
		"fall passes the flag",
		has(cs, "dropAllFrom(player, true)\n\tDirectorService.downed(player)")
	)
	check(
		"out still drops all",
		has(cs, "removeRevive(b)\n\tdropAllFrom(player)\n\tPlayerState.setOut(player)")
	)
	check(
		"leave still drops all",
		has(cs, "task.spawn(CampaignStore.leave, player)\n\tdropAllFrom(player)")
	)
	check("drop honours the rule", has(cs, "not (fall and not ChapterRule.dropOnFall(itemId))"))
	check(
		"handler uses the rule",
		has(cs, "local pickup = CARRY[id] and ChapterRule.carryPickup(state)")
	)
	check(
		"prompt uses the rule",
		has(
			cs,
			'and part:GetAttribute("Used") ~= true\n\t\t\t\t\tand ChapterRule.carryPickup(state)'
		)
	)
	check(
		"objective only in traversal",
		has(cs, 'if o and o.id == id and state == "Traversal" then')
	)
end

-- Item 4: Pump ammo with a full reserve is refused before any coin is taken,
-- and the Loja row says "Munição cheia".
do
	local AmmoRule = require("../src/shared/Campaign/AmmoRule")
	check("row locked without the gun", AmmoRule.shopRow(false, 0, 36) == "locked")
	check("row full at 36", AmmoRule.shopRow(true, 36, 36) == "full")
	check("row full over max", AmmoRule.shopRow(true, 40, 36) == "full")
	check("row buy at 35", AmmoRule.shopRow(true, 35, 36) == "buy")
	check("row buy at 0", AmmoRule.shopRow(true, 0, 36) == "buy")
	local balance = fs.readFile("src/shared/Defense/Balance.luau")
	check(
		"pump max 36",
		string.find(balance, "Balance.AmmoMax = { Pistol = 120, Pump = 36 }", 1, true) ~= nil
	)
	-- Server order: desk / anywhere, owned, full, and only then trySpend.
	local shop = fs.readFile("src/server/Defense/ShopService.luau")
	local a = string.find(shop, 'if itemId == "PistolAmmo" or itemId == "PumpAmmo" then', 1, true)
	local full = a and string.find(shop, 'return "Full"', a, true)
	local spend = a and string.find(shop, "PlayerState.trySpend(player, pack.price)", a, true)
	check(
		"full refused before the spend",
		a ~= nil and full ~= nil and spend ~= nil and full < spend
	)
	local far = string.find(shop, 'return "TooFar"', 1, true)
	check("too far refused before the spend", far ~= nil and spend ~= nil and far < spend)
	check("full toast text", has("src/shared/i18n/Strings.luau", 'Full = "Munição cheia"'))
	local sc = "src/client/ShopClient.luau"
	check(
		"loja row says full",
		has(sc, 'btn.Text = "  " .. name .. " — " .. i18n.t("Full", locale)')
	)
	check("full row does not fire", has(sc, 'if row.id == "Knife" or ammoFullRow(row.id) then'))
	check(
		"loja campaign only",
		has(sc, 'if not weapon or not state or state:GetAttribute("Mode") ~= "campanha" then')
	)
	check("repaint on flip only", has(sc, "if now ~= was then"))
end

-- Item 5: refused buys do not spam the same toast.
do
	local ToastGate = require("../src/shared/Defense/ToastGate")
	check("first refusal shows", ToastGate.allow(nil, 10))
	check("repeat at 0.25 s hidden", not ToastGate.allow(10, 10.25))
	check("repeat at 1.4 s hidden", not ToastGate.allow(10, 11.4))
	check("repeat after the gap shows", ToastGate.allow(10, 11.5))
	check("gap under the toast time", ToastGate.Gap <= 2.2)
	check(
		"key per bear and reason",
		ToastGate.key(7, "Full") ~= ToastGate.key(7, "TooFar")
			and ToastGate.key(7, "Full") ~= ToastGate.key(8, "Full")
	)
	-- A bot pressing BUY every 0.25 s for 10 s: at most 7 toasts (was 40).
	local sent, last = 0, nil
	for i = 0, 39 do
		local t = i * 0.25
		if ToastGate.allow(last, t) then
			last = t
			sent += 1
		end
	end
	check("spam capped", sent <= 7 and sent >= 6)
	local ra = "src/server/Defense/RemoteActions.luau"
	check("buy refusals gated", has(ra, "if ToastGate.allow(refusedAt[key], t) then"))
	check("bought toast not gated", has(ra, 'Toast.send(player, "Bought")'))
end

if failed > 0 then
	print(string.format("cycle7c: %d failed, %d passed", failed, passed))
	error("cycle7c checks failed")
end
print(string.format("cycle7c: %d passed", passed))
