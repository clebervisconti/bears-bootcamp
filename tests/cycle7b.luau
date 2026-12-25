--!strict
-- Cycle 7b items 1-5 (pure rules and wiring).
local fs = require("@lune/fs")
local ChapterRule = require("../src/shared/Campaign/ChapterRule")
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

-- Item 1: the Loja sells anywhere in FinalePrep and the finale pauses only.
do
	check("finale prep anywhere", ChapterRule.shopAnywhere("FinalePrep", "build"))
	check("finale pause anywhere", ChapterRule.shopAnywhere("Finale", "break"))
	check("finale wave needs a desk", not ChapterRule.shopAnywhere("Finale", "wave"))
	check("rest room needs a desk", not ChapterRule.shopAnywhere("Resting", "build"))
	check("climax prep needs a desk", not ChapterRule.shopAnywhere("ClimaxPrep", "build"))
	check("traversal needs a desk", not ChapterRule.shopAnywhere("Traversal", "campanha"))
	check("escape needs a desk", not ChapterRule.shopAnywhere("Escape", "campanha"))
	check("defense (no state) needs a desk", not ChapterRule.shopAnywhere(nil, nil))
	local shop = "src/server/Defense/ShopService.luau"
	check(
		"server gate",
		has(shop, "if not nearShop(player) and not (anywhere and anywhere(player)) then")
	)
	check("hook nil by default", has(shop, "local anywhere: ((Player) -> boolean)? = nil"))
	local cs = "src/server/Campaign/CampaignService.luau"
	check(
		"campaign binds it",
		has(cs, "return standing(player) and ChapterRule.shopAnywhere(state, phaseName())")
	)
	check("client hint follows", has("src/client/ShopClient.luau", "ChapterRule.shopAnywhere("))
	check(
		"client campaign only",
		has("src/client/ShopClient.luau", 'state:GetAttribute("Mode") == "campanha"')
	)
end

-- Item 2: solo wave 3 winnable with the Pump on the first try.
do
	local AmmoRule = require("../src/shared/Campaign/AmmoRule")
	local seed = 0
	local function rng(a: number, b: number): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return a + seed % (b - a + 1)
	end
	local function kinds(wave: { call: { string } }): { [string]: number }
		local c = { Zombie = 0, Lava = 0, King = 0 }
		for _, name in wave.call do
			c[name] += 1
		end
		return c
	end
	for run = 1, 20 do
		local solo = ChapterRule.finalePlan(1, rng)
		local k = kinds(solo[3])
		check("solo wave 3 quota 18 #" .. run, solo[3].quota == 18 and #solo[3].call == 18)
		check("solo wave 3 one King #" .. run, k.King == 1)
		check("solo wave 3 mix #" .. run, k.Zombie == 13 and k.Lava == 4)
		check("solo waves 1-2 unchanged #" .. run, solo[1].quota == 3 and solo[2].quota == 10)
		local duo = kinds(ChapterRule.finalePlan(2, rng)[3])
		check(
			"duo kings unchanged #" .. run,
			duo.King == 4 and duo.Zombie + duo.Lava + duo.King == 36
		)
		local trio = kinds(ChapterRule.finalePlan(3, rng)[3])
		check("trio kings unchanged #" .. run, trio.King == 5)
	end
	-- Shells: 13 + 4 one-shot bodies (Pump 6 x 14 = 84 at close range vs
	-- 40 / 70 health) + 3 for the rei (220), about 25-30 with misses.
	local need = 13 + 4 + math.ceil(220 / 84)
	check("solo need", need == 20)
	check("box pump full", AmmoRule.Safe.Pump == 36)
	check("buy reserve full", AmmoRule.PumpBuyReserve == 36)
	check(
		"reserve cap matches",
		has("src/shared/Defense/Balance.luau", "Balance.AmmoMax = { Pistol = 120, Pump = 36 }")
	)
	check("shells cover misses", 5 + AmmoRule.Safe.Pump >= need * 1.5)
	check(
		"defense grant unchanged",
		has("src/shared/Defense/Balance.luau", "mag = 5,\n\t\treload = 0.55,\n\t\tgrant = 20,")
	)
	check(
		"campaign buy tops up",
		has(
			"src/server/Campaign/CampaignService.luau",
			'PlayerState.addAmmo(player, "Pump", AmmoRule.PumpBuyReserve)'
		)
	)
end

-- Item 3: the act card gives way to the hold button / prompt chip.
do
	local HudSlots = require("../src/shared/Defense/HudSlots")
	-- iPhone 7 numbers from the Studio audit (canvas 666 x 316).
	local hold = { x = 252, y = 4, w = 232, h = 44 }
	local card = { x = 366, y = 4, w = 190, h = 28 }
	local none = { x = 0, y = 0, w = 0, h = 0 }
	check("audit pair overlaps", HudSlots.overlaps(hold, card))
	local r = HudSlots.cardAvoid(card, { hold }, none)
	check("no alt: card hidden", r.w == 0 and r.h == 0)
	local alt = { x = 8, y = 56, w = 240, h = 30 }
	local r2 = HudSlots.cardAvoid(card, { hold }, alt)
	check("clear alt used", r2.x == alt.x and r2.y == alt.y and r2.w == alt.w)
	local r3 = HudSlots.cardAvoid(card, { hold, { x = 0, y = 50, w = 100, h = 40 } }, alt)
	check("busy alt refused", r3.w == 0)
	local r4 = HudSlots.cardAvoid(card, {}, alt)
	check("nothing busy: card kept", r4.x == card.x and r4.w == card.w)
	local r5 = HudSlots.cardAvoid(card, { none }, alt)
	check("empty busy box ignored", r5.x == card.x)
	-- Every short phone canvas: the card's own slot vs the hold's top slot.
	for _, c in { { 666, 316 }, { 568, 320 }, { 750, 343 }, { 844, 390 } } do
		local slots = HudSlots.place(c[1], c[2])
		local top = HudSlots.topSlot(c[1], c[2], none, 0, true, false)
		local got = HudSlots.cardAvoid(slots.card, { top.hold }, slots.toast)
		check(
			string.format("card clear of hold %dx%d", c[1], c[2]),
			not HudSlots.overlaps(got, top.hold)
		)
		check(
			string.format("card on screen or hidden %dx%d", c[1], c[2]),
			got.w == 0 or HudSlots.inside(got, c[1], c[2])
		)
	end
	local cc = "src/client/Campaign/CampaignClient.luau"
	check("client uses it", has(cc, "HudSlots.cardAvoid(slots.card, busyBoxes(), altBox(slots))"))
	check("watch while shown", has(cc, "local leaving = false"))
	check("studio check", has(cc, "act_card_clear_hold"))
end

if failed > 0 then
	print(string.format("cycle7b: %d failed, %d passed", failed, passed))
	error("cycle7b checks failed")
end
print(string.format("cycle7b: %d passed", passed))
