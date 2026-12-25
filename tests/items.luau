--!strict
--[[
	Campaign items (E6): inventory caps, one throwable kind, heal amounts,
	throw target clamping and validation, hold-still rule, slow zones, and
	that Balance holds the scope §7.2 prices.
	Run: lune run tests/items.luau
]]

local fs = require("@lune/fs")
local ItemRule = require("../src/shared/Campaign/ItemRule")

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

-- Same numbers as Balance.CampaignItems (checked against the source below).
local items: ItemRule.Items = {
	Kit = { price = 60, max = 1, heal = 60, healMedic = 80, hold = 3, range = 6 },
	Suco = { price = 25, max = 2, heal = 20, hold = 1 },
	Apito = { price = 30, max = 2, throw = true, radius = 30, seconds = 6 },
	Gosma = { price = 35, max = 2, throw = true, radius = 30, seconds = 6 },
	Espuma = { price = 45, max = 1, throw = true, radius = 12, seconds = 8, slow = 0.4 },
	Despertador = { price = 80, max = 1, hold = 3, energy = 50, range = 7 },
}

local balance = fs.readFile("src/shared/Defense/Balance.luau")
for id, spec in items do
	local pattern = id .. " = { price = " .. spec.price .. ", max = " .. spec.max
	check("Balance has " .. pattern, string.find(balance, pattern, 1, true) ~= nil)
end
check("Balance has ThrowRange 40", string.find(balance, "Balance.ThrowRange = 40", 1, true) ~= nil)

local inv = ItemRule.new()
check("empty", inv.kit == 0 and inv.suco == 0 and inv.throw == "" and inv.alarm == 0)

-- Kit: max 1.
check("add kit", (ItemRule.add(inv, items, "Kit")))
local ok, reason = ItemRule.add(inv, items, "Kit")
check("second kit refused", not ok and reason == "ItemFull")
check("kit count 1", ItemRule.count(inv, "kit") == 1)

-- Suco: max 2.
check("add suco 1", (ItemRule.add(inv, items, "Suco")))
check("add suco 2", (ItemRule.add(inv, items, "Suco")))
ok, reason = ItemRule.add(inv, items, "Suco")
check("third suco refused", not ok and reason == "ItemFull")

-- Throwables: one kind at a time, per-kind max.
check("add apito", (ItemRule.add(inv, items, "Apito")))
ok, reason = ItemRule.add(inv, items, "Espuma")
check("other throwable refused", not ok and reason == "ItemOneThrow")
check("second apito", (ItemRule.add(inv, items, "Apito")))
ok, reason = ItemRule.add(inv, items, "Apito")
check("third apito refused", not ok and reason == "ItemFull")
check("throw slot apito x2", inv.throw == "Apito" and inv.throwN == 2)
check("take apito", ItemRule.take(inv, "throw") == "Apito" and inv.throwN == 1)
check("take last apito", ItemRule.take(inv, "throw") == "Apito" and inv.throw == "")
check("empty throw take", ItemRule.take(inv, "throw") == nil)
check("now espuma fits", (ItemRule.add(inv, items, "Espuma")))
ok, reason = ItemRule.add(inv, items, "Espuma")
check("espuma max 1", not ok and reason == "ItemFull")

-- Despertador.
check("add alarm", (ItemRule.add(inv, items, "Despertador")))
check("alarm max 1", not (ItemRule.add(inv, items, "Despertador")))
check("take alarm", ItemRule.take(inv, "alarm") == "Despertador" and inv.alarm == 0)

-- Unknown ids.
ok, reason = ItemRule.add(inv, items, "Granada")
check("unknown item refused", not ok and reason == "CantNow")
check("unknown slot", ItemRule.slotOf(items, "Fogo") == nil)
check("slot of gosma", ItemRule.slotOf(items, "Gosma") == "throw")

-- Copy is independent.
local c = ItemRule.copy(inv)
c.kit = 0
check("copy independent", inv.kit == 1)

-- Heal.
check("kit heals 60", ItemRule.healAmount(items, "Kit", "Builder") == 60)
check("medic kit heals 80", ItemRule.healAmount(items, "Kit", "Medic") == 80)
check("suco heals 20", ItemRule.healAmount(items, "Suco", nil) == 20)
check("apito heals 0", ItemRule.healAmount(items, "Apito", nil) == 0)
check("would heal at 50", ItemRule.wouldHeal(50, 100))
check("no heal at full", not ItemRule.wouldHeal(100, 100))
check("no heal on nan", not ItemRule.wouldHeal(0 / 0, 100))

-- Throw target.
local x, y, z = ItemRule.throwTarget(0, 0, 0, 10, 0, 0, 40)
check("near target kept", x == 10 and y == 0 and z == 0)
x, y, z = ItemRule.throwTarget(0, 0, 0, 100, 0, 0, 40)
check("far target clamped", x ~= nil and math.abs((x :: number) - 40) < 1e-6)
x, y, z = ItemRule.throwTarget(0, 0, 0, 30, 0, 40, 40)
check(
	"diagonal clamped to 40",
	x ~= nil and math.abs(math.sqrt((x :: number) ^ 2 + (z :: number) ^ 2) - 40) < 1e-6
)
x = ItemRule.throwTarget(0, 0, 0, 0 / 0, 0, 0, 40)
check("nan rejected", x == nil)
x = ItemRule.throwTarget(0, 0, 0, math.huge, 0, 0, 40)
check("inf rejected", x == nil)
x, y, z = ItemRule.throwTarget(5, 1, 5, 5, 1, 5, 40)
check("self target lands ahead", x == 7 and y == 1 and z == 5)

-- Hold still.
check("still ok", ItemRule.stillOk(0, 0, 1, 1, 2))
check("walked off", not ItemRule.stillOk(0, 0, 3, 0, 2))

-- Slow zones.
local zones = {
	{ x = 0, z = 0, radius = 12, untilAt = 10, factor = 0.4 },
	{ x = 50, z = 0, radius = 12, untilAt = 10, factor = 0.6 },
}
check("inside foam", ItemRule.slowFactor(zones, 5, 5, 1) == 0.4)
check("outside foam", ItemRule.slowFactor(zones, 30, 0, 1) == 1)
check("foam expired", ItemRule.slowFactor(zones, 5, 5, 11) == 1)
check("second zone", ItemRule.slowFactor(zones, 50, 5, 1) == 0.6)

print(string.format("items checks passed (%d)", passed))
if failed > 0 then
	error(string.format("%d item checks failed", failed))
end
