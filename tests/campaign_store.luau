--!strict
--[[
	CampaignStore adapter (ADR-004, E7-S2) with the in-memory backend:
	key format, defaults, schema migration, sanitizing, retries with backoff,
	session lock (fresh / stale / release), a failed load never looks like a
	new player, and Studio never touches the live DataStore.
	Run: lune run tests/campaign_store.luau
]]

local fs = require("@lune/fs")
local Core = require("../src/server/Campaign/CampaignStoreCore")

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

local limits: Core.Limits = {
	weapons = { "Knife", "Hammer", "Bat", "Pistol", "Pump" },
	starter = { "Knife", "Pistol" },
	ammoMax = { pistol = 120, pump = 36 },
	magMax = { pistol = 12, pump = 6 },
	coinsMax = 1000000,
	acts = 5,
}

local clock = 1000
local function now(): number
	return clock
end
local waited: { number } = {}
local function wait(n: number)
	table.insert(waited, n)
	clock += n
end

local function newStore(mem: Core.Memory, job: string, attempts: number?): Core.Store
	return Core.new({
		backend = mem,
		jobId = job,
		now = now,
		wait = wait,
		limits = limits,
		attempts = attempts,
		lockTtl = 900,
		lockTries = 3,
	})
end

check("key format", Core.key(12345) == "u_12345")
check("store name", Core.STORE_NAME == "CampanhaV1")

-- New player.
local mem = Core.memoryBackend()
local a = newStore(mem, "server-A")
local ok, data, reason = a:load(42)
check("new player loads", ok and data ~= nil and reason == nil)
if data then
	check("default coins 0", data.coins == 0)
	check("default owns knife and pistol", data.owned.Knife == true and data.owned.Pistol == true)
	check("default act 1", data.actUnlocked == 1 and data.campaignDone == false)
	check("schema 1", data.schema == 1)
	check("first load is fresh", data.fresh == true)
end
check("load claimed the lock", mem.data.u_42.lock.job == "server-A")

-- Save and reload on the same server.
if data then
	data.coins = 345
	data.owned.Bat = true
	data.ammo.pistolReserve = 60
	data.actUnlocked = 2
	local saved = a:save(42, data, false)
	check("save ok", saved)
end
local ok2, again = a:load(42)
check("reload ok", ok2 and again ~= nil)
if again then
	check("coins kept", again.coins == 345)
	check("bat kept", again.owned.Bat == true)
	check("ammo kept", again.ammo.pistolReserve == 60)
	check("act kept", again.actUnlocked == 2)
	check("reload is not fresh", again.fresh == false)
end

-- Another server while A holds a fresh lock: refused, after lock retries.
local b = newStore(mem, "server-B")
table.clear(waited)
local okB, dataB, reasonB = b:load(42)
check("second server refused", not okB and dataB == nil and reasonB == "locked")
check("second server waited between lock tries", #waited == 2)
check(
	"B save refused while A holds it",
	select(2, b:save(42, Core.default(limits), false)) == "locked"
)
check("A data untouched", mem.data.u_42.coins == 345)

-- A releases on leave: B can load now and gets A's data.
if again then
	check("release save", (a:save(42, again, true)))
end
check("lock cleared", mem.data.u_42.lock == nil)
local okB2, dataB2 = b:load(42)
check("B loads after release", okB2 and dataB2 ~= nil and dataB2.coins == 345)

-- Stale lock (crashed server): claimable after lockTtl.
local mem2 = Core.memoryBackend()
mem2.data.u_7 = { schema = 1, coins = 10, lock = { job = "dead", at = clock } }
local c = newStore(mem2, "server-C")
clock += 901
local okC, dataC = c:load(7)
check("stale lock claimed", okC and dataC ~= nil and dataC.coins == 10)
check("lock is C now", mem2.data.u_7.lock.job == "server-C")

-- Retries with backoff.
local mem3 = Core.memoryBackend()
local d = newStore(mem3, "server-D", 5)
mem3.failNext = 3
table.clear(waited)
local okD = d:load(9)
check("load survives 3 failures", okD)
check("backoff 1, 2, 4", #waited == 3 and waited[1] == 1 and waited[2] == 2 and waited[3] == 4)

-- Every attempt fails: an error, never a fresh default profile.
local mem4 = Core.memoryBackend()
local e = newStore(mem4, "server-E", 5)
mem4.failNext = 99
table.clear(waited)
local okE, dataE, reasonE = e:load(11)
check("failed load is an error", not okE and dataE == nil and reasonE == "error")
check("backoff capped at 16", waited[#waited] <= 16 and #waited == 4)
check("nothing written on failure", mem4.writes == 0 and mem4.data.u_11 == nil)
mem4.failNext = 99
local okSave, why = e:save(11, Core.default(limits), true)
check("failed save reported", not okSave and why == "error")

-- Sanitize garbage and migrate schema 0.
local dirty = Core.sanitize({
	coins = 0 / 0,
	owned = { Rocket = true, Pump = true, Knife = "yes" },
	ammo = { pistolReserve = 9999, pistolMag = -5, pumpReserve = "x", pumpMag = 3.7 },
	actUnlocked = 99,
	campaignDone = "true",
}, limits)
check("migrated to schema 1", dirty.schema == 1)
check("nan coins -> 0", dirty.coins == 0)
check("unknown weapon dropped", dirty.owned.Rocket == nil)
check("known weapon kept", dirty.owned.Pump == true)
check("starter always owned", dirty.owned.Knife == true and dirty.owned.Pistol == true)
check("ammo clamped", dirty.ammo.pistolReserve == 120 and dirty.ammo.pistolMag == 0)
check("bad ammo -> 0", dirty.ammo.pumpReserve == 0 and dirty.ammo.pumpMag == 3)
check("act clamped", dirty.actUnlocked == 5)
check("campaignDone only true", dirty.campaignDone == false)
check("non-table -> default", Core.sanitize("oops", limits).coins == 0)
check("huge coins clamped", Core.sanitize({ coins = 1e12 }, limits).coins == limits.coinsMax)

-- Studio never writes the live store: the wrapper picks memory in Studio.
local wrapper = fs.readFile("src/server/Campaign/CampaignStore.luau")
check(
	"wrapper uses memory backend in Studio",
	string.find(wrapper, "if RunService:IsStudio() then", 1, true) ~= nil
		and string.find(wrapper, "Core.memoryBackend()", 1, true) ~= nil
)
local firstStudio = string.find(wrapper, "RunService:IsStudio()", 1, true) or math.huge
local firstGetStore = string.find(wrapper, "GetDataStore", 1, true) or 0
check("GetDataStore only after the Studio check", firstGetStore > firstStudio)

print(string.format("campaign store checks passed (%d)", passed))
if failed > 0 then
	error(string.format("%d campaign store checks failed", failed))
end
