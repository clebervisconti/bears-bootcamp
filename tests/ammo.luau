--!strict
-- Cycle 5 item 4: campaign ammo rule (no solo soft-lock).
local fs = require("@lune/fs")
local AmmoRule = require("../src/shared/Campaign/AmmoRule")
local Layout = require("../src/shared/Campaign/Act1Layout")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
local function wallet(pm, pr, um, ur, pump)
	return {
		owned = { Pistol = true, Pump = pump },
		pistolMag = pm,
		pistolReserve = pr,
		pumpMag = um,
		pumpReserve = ur,
	}
end

-- Box fill
local w = wallet(3, 0, 0, 0, false)
local a, b = AmmoRule.boxFill(w)
check("box pistol to 96", w.pistolReserve == 96 and a == 96 and b == 0)
check("box no pump if not owned", w.pumpReserve == 0)
w = wallet(12, 110, 4, 2, true)
a, b = AmmoRule.boxFill(w)
check("box never lowers", w.pistolReserve == 110 and a == 0)
check("box pump to safe", w.pumpReserve == AmmoRule.Safe.Pump and b == AmmoRule.Safe.Pump - 2)
check("safe pistol >= 96", AmmoRule.Safe.Pistol >= 96)

-- Retry floor: the bot case 3/36 -> 12/72
w = wallet(3, 36, 0, 0, false)
AmmoRule.retryFloor(w, 12)
check("retry floor mag", w.pistolMag == 12)
check("retry floor reserve", w.pistolReserve == 72)
w = wallet(12, 100, 0, 0, false)
AmmoRule.retryFloor(w, 12)
check("retry keeps more", w.pistolReserve == 100)
local noGun = { owned = {}, pistolMag = 0, pistolReserve = 0, pumpMag = 0, pumpReserve = 0 }
AmmoRule.retryFloor(noGun, 12)
check("retry no pistol untouched", noGun.pistolReserve == 0)

-- Reload / empty
check("no reload with 0 reserve", not AmmoRule.canReload(0, 12, 0))
check("no reload full mag", not AmmoRule.canReload(12, 12, 50))
check("reload ok", AmmoRule.canReload(4, 12, 50))
check("after shot ok", AmmoRule.afterShot(5, 0) == "ok")
check("after shot reload", AmmoRule.afterShot(0, 5) == "reload")
check("after shot melee", AmmoRule.afterShot(0, 0) == "melee")

-- Keys
check(
	"key per round",
	AmmoRule.useKey("CaixaCantina", 1, 2, 1) ~= AmmoRule.useKey("CaixaCantina", 1, 2, 2)
)
check(
	"key per bear",
	AmmoRule.useKey("CaixaDescanso1", 1, 2, 0) ~= AmmoRule.useKey("CaixaDescanso1", 2, 2, 0)
)

-- Layout: a rest box in every rest room, a cantina and a courtyard refresh box.
local rests, cantina, patio = {}, false, false
for _, bx in Layout.AmmoBoxes do
	local r = Layout.rect(bx.room)
	check(bx.id .. " room exists", r ~= nil)
	if r then
		check(
			bx.id .. " inside room",
			bx.x > r.x0 + 1 and bx.x < r.x1 - 1 and bx.z > r.z0 + 1 and bx.z < r.z1 - 1
		)
	end
	if bx.kind == "rest" then
		rests[bx.room] = true
	end
	cantina = cantina or (bx.kind == "refresh" and bx.room == "Cantina")
	patio = patio or (bx.kind == "refresh" and bx.room == "Patio")
	-- Clear of spawns, beds, doors.
	for _, list in Layout.Spawns do
		for _, s in list do
			check(bx.id .. " clear of spawn", math.abs(s[1] - bx.x) + math.abs(s[2] - bx.z) >= 3)
		end
	end
	for _, rr in Layout.Rects do
		if rr.kind == "porta" then
			local dx = math.max(rr.x0 - bx.x, 0, bx.x - rr.x1)
			local dz = math.max(rr.z0 - bx.z, 0, bx.z - rr.z1)
			check(bx.id .. " clear of door " .. rr.id, math.sqrt(dx * dx + dz * dz) >= 3)
		end
	end
end
for _, rr in Layout.RestRooms do
	check("rest box in " .. rr.room, rests[rr.room] == true)
end
check("cantina box", cantina)
check("patio box", patio)

-- Wiring
local cs = fs.readFile("src/server/Defense/CombatService.luau")
check("reload refuses empty", string.find(cs, "AmmoRule.canReload", 1, true) ~= nil)
check("auto melee", string.find(cs, "AmmoRule.afterShot", 1, true) ~= nil)
check("melee toast", string.find(cs, "NoAmmoKnife", 1, true) ~= nil)
local svc = fs.readFile("src/server/Campaign/CampaignService.luau")
check("retry floor wired", string.find(svc, "AmmoRule.retryFloor", 1, true) ~= nil)
check("box refresh on prep", string.find(svc, "AmmoBoxes.refresh", 1, true) ~= nil)
local strings = fs.readFile("src/shared/i18n/Strings.luau")
check("knife text", string.find(strings, "Sem balas! Usem a faca", 1, true) ~= nil)
check("box name", string.find(strings, "Caixa de balas", 1, true) ~= nil)
local toast = fs.readFile("src/server/Defense/Toast.luau")
check(
	"toast allowed",
	string.find(toast, "NoAmmoKnife = true", 1, true) ~= nil
		and string.find(toast, "AmmoBox = true", 1, true) ~= nil
)

if failed > 0 then
	print(string.format("ammo: %d failed, %d passed", failed, passed))
	error("ammo checks failed")
end
print(string.format("ammo checks passed (%d)", passed))
