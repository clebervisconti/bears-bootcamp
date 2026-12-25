--!strict
-- Cycle 6 item 1: lost/stuck bodies never hold a wave; batches get free slots.
local fs = require("@lune/fs")
local BodyCheck = require("../src/shared/Defense/BodyCheck")
local SpawnSlots = require("../src/shared/Defense/SpawnSlots")
local CatchGeometry = require("../src/shared/Campaign/CatchGeometry")
local Greybox = require("../src/shared/Campaign/Greybox")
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

-- Lost bodies.
check("no root is lost", BodyCheck.lost(false, true, true, 5))
check("no humanoid is lost", BodyCheck.lost(true, false, true, 5))
check("out of world is lost", BodyCheck.lost(true, true, false, 5))
check("under the floor is lost", BodyCheck.lost(true, true, true, -21))
check("standing is not lost", not BodyCheck.lost(true, true, true, 3))
check("floor limit about -20", BodyCheck.FloorY <= -15 and BodyCheck.FloorY >= -30)
check("first loss requeues", BodyCheck.afterLoss(0) == "requeue")
check("second loss removes", BodyCheck.afterLoss(1) == "remove")

-- Stuck bodies.
local t = BodyCheck.newTrack(0, 0, 0)
BodyCheck.move(t, 1, 1, 5)
check("small move keeps clock", t.since == 0)
check("not stuck at 19 s", not BodyCheck.stuck(t, 19, false))
check("stuck at 20 s", BodyCheck.stuck(t, 20, false))
BodyCheck.move(t, 5, 0, 21)
check("4 studs resets clock", t.since == 21 and not BodyCheck.stuck(t, 30, false))
check("busy resets clock", not BodyCheck.stuck(t, 60, true) and t.since == 60)
check("attacking just after swing", BodyCheck.attacking(11.4, 1.4, 11))
check("not attacking long after", not BodyCheck.attacking(11.4, 1.4, 20))
check("never swung is not attacking", not BodyCheck.attacking(0, 1.4, 1))

-- Free slots in every wave alcove and climax room: 5 bodies, no overlap.
local function slotsIn(roomId: string, cx: number, cz: number, n: number)
	local r = Layout.rect(roomId) :: any
	local cands = SpawnSlots.candidates(r, cx, cz)
	local taken: { SpawnSlots.XZ } = {}
	for i = 1, n do
		local s = SpawnSlots.pick(cands, taken)
		check(string.format("%s slot %d free", roomId, i), s ~= nil)
		if s then
			check(
				string.format("%s slot %d inside", roomId, i),
				s.x >= r.x0 + 2 and s.x <= r.x1 - 2 and s.z >= r.z0 + 2 and s.z <= r.z1 - 2
			)
			for _, o in taken do
				check(
					string.format("%s slot %d apart", roomId, i),
					math.sqrt((s.x - o.x) ^ 2 + (s.z - o.z) ^ 2) >= SpawnSlots.Spacing - 1e-6
				)
			end
			table.insert(taken, s)
		end
	end
	return cands, taken
end
for _, pnt in Layout.ZombiePoints do
	if pnt.kind == "onda" then
		local room = (Greybox.find(Layout.Rects, pnt.x, pnt.z) :: any).id
		slotsIn(room, pnt.x, pnt.z, 5)
	end
end
-- A full alcove: no slot (stagger) unless forced.
local cands, taken = slotsIn("EntradaO", 604, 36, 5)
local full = table.clone(taken)
for _, c in cands do
	table.insert(full, c)
end
check("full alcove waits", SpawnSlots.pick(cands, full) == nil)
check("forced pick after wait", SpawnSlots.pick(cands, full, true) ~= nil)
check("stagger wait short", SpawnSlots.MaxWait <= 5)

-- Catch floor and backing.
local b = CatchGeometry.bounds(Layout.Rects)
for _, r in Layout.Rects do
	check("catch covers " .. r.id, b.x0 < r.x0 and b.z0 < r.z0 and b.x1 > r.x1 and b.z1 > r.z1)
end
check("catch under floors", CatchGeometry.TopY < -1)
local backed: { [string]: number } = {}
local byId = {}
for _, r in Layout.Rects do
	byId[r.id] = r
end
for _, seg in Greybox.walls(Layout.Rects) do
	local r = byId[seg.rect]
	local box = CatchGeometry.backing(seg, r, Layout.Rects)
	if box then
		backed[r.id] = (backed[r.id] or 0) + 1
		check(
			"backing outside " .. r.id,
			box.x1 <= r.x0 or box.x0 >= r.x1 or box.z1 <= r.z0 or box.z0 >= r.z1
		)
		check("backing thick " .. r.id, math.min(box.x1 - box.x0, box.z1 - box.z0) >= 3.9)
	end
end
for _, id in { "EntradaO", "EntradaN", "EntradaS", "Cozinha", "PatioInterno" } do
	check("backed " .. id, (backed[id] or 0) >= 2)
end
check("corridors not backed", backed.CorredorA == nil and backed.Patio == nil)

-- Wiring.
local zs = fs.readFile("src/server/Defense/ZombieService.luau")
check("sweep runs", string.find(zs, "sweep(now)", 1, true) ~= nil)
check("broken model destroyed", string.find(zs, "if not intact(model) then", 1, true) ~= nil)
check("reuse checks intact", string.find(zs, "while reused and not intact(reused)", 1, true) ~= nil)
check("lost is no kill", string.find(zs, "loseAgent", 1, true) ~= nil)
local lostFn = string.match(zs, "local function loseAgent.-\nend\n") or ""
check(
	"lost never pays",
	string.find(lostFn, "killPay", 1, true) == nil
		and string.find(lostFn, "killedHandler", 1, true) == nil
)
check(
	"stuck campaign only",
	string.find(zs, "elseif replaceHook and not agent.wander then", 1, true) ~= nil
)
local cs = fs.readFile("src/server/Campaign/CampaignService.luau")
check("campaign area hook", string.find(cs, "ZombieService.setAreaLookup", 1, true) ~= nil)
check("campaign replace hook", string.find(cs, "ZombieService.setReplace", 1, true) ~= nil)
check("debug perder", string.find(cs, 'cmd == "perder"', 1, true) ~= nil)
local dbg = fs.readFile("src/server/Campaign/CampaignDebug.luau")
check("playtest no_lost_zombies", string.find(dbg, '"no_lost_zombies"', 1, true) ~= nil)
local builder = fs.readFile("src/server/Campaign/Act1Builder.luau")
check("catch floor built", string.find(builder, "ChaoSeguranca", 1, true) ~= nil)
check("backing built", string.find(builder, "ParedeSeguranca", 1, true) ~= nil)

if failed > 0 then
	print(string.format("lost_zombies: %d failed, %d passed", failed, passed))
	error("lost_zombies checks failed")
end
print(string.format("lost_zombies: %d passed", passed))
