--!strict
--[[
	Headless checks for the Act 1 greybox layout (E2): no overlapping rooms,
	every room reachable from the camp room to the exit, doorways wide enough
	for a bear and a zombie, required tags per chapter (E2-S5) and scope sizes.
	Run: lune run tests/act1_layout.luau
]]

local Greybox = require("../src/shared/Campaign/Greybox")
local Layout = require("../src/shared/Campaign/Act1Layout")
local TagCheck = require("../src/shared/Campaign/TagCheck")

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

local rects = Layout.Rects

-- Cycle 3 finding 4: every indoor rectangle has a ceiling; the patio stays open.
for _, r in rects do
	local indoor = r.kind == "descanso"
		or r.kind == "corredor"
		or r.kind == "sala"
		or r.kind == "porta"
	check("ceiling over " .. r.id, Greybox.roofed(r.kind) == indoor)
end
check("patio open-air", not Greybox.roofed("patio") and not Greybox.roofed("saida"))

check("no overlapping rooms", #Greybox.overlaps(rects) == 0)
for _, pair in Greybox.overlaps(rects) do
	print("  overlap " .. pair[1] .. " / " .. pair[2])
end

-- Walls: closed doors are 1-stud walls centred on the edge, so a 6-stud
-- doorway leaves 5 studs clear. Zombies path with AgentRadius 2 (4 wide).
local reach = Greybox.reachable(rects, "Descanso0", 6)
for _, r in rects do
	check("reachable " .. r.id, reach[r.id] == true)
end
check("exit reachable", reach[Layout.ExitZone] == true)

for _, o in Greybox.openings(rects) do
	check("opening " .. o.a .. "/" .. o.b .. " wide enough", o.width >= 6)
end

-- Every doorway rectangle connects exactly two spaces.
for _, r in rects do
	if r.kind == "porta" then
		local n = 0
		for _, s in rects do
			if s ~= r and Greybox.shared(r, s) > 0 then
				n += 1
			end
		end
		check(r.id .. " joins two spaces", n == 2)
	end
end

-- With the next rest room's entrance door closed, nothing past it is reachable
-- (the door is the only way through: no shortcut around a chapter).
local closed = { P1e = true }
local before = Greybox.reachable(rects, "Descanso0", 6, closed)
check("door 1 is the only way on", before.Descanso1 == nil and before.Saida == nil)
closed = { PEnrolar = true }
local cantina = Greybox.reachable(rects, "Descanso1", 6, closed)
check("rolling door blocks the west corridor", cantina.CorredorOeste == nil)
closed = { PPortao = true }
local yard = Greybox.reachable(rects, "Descanso2", 6, closed)
check("back gate blocks the exit", yard.Saida == nil)

local walls = Greybox.walls(rects)
check("walls generated", #walls > 60)
for _, seg in walls do
	check("wall " .. seg.rect .. " has length", seg.b - seg.a > 0)
end
-- The camp room has exactly one opening (its east door).
local campOpen = 0
for _, o in Greybox.openings(rects) do
	if o.a == "Descanso0" or o.b == "Descanso0" then
		campOpen += 1
	end
end
check("camp room has one door", campOpen == 1)

-- Scope sizes (§12.3 - §12.6).
local function size(id: string): (number, number)
	local r = Layout.rect(id) :: Greybox.Rect
	return r.x1 - r.x0, r.z1 - r.z0
end
local w, d = size("Descanso0")
check("camp room 48 x 36", w == 48 and d == 36)
w, d = size("CorredorA")
check("corridor A 96 x 12", w == 96 and d == 12)
w, d = size("Cantina")
check("cantina 64 x 48", w == 64 and d == 48)
w, d = size("Patio")
check("courtyard 120 x 100", w == 120 and d == 100)
w, d = size("Saida")
check("exit zone 24 x 24", w == 24 and d == 24)
w, d = size("PPortao")
check("back gate 16 wide", d == 16)
check("origin around (0, 0, 1400)", Layout.Origin.z == 1400)

-- Markers: every 24 studs along each chapter route.
local markerCount = {}
for c = 1, Layout.Chapters do
	local markers = Greybox.markers(Layout.Routes[c], Layout.MarkerSpacing)
	markerCount[c] = #markers
	check("cap " .. c .. " has >= 5 markers", #markers >= 5)
	for i = 2, #markers do
		check("cap " .. c .. " marker spacing", markers[i].distance - markers[i - 1].distance == 24)
	end
	for _, m in markers do
		check(
			string.format("cap %d marker at %d,%d on the floor", c, m.x, m.z),
			Greybox.find(rects, m.x, m.z) ~= nil
		)
	end
end
check("cap 1 ten markers", markerCount[1] == 10)
check("cap 2 fourteen+ markers", markerCount[2] >= 14)

-- Every point and objective stands on a floor rectangle.
local function onFloor(x: number, z: number): boolean
	local r = Greybox.find(rects, x, z)
	return r ~= nil and r.kind ~= "porta"
end
for _, pnt in Layout.ZombiePoints do
	check(string.format("zombie point %d,%d on a floor", pnt.x, pnt.z), onFloor(pnt.x, pnt.z))
end
for _, pnt in Layout.ItemPoints do
	check(string.format("item point %d,%d on a floor", pnt.x, pnt.z), onFloor(pnt.x, pnt.z))
end
for _, o in Layout.Objectives do
	check("objective " .. o.id .. " on a floor", onFloor(o.x, o.z))
end
for room, list in Layout.Spawns do
	local r = Layout.rect(room) :: Greybox.Rect
	for _, s in list do
		check("spawn in " .. room, Greybox.contains(r, s[1], s[2]))
	end
end

-- Counts from the scope.
local function countPoints(chapter: number, kind: string): number
	local n = 0
	for _, pnt in Layout.ZombiePoints do
		if pnt.chapter == chapter and pnt.kind == kind then
			n += 1
		end
	end
	return n
end
check(
	"cap 1: 6 wanderers, 3 hordes",
	countPoints(1, "errante") == 6 and countPoints(1, "bando") == 3
)
check(
	"cap 2: 10 wanderers (kitchen + inner yard, cycle 5), 4 hordes, 2 waves",
	countPoints(2, "errante") == 10 and countPoints(2, "bando") == 4 and countPoints(2, "onda") == 2
)
check(
	"cap 3: 6 wanderers, 9 wave points",
	countPoints(3, "errante") == 6 and countPoints(3, "onda") == 9
)
local entrances = {}
for _, pnt in Layout.ZombiePoints do
	if pnt.chapter == 3 and pnt.kind == "onda" then
		entrances[pnt.entrance or "?"] = (entrances[pnt.entrance or "?"] or 0) + 1
	end
end
check("three wave entrances O N S", entrances.O == 3 and entrances.N == 3 and entrances.S == 3)
local items = { 0, 0, 0 }
for _, pnt in Layout.ItemPoints do
	items[pnt.chapter] += 1
end
check("item points 8 / 10 / 12", items[1] == 8 and items[2] == 10 and items[3] == 12)

-- Tag check over the declared layout, using the builder's tagging rules.
local entries: { TagCheck.Entry } = {}
for _, room in Layout.RestRooms do
	table.insert(
		entries,
		{ tag = "SalaDescanso", attrs = { Capitulo = room.chapter, Final = false } }
	)
end
for _, door in Layout.Doors do
	table.insert(
		entries,
		{ tag = "PortaDescanso", attrs = { Capitulo = door.chapter, Lado = door.side } }
	)
end
for c = 1, Layout.Chapters do
	for _, m in Greybox.markers(Layout.Routes[c], Layout.MarkerSpacing) do
		table.insert(entries, { tag = "Marco", attrs = { Capitulo = c, Distancia = m.distance } })
	end
end
for _, pnt in Layout.ZombiePoints do
	table.insert(
		entries,
		{ tag = "PontoZumbi", attrs = { Capitulo = pnt.chapter, Tipo = pnt.kind } }
	)
end
for _, pnt in Layout.ItemPoints do
	table.insert(
		entries,
		{ tag = "PontoItem", attrs = { Capitulo = pnt.chapter, Categoria = pnt.kind } }
	)
end
for _, o in Layout.Objectives do
	table.insert(
		entries,
		{ tag = "Objetivo", attrs = { Capitulo = o.chapter, ObjetivoId = o.id, Tipo = o.tipo } }
	)
end
for _, v in Layout.Variants do
	table.insert(
		entries,
		{ tag = "Variante", attrs = { Capitulo = v.chapter, Opcoes = v.options } }
	)
end
table.insert(entries, { tag = "ZonaSaida", attrs = { Ato = 1 } })
local expected: { [number]: { string } } = {}
for c = 1, Layout.Chapters do
	expected[c] = {}
	for _, o in Layout.objectivesFor(c) do
		table.insert(expected[c], o.id)
	end
end
local problems = TagCheck.run(entries, Layout.Chapters, expected)
for _, msg in problems do
	print("  tag check: " .. msg)
end
check("tag check passes", #problems == 0)

-- The check really fails when something is missing.
local broken = table.clone(entries)
for i = #broken, 1, -1 do
	if
		broken[i].tag == "PortaDescanso"
		and broken[i].attrs.Lado == "entrada"
		and broken[i].attrs.Capitulo == 3
	then
		table.remove(broken, i)
	end
end
check("tag check catches a missing door", #TagCheck.run(broken, Layout.Chapters, expected) > 0)

-- Objective order: one final objective per chapter, rest/exit/climax/finale flags.
for c = 1, Layout.Chapters do
	local list = Layout.objectivesFor(c)
	local last = list[#list]
	check("cap " .. c .. " ends at a rest room or the exit", last.rest == true or last.exit == true)
end

if failed > 0 then
	error(string.format("%d layout checks failed", failed))
end
print(string.format("act1 layout checks passed (%d)", passed))
