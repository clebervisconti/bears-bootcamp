--!strict
--[[
	Act 1 set dressing plan (cycle 4 item 8): an abandoned-for-the-night
	school during a blackout. Pure: rectangles in, a list of props and lights
	out, so Lune checks that nothing sits on a path, a door, a spawn or any
	gameplay point. Act1Builder turns each entry into a few original parts.

	Floor props keep their whole footprint:
	- 4 studs from every chapter route line (the walk and spawn_reach
	  tests follow those lines),
	- 3 studs from door openings (porta rects), 3.5 from spawns and beds,
	  4 from objectives, chests, shop desks and the courtyard cover,
	  2.5 from item and zombie points,
	- inside its room.
	Wall props (boards, notes, string lights, emergency lights) have no
	floor footprint and only need a wall segment (Greybox.walls never puts a
	wall across a door opening).
]]

local Dressing = {}

export type Rect = {
	id: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	kind: string,
	chapter: number,
}

export type Prop = {
	kind: string,
	room: string,
	x: number,
	z: number,
	w: number, -- footprint along x (0 for wall props)
	d: number, -- footprint along z
	nx: number, -- wall props: interior normal (x, z); floor props: facing
	nz: number,
	floor: boolean,
	text: string?, -- notes: i18n key
}

export type LightSpec = {
	kind: string, -- "corredor" | "quente" | "emergencia" | "poste" | "objetivo" | "sala"
	room: string,
	x: number,
	z: number,
	y: number,
	flicker: boolean,
	shadows: boolean,
	group: number?, -- courtyard lamps: 1..3, the wave whose clear turns it on
}

Dressing.RouteClear = 4
Dressing.DoorClear = 3
Dressing.SpawnClear = 3.5
Dressing.ThingClear = 4
Dressing.PointClear = 2.5

local function prop(
	kind: string,
	room: string,
	x: number,
	z: number,
	w: number,
	d: number,
	nx: number,
	nz: number,
	floor: boolean,
	text: string?
): Prop
	return {
		kind = kind,
		room = room,
		x = x,
		z = z,
		w = w,
		d = d,
		nx = nx,
		nz = nz,
		floor = floor,
		text = text,
	}
end

