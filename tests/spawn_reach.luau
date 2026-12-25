--!strict
--[[
	Cycle 2, defect 6: zombies never spawn in a room the picked variant made
	unreachable (locked bathroom), and every other point stays valid.
	Run: lune run tests/spawn_reach.luau
]]

local Greybox = require("../src/shared/Campaign/Greybox")
local Layout = require("../src/shared/Campaign/Act1Layout")
local SpawnReach = require("../src/shared/Campaign/SpawnReach")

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

local open = { banheiro = 1, biblioteca = 1 }
local locked = { banheiro = 2, biblioteca = 2 }

for c = 1, Layout.Chapters do
	local rooms = SpawnReach.rooms(Greybox, Layout, c, open)
	for _, p in Layout.ZombiePoints do
		if p.chapter == c then
			local room = SpawnReach.roomAt(Greybox, Layout, p.x, p.z)
			check(string.format("cap %d point (%d,%d) has a room", c, p.x, p.z), room ~= "")
			check(
				string.format("cap %d point (%d,%d) in %s reachable (open)", c, p.x, p.z, room),
				rooms[room] == true
			)
		end
	end
	for _, r in Layout.RestRooms do
		check("rest room " .. r.room .. " never spawnable", rooms[r.room] == nil)
	end
end

local ch1 = SpawnReach.rooms(Greybox, Layout, 1, locked)
check("locked bathroom is not spawnable", ch1.Banheiro == nil)
check("corridor A still spawnable", ch1.CorredorA == true)
check("art room still spawnable", ch1.Artes == true)

local inBathroom = 0
for _, p in Layout.ZombiePoints do
	if p.chapter == 1 and SpawnReach.roomAt(Greybox, Layout, p.x, p.z) == "Banheiro" then
		inBathroom += 1
		check("bathroom point excluded when locked", ch1.Banheiro ~= true)
	end
end
check("layout has bathroom points (the cycle 1 stuck case)", inBathroom > 0)

-- The tipped tables block only one of the two library doors.
local ch2 = SpawnReach.rooms(Greybox, Layout, 2, locked)
check("library still spawnable with tables tipped", ch2.Biblioteca == true)
check("cantina spawnable", ch2.Cantina == true)
check("kitchen spawnable (climax entrance)", ch2.Cozinha == true)

local ch3 = SpawnReach.rooms(Greybox, Layout, 3, locked)
for _, id in { "EntradaO", "EntradaN", "EntradaS", "Patio" } do
	check("chapter 3 " .. id .. " spawnable", ch3[id] == true)
end
check("unknown chapter gives nothing", next(SpawnReach.rooms(Greybox, Layout, 9, open)) == nil)

-- Cycle 5 item 5: varying objective spots never sit behind a locked door.
local ObjectiveSpots = require("../src/shared/Campaign/ObjectiveSpots")
local seed = 7
local function rng(a: number, b: number): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return a + seed % (b - a + 1)
end
for _, o in Layout.Objectives do
	if o.spots then
		local list = (Layout.Spots :: any)[o.spots]
		check(o.id .. " has spots", list ~= nil and #list >= 2)
		for _, sp in list do
			local room = SpawnReach.roomAt(Greybox, Layout, sp.x, sp.z)
			check(
				string.format("%s spot (%d,%d) in %s", o.id, sp.x, sp.z, sp.room),
				room == sp.room
			)
		end
		for _, picks in
			{ open, locked, { banheiro = 2, biblioteca = 1 }, { banheiro = 1, biblioteca = 2 } }
		do
			local rooms = SpawnReach.rooms(Greybox, Layout, o.chapter, picks)
			for _ = 1, 40 do
				local chosen = ObjectiveSpots.pick(list, rooms, o.count or 1, rng)
				check(o.id .. " enough reachable spots", #chosen == (o.count or 1))
				local seen = {}
				for _, sp in chosen do
					check(o.id .. " spot reachable " .. sp.room, rooms[sp.room] == true)
					check(o.id .. " distinct spots", not seen[sp])
					seen[sp] = true
				end
			end
		end
	end
end
-- Locked bathroom: fuses go to the art room and room 2, never the bathroom.
do
	local rooms = SpawnReach.rooms(Greybox, Layout, 1, locked)
	for _ = 1, 30 do
		for _, sp in ObjectiveSpots.pick((Layout.Spots :: any).fusivel, rooms, 2, rng) do
			check("no fuse in locked bathroom", sp.room ~= "Banheiro")
		end
	end
end
-- Every objective (fixed ones too) is in a room reachable from its chapter's
-- rest room with every variant combination, except what the grade guards in
-- chapter 1 (the grade is opened by the panel, an earlier step).
for _, o in Layout.Objectives do
	for _, picks in { open, locked } do
		local rooms = SpawnReach.rooms(Greybox, Layout, o.chapter, picks)
		local room = SpawnReach.roomAt(Greybox, Layout, o.x, o.z)
		local isRest = false
		for _, rr in Layout.RestRooms do
			isRest = isRest or rr.room == room
		end
		check("objective " .. o.id .. " reachable (" .. room .. ")", isRest or rooms[room] == true)
	end
end
-- The panel sits on the rest-room side of the grade.
do
	local panel
	for _, o in Layout.Objectives do
		if o.id == "painel" then
			panel = o
		end
	end
	check("panel before grade", panel ~= nil and panel.x < Layout.Grade.x - 1)
	for _, sp in (Layout.Spots :: any).fusivel do
		check("fuse before grade", sp.x < Layout.Grade.x)
	end
end

print(string.format("spawn_reach: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("spawn_reach failed")
end
