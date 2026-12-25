--!strict
--[[
	Act 1 set dressing (cycle 4 item 8): props stay off paths, doors, spawns
	and gameplay points; counts stay moderate; notes have Portuguese text.
	Run: lune run tests/act1_dressing.luau
]]

local Layout = require("../src/shared/Campaign/Act1Layout")
local Greybox = require("../src/shared/Campaign/Greybox")
local Dressing = require("../src/shared/Campaign/Act1Dressing")
local Strings = require("../src/shared/i18n/Strings")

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

local props, lights = Dressing.plan(Layout, Greybox)
local kinds: { [string]: number } = {}
for _, p in props do
	kinds[p.kind] = (kinds[p.kind] or 0) + 1
	check(
		string.format("%s %s %.1f,%.1f clear", p.kind, p.room, p.x, p.z),
		Dressing.blocked(p, Layout) == ""
	)
	if p.text then
		local text = (Strings.pt :: any)[p.text]
		check(
			"note text " .. p.text,
			typeof(text) == "string" and #text > 0 and (utf8.len(text) or 0) <= 90
		)
	end
end
for _, k in
	{
		"armario",
		"mural",
		"lousa",
		"carteira",
		"cavalete",
		"balcao",
		"maquina",
		"barraca",
		"lampiao",
		"poste",
		"varal",
		"bilhete",
	}
do
	check("has " .. k, (kinds[k] or 0) > 0)
end
-- Moderate counts.
check("props <= 160", #props <= 160)
check("lights <= 70", #lights <= 70)
local shadows, flicker = 0, 0
local kindsL: { [string]: number } = {}
for _, l in lights do
	kindsL[l.kind] = (kindsL[l.kind] or 0) + 1
	if l.shadows then
		shadows += 1
	end
	if l.flicker then
		flicker += 1
	end
end
check("few shadows", shadows >= 1 and shadows <= 4)
check("some flicker", flicker >= 3)
check("emergency lights", (kindsL.emergencia or 0) >= 5)
check("warm rest lights", (kindsL.quente or 0) == 3)
check("objective guide lights", (kindsL.objetivo or 0) >= 2)

-- The filter really blocks things on the path, on a spawn and in a door.
local function probe(x: number, z: number, room: string): string
	return Dressing.blocked(
		{ kind = "x", room = room, x = x, z = z, w = 2, d = 2, nx = 0, nz = 1, floor = true },
		Layout
	)
end
check("blocks route", probe(100, 0, "CorredorA") ~= "")
check("blocks spawn", probe(12, -8, "Descanso0") ~= "")
check("blocks door", probe(72, -9, "Artes") ~= "")
check("blocks crate", probe(110, 20, "Sala2") ~= "")
check("allows corner", probe(82, -30, "Artes") == "")

-- Item 9: the exit is a real outdoor exit (fence on its edges, street and
-- bus outside every rectangle).
local exitPlan = Dressing.exitPlan(Layout, Greybox)
check("exit fences", #exitPlan.fences >= 3)
local function insideAny(x: number, z: number): boolean
	for _, r in Layout.Rects do
		if x > r.x0 and x < r.x1 and z > r.z0 and z < r.z1 then
			return true
		end
	end
	return false
end
local bus = exitPlan.bus
for _, c in
	{
		{ bus.x - bus.width / 2, bus.z - bus.length / 2 },
		{ bus.x + bus.width / 2, bus.z + bus.length / 2 },
		{ bus.x, bus.z },
	}
do
	check("bus outside rects", not insideAny(c[1], c[2]))
end
for _, l in exitPlan.lamps do
	check("street lamp outside rects", not insideAny(l[1], l[2]))
end
local st = exitPlan.street
check("street outside", not insideAny(st.x0 + 0.5, (st.z0 + st.z1) / 2))
check("bus sign text", typeof((Strings.pt :: any).BusSign) == "string")

print(
	string.format(
		"dressing: %d props (%d lockers), %d lights (%d shadows, %d flicker)",
		#props,
		kinds.armario or 0,
		#lights,
		shadows,
		flicker
	)
)
if failed > 0 then
	print(string.format("act1 dressing: %d failed, %d passed", failed, passed))
	error("act1 dressing checks failed")
end
print(string.format("act1 dressing checks passed (%d)", passed))