-- Distance from point to the axis-aligned box of a floor prop.
local function boxDist(p: Prop, x: number, z: number): number
	local dx = math.max(math.abs(x - p.x) - p.w / 2, 0)
	local dz = math.max(math.abs(z - p.z) - p.d / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

local function segDist(p: Prop, ax: number, az: number, bx: number, bz: number): number
	-- Sample the segment (routes are long straight lines); 1 stud steps.
	local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local steps = math.max(1, math.ceil(len))
	local best = math.huge
	for i = 0, steps do
		local t = i / steps
		best = math.min(best, boxDist(p, ax + (bx - ax) * t, az + (bz - az) * t))
	end
	return best
end

local function rectGap(p: Prop, r: Rect): number
	local dx = math.max(r.x0 - (p.x + p.w / 2), (p.x - p.w / 2) - r.x1, 0)
	local dz = math.max(r.z0 - (p.z + p.d / 2), (p.z - p.d / 2) - r.z1, 0)
	return math.sqrt(dx * dx + dz * dz)
end

local function insideRect(p: Prop, r: Rect): boolean
	return p.x - p.w / 2 >= r.x0 + 0.5
		and p.x + p.w / 2 <= r.x1 - 0.5
		and p.z - p.d / 2 >= r.z0 + 0.5
		and p.z + p.d / 2 <= r.z1 - 0.5
end

-- Cycle 6 B17: nothing stands in front of a doorway. The zone runs
-- DoorFront studs out on both sides of every door, 1 stud wider than it
-- (a chest 3.5 studs from the kitchen doorway left no room to pass).
Dressing.DoorFront = 6
function Dressing.doorFront(layout: any, x: number, z: number, w: number, d: number): string
	local f = Dressing.DoorFront
	for _, r in layout.Rects do
		if r.kind == "porta" then
			local alongX = (r.x1 - r.x0) > (r.z1 - r.z0)
			local x0 = if alongX then r.x0 - 1 else r.x0 - f
			local x1 = if alongX then r.x1 + 1 else r.x1 + f
			local z0 = if alongX then r.z0 - f else r.z0 - 1
			local z1 = if alongX then r.z1 + f else r.z1 + 1
			if x + w / 2 > x0 and x - w / 2 < x1 and z + d / 2 > z0 and z - d / 2 < z1 then
				return r.id
			end
		end
	end
	return ""
end

-- Why a floor prop is not allowed ("" when it is clear).
function Dressing.blocked(p: Prop, layout: any): string
	if not p.floor then
		return ""
	end
	local home: Rect? = nil
	for _, r in layout.Rects do
		if r.id == p.room then
			home = r
		end
	end
	if not home or not insideRect(p, home) then
		return "fora da sala"
	end
	for c, route in layout.Routes do
		for i = 1, #route - 1 do
			local a, b = route[i], route[i + 1]
			if segDist(p, a[1], a[2], b[1], b[2]) < Dressing.RouteClear then
				return "caminho " .. c
			end
		end
	end
	for _, r in layout.Rects do
		if r.kind == "porta" and rectGap(p, r) < Dressing.DoorClear then
			return "porta " .. r.id
		end
	end
	local front = Dressing.doorFront(layout, p.x, p.z, p.w, p.d)
	if front ~= "" then
		return "frente da porta " .. front
	end
	for _, list in layout.Spawns do
		for _, s in list do
			if boxDist(p, s[1], s[2]) < Dressing.SpawnClear then
				return "spawn"
			end
		end
	end
	for _, list in layout.Beds do
		for _, s in list do
			if boxDist(p, s[1], s[2]) < Dressing.SpawnClear then
				return "cama"
			end
		end
	end
	local things = {}
	for _, o in layout.Objectives do
		if o.x and o.z then
			table.insert(things, { o.x, o.z, Dressing.ThingClear })
		end
	end
	for _, c in layout.Crates do
		table.insert(things, { c.x, c.z, Dressing.ThingClear })
	end
	for _, s in layout.Shops do
		table.insert(things, { s.x, s.z, Dressing.ThingClear })
	end
	for _, b in layout.AmmoBoxes or {} do
		table.insert(things, { b.x, b.z, Dressing.ThingClear })
	end
	for _, list in layout.Spots or {} do
		for _, sp in list do
			table.insert(things, { sp.x, sp.z, Dressing.ThingClear })
		end
	end
	if layout.Grade then
		table.insert(things, { layout.Grade.x, 0, Dressing.ThingClear + 4 })
	end
	for _, c in layout.Cover do
		table.insert(things, { c.x, c.z, Dressing.ThingClear + math.max(c.sx, c.sz) / 2 })
	end
	for _, pt in layout.ItemPoints do
		table.insert(things, { pt.x, pt.z, Dressing.PointClear })
	end
	for _, pt in layout.ZombiePoints do
		table.insert(things, { pt.x, pt.z, Dressing.PointClear })
	end
	for _, t in things do
		if boxDist(p, t[1], t[2]) < t[3] then
			return string.format("ponto %d,%d", t[1], t[2])
		end
	end
	return ""
end

local function center(r: Rect): (number, number)
	return (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2
end

local NOTES = {
	"NotaOnibus",
	"NotaFundos",
	"NotaNevoa",
	"NotaGincana",
	"NotaJuntos",
	"NotaTobias",
}
-- The children's drawing (five bears and a yellow bus) is drawn with GUI
-- shapes on the easels (Act1Decor.drawing), not written as text (cycle 5).

function Dressing.plan(layout: any, greybox: any): ({ Prop }, { LightSpec })
	local props: { Prop } = {}
	local lights: { LightSpec } = {}
	local byId: { [string]: Rect } = {}
	for _, r in layout.Rects do
		byId[r.id] = r
	end
	local noteIndex = 0
	local function nextNote(): string
		noteIndex = noteIndex % #NOTES + 1
		return NOTES[noteIndex]
	end

	-- Wall props along every wall segment, by room kind.
	local boardDone: { [string]: boolean } = {}
	for _, seg in greybox.walls(layout.Rects) do
		local r = byId[seg.rect]
		if r and r.kind ~= "porta" and r.kind ~= "entrada" then
			local cx, cz = center(r)
			local nx, nz = 0, 0
			if seg.axis == "x" then
				nz = if cz > seg.fixed then 1 else -1
			else
				nx = if cx > seg.fixed then 1 else -1
			end
			local len = seg.b - seg.a
			local side = if seg.axis == "x"
				then (if seg.fixed == r.z0 then "n" else "s")
				else (if seg.fixed == r.x0 then "w" else "e")
			local function at(t: number, inset: number): (number, number)
				if seg.axis == "x" then
					return t, seg.fixed + nz * inset
				end
				return seg.fixed + nx * inset, t
			end
			if r.kind == "corredor" and len >= 10 then
				if side == "n" or side == "w" then
					-- Lockers in runs of three, every 16 studs.
					local t = seg.a + 4
					while t + 4 <= seg.b do
						for k = 0, 2 do
							local x, z = at(t + k * 3.1, 1.0)
							local w = if seg.axis == "x" then 3 else 1
							local d = if seg.axis == "x" then 1 else 3
							table.insert(props, prop("armario", r.id, x, z, w, d, nx, nz, true))
						end
						t += 16
					end
				else
					-- Notice boards and story notes on the other side.
					local t = seg.a + 8
					while t + 4 <= seg.b do
						local x, z = at(t, 0.6)
						table.insert(
							props,
							prop("mural", r.id, x, z, 0, 0, nx, nz, false, nextNote())
						)
						t += 30
					end
				end
			elseif
				r.kind == "sala"
				and len >= 12
				and not boardDone[r.id]
				and (side == "n" or side == "s")
			then
				boardDone[r.id] = true
				local x, z = at((seg.a + seg.b) / 2, 0.6)
				local kind = if r.id == "Artes"
						or r.id == "Sala2"
						or r.id == "Biblioteca"
					then "lousa"
					else "mural"
				table.insert(props, prop(kind, r.id, x, z, 0, 0, nx, nz, false, nextNote()))
			elseif r.kind == "descanso" and len >= 6 then
				-- Warm string lights along the top of every rest-room wall.
				local x, z = at((seg.a + seg.b) / 2, 0.6)
				local p = prop("varal", r.id, x, z, 0, 0, nx, nz, false)
				p.w = 0
				p.d = 0;
				(p :: any).len = len - 2
				table.insert(props, p)
				if side == "n" and len >= 14 then
					local nx2, nz2 = at(seg.a + len * 0.3, 0.6)
					table.insert(
						props,
						prop("bilhete", r.id, nx2, nz2, 0, 0, nx, nz, false, nextNote())
					)
				end
			end
		end
	end

	-- Floor props per room (filtered below).
	local function add(
		kind: string,
		room: string,
		x: number,
		z: number,
		w: number,
		d: number,
		nx: number,
		nz: number
	)
		table.insert(props, prop(kind, room, x, z, w, d, nx, nz, true))
	end
	-- Camp room: two tents and lanterns.
	add("barraca", "Descanso0", 36, -12, 6, 6, 0, 1)
	add("barraca", "Descanso0", 28, -13, 6, 6, 0, 1)
	for _, room in { "Descanso0", "Descanso1", "Descanso2" } do
		local r = byId[room]
		for _, c in
			{
				{ r.x0 + 1.5, r.z0 + 1.5 },
				{ r.x1 - 1.5, r.z1 - 1.5 },
				{ r.x0 + 1.5, r.z1 - 1.5 },
				{ r.x1 - 1.5, r.z0 + 1.5 },
			}
		do
			add("lampiao", room, c[1], c[2], 1, 1, 0, 1)
		end
	end
	-- Art room easels, classroom desks, office cabinets.
	for _, x in { 64, 70, 78 } do
		add("cavalete", "Artes", x, -29.5, 2, 2, 0, -1)
	end
	for _, x in { 100, 106, 112 } do
		for _, z in { 14, 20, 26 } do
			add("carteira", "Sala2", x, z, 3, 2, 0, -1)
		end
	end
	for _, x in { 150, 154, 158 } do
		add("arquivo", "Secretaria", x, 8.6, 2.5, 2, 0, -1)
	end
	-- Cantina: counter and a vending machine without brands.
	add("balcao", "Cantina", 452, -22.2, 16, 2.4, 0, 1)
	add("maquina", "Cantina", 401.6, 21.6, 3, 2.6, 0, -1)
	add("maquina", "Cantina", 405.4, 21.6, 3, 2.6, 0, -1)
	add("balcao", "Cozinha", 430, -48.2, 18, 2.4, 0, 1)
	-- Courtyard lamp posts.
	for _, c in Dressing.YardLamps do
		add("poste", "Patio", c[1], c[2], 1, 1, 0, 1)
	end

	local kept: { Prop } = {}
	for _, p in props do
		if Dressing.blocked(p, layout) == "" then
			table.insert(kept, p)
		end
	end

	-- Lights. Corridors: dim and cool, one every 24 studs, every third one
	-- flickers. Rooms: one dim lamp. Rest rooms: warm and brighter (the
	-- brightest thing ahead is the way to go), one shadow each.
	for _, r in layout.Rects do
		local cx, cz = center(r)
		if r.kind == "corredor" then
			local n = 0
			local x = r.x0 + 12
			while x < r.x1 - 4 do
				n += 1
				table.insert(lights, {
					kind = "corredor",
					room = r.id,
					x = x,
					z = cz,
					y = 15,
					flicker = n % 3 == 2,
					shadows = false,
				})
				x += 24
			end
		elseif r.kind == "descanso" then
			table.insert(lights, {
				kind = "quente",
				room = r.id,
				x = cx,
				z = cz,
				y = 11,
				flicker = false,
				shadows = true,
			})
		elseif r.kind == "sala" then
			table.insert(lights, {
				kind = "sala",
				room = r.id,
				x = cx,
				z = cz,
				y = 15,
				flicker = r.id == "Banheiro" or r.id == "Biblioteca",
				shadows = false,
			})
		end
	end
	-- Red/amber emergency lights over every rest-room door, both sides.
	for _, d in layout.Doors do
		local r = byId[d.rect]
		local cx, cz = center(r)
		table.insert(lights, {
			kind = "emergencia",
			room = d.rect,
			x = cx,
			z = cz,
			y = layout.DoorHeight + 1.5,
			flicker = false,
			shadows = false,
		})
	end
	-- Amber guide light over every "usar" objective and the back gate.
	for _, o in layout.Objectives do
		-- One per place: the fuel cap shares the generator's light.
		if o.tipo == "usar" and o.x and o.z and o.id ~= "abastecer" then
			table.insert(lights, {
				kind = "objetivo",
				room = o.id,
				x = o.x,
				z = o.z,
				y = 7.5,
				flicker = false,
				shadows = false,
			})
		end
	end
	local gate = byId.PPortao
	if gate then
		local gx, gz = center(gate)
		table.insert(lights, {
			kind = "emergencia",
			room = "PPortao",
			x = gx,
			z = gz,
			y = 13,
			flicker = false,
			shadows = false,
		})
	end
	for _, p in kept do
		if p.kind == "poste" then
			table.insert(lights, {
				kind = "poste",
				room = p.room,
				x = p.x,
				z = p.z,
				y = 10,
				flicker = false,
				shadows = false,
				group = Dressing.lampGroup(p.x),
			})
		end
	end
	return kept, lights
end

-- Cycle 6 item 3: the courtyard (finale arena) as a school yard at night.
-- Lamp posts: two per group, west / middle / east; each finale wave
-- cleared turns one group fully on (before that they are dim).
Dressing.YardLamps = {
	{ 623, -47 },
	{ 616, 46 },
	{ 672, -46 },
	{ 638, 47 },
	{ 730.5, -48.5 },
	{ 721, 47.5 },
}

function Dressing.lampGroup(x: number): number
	if x < 630 then
		return 1
	elseif x < 700 then
		return 2
	end
	return 3
end

-- Brightness / range of a courtyard lamp at a lamp level (0 = before any
-- wave was cleared). A lamp is on when level >= its group.
Dressing.LampDim = { brightness = 0.45, range = 24 }
Dressing.LampOn = { brightness = 1.6, range = 40 }
function Dressing.lampState(group: number, level: number): { brightness: number, range: number }
	return if level >= group then Dressing.LampOn else Dressing.LampDim
end

export type YardPlan = {
	props: { Prop },
	roof: { x0: number, z0: number, x1: number, z1: number, y: number },
	court: { x0: number, z0: number, x1: number, z1: number },
	trees: { { number } }, -- x, z, top of the planter
	moons: { { number } }, -- x, z, y
}

-- Clear lanes from the three wave entrances to the generator (local x, z).
-- New courtyard props keep RouteClear studs from them.
Dressing.Lanes = {
	{ { 614, 36 }, { 660, -10 }, { 706, -46 } },
	{ { 656, -48 }, { 706, -46 } },
	{ { 696, 48 }, { 706, -46 } },
}

function Dressing.laneBlocked(p: Prop): string
	for i, lane in Dressing.Lanes do
		for k = 1, #lane - 1 do
			local a, b = lane[k], lane[k + 1]
			if segDist(p, a[1], a[2], b[1], b[2]) < Dressing.RouteClear then
				return "corredor de onda " .. i
			end
		end
	end
	return ""
end

function Dressing.courtyardPlan(layout: any): YardPlan
	local props: { Prop } = {}
	local function add(
		kind: string,
		x: number,
		z: number,
		w: number,
		d: number,
		nx: number,
		nz: number
	)
		table.insert(props, prop(kind, "Patio", x, z, w, d, nx, nz, true))
	end
	-- Covered walkway along the south wall (posts; the roof has no footprint).
	for _, x in { 642, 654, 666, 678, 686 } do
		add("coberturaPoste", x, 43.2, 0.6, 0.6, 0, -1)
	end
	add("banco", 672, 47.6, 5, 1.6, 0, -1)
	add("banco", 632, -30, 5, 1.6, 0, 1)
	add("banco", 690, 22, 1.6, 5, -1, 0)
	-- Bicycle rack by the west wall, flagpole, recycling bins, the hoop.
	add("bicicletario", 615, 18, 1.5, 7, 1, 0)
	add("bandeira", 624, -10, 2, 2, 0, 1)
	add("lixeira", 640, -47, 1.5, 1.5, 0, 1)
	add("lixeira", 642, -47, 1.5, 1.5, 0, 1)
	add("lixeira", 722, -6, 1.5, 1.5, -1, 0)
	add("cesta", 729.6, 30, 1, 1, -1, 0)
	local kept: { Prop } = {}
	for _, p in props do
		if Dressing.blocked(p, layout) == "" and Dressing.laneBlocked(p) == "" then
			table.insert(kept, p)
		end
	end
	local trees = {}
	for _, c in layout.Cover do
		if c.name == "Canteiro" then
			table.insert(trees, { c.x, c.z, c.sy })
		end
	end
	return {
		props = kept,
		roof = { x0 = 640.5, z0 = 42.6, x1 = 687.5, z1 = 49.5, y = 9.2 },
		court = { x0 = 704, z0 = 16, x1 = 728, z1 = 44 },
		trees = trees,
		moons = { { 648, 0, 44 }, { 700, 0, 44 } },
	}
end

-- Exit (cycle 4 item 9): after the back gate the act ends outdoors, on the
-- street of the story. The exit's own walls stay as invisible collision;
-- what you see is a school fence on those edges, the street beyond the east
-- fence and the parked school bus with its lights on, all outside every
-- rectangle (nothing to walk into).
export type Fence = { x0: number, z0: number, x1: number, z1: number }
export type ExitPlan = {
	fences: { Fence },
	street: { x0: number, z0: number, x1: number, z1: number },
	bus: { x: number, z: number, length: number, width: number },
	lamps: { { number } },
}

function Dressing.exitPlan(layout: any, greybox: any): ExitPlan
	local fences: { Fence } = {}
	local exitRect: Rect? = nil
	for _, r in layout.Rects do
		if r.kind == "saida" then
			exitRect = r
		end
	end
	assert(exitRect, "no saida rect")
	for _, seg in greybox.walls(layout.Rects) do
		if seg.rect == exitRect.id then
			if seg.axis == "x" then
				table.insert(fences, { x0 = seg.a, z0 = seg.fixed, x1 = seg.b, z1 = seg.fixed })
			else
				table.insert(fences, { x0 = seg.fixed, z0 = seg.a, x1 = seg.fixed, z1 = seg.b })
			end
		end
	end
	local e = exitRect
	local street = { x0 = e.x1 + 1, z0 = e.z0 - 40, x1 = e.x1 + 40, z1 = e.z1 + 40 }
	return {
		fences = fences,
		street = street,
		bus = { x = e.x1 + 14, z = (e.z0 + e.z1) / 2, length = 26, width = 7 },
		lamps = { { e.x1 + 4, e.z0 - 8 }, { e.x1 + 4, e.z1 + 8 }, { e.x1 + 30, e.z1 + 20 } },
	}
end

return Dressing
