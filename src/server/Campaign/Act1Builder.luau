--!strict
--[[
	Act 1 "A Escola" greybox (scope §12). Anchored parts built in a loose
	folder and parented to Workspace.Campanha.Ato1 in one go, like the
	School and Church builders. Origin (0, 0, 1400), away from the city.

	Colours: grey floors, white walls, yellow doors and objectives, green rest
	rooms, red zombie points and blue markers only with the DebugMapa attribute.
	Every tag and attribute from scope §12.2 is applied here (ADR-006).
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CampaignFolder = Shared:WaitForChild("Campaign")
local Layout = require(CampaignFolder:WaitForChild("Act1Layout"))
local Greybox = require(CampaignFolder:WaitForChild("Greybox"))
local CNames = require(CampaignFolder:WaitForChild("Names"))
local SpawnReach = require(CampaignFolder:WaitForChild("SpawnReach"))
local CatchGeometry = require(CampaignFolder:WaitForChild("CatchGeometry"))
local DNames = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))

local CollisionGroups = require(script.Parent.Parent.Defense.CollisionGroups)
local Act1Decor = require(script.Parent.Act1Decor)

-- Room looks (cycle 4 item 8): floor, wall with a painted lower band,
-- ceiling and sleeping-bag colours per room kind.
local Look = {}
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local TILE_ROOMS = { Cantina = true, Banheiro = true, Cozinha = true, PatioInterno = true }
function Look.floor(r: Greybox.Rect): { color: Color3, material: string }
	if r.kind == "descanso" then
		return { color = rgb(140, 98, 64), material = "WoodPlanks" }
	elseif r.kind == "corredor" or r.kind == "porta" or TILE_ROOMS[r.id] then
		return { color = rgb(176, 172, 160), material = "CeramicTiles" }
	elseif r.kind == "sala" then
		return { color = rgb(150, 112, 76), material = "WoodPlanks" }
	elseif r.kind == "saida" then
		return { color = rgb(70, 72, 76), material = "Asphalt" }
	end
	return { color = rgb(104, 106, 108), material = "Concrete" }
end
function Look.wall(r: Greybox.Rect): { color: Color3, material: string, band: Color3? }
	if r.kind == "descanso" then
		return { color = rgb(224, 200, 160), material = "Plaster", band = rgb(160, 88, 48) }
	elseif r.kind == "corredor" or r.kind == "porta" then
		return { color = rgb(214, 208, 190), material = "Plaster", band = rgb(40, 104, 112) }
	elseif r.id == "Cantina" or r.id == "Cozinha" then
		return { color = rgb(222, 214, 196), material = "Plaster", band = rgb(150, 52, 46) }
	elseif r.kind == "sala" then
		return { color = rgb(198, 208, 214), material = "Plaster", band = rgb(48, 66, 116) }
	end
	return { color = rgb(130, 76, 62), material = "Brick", band = nil }
end
function Look.ceiling(r: Greybox.Rect): Color3
	return if r.kind == "descanso" then rgb(196, 174, 140) else rgb(176, 176, 170)
end
local BAGS = {
	rgb(200, 70, 60),
	rgb(60, 110, 180),
	rgb(230, 170, 50),
	rgb(80, 150, 90),
	rgb(150, 80, 160),
	rgb(220, 120, 60),
}
function Look.bag(i: number): Color3
	return BAGS[((i - 1) % #BAGS) + 1]
end

export type DoorInfo = {
	id: string,
	room: string,
	side: string,
	chapter: number,
	door: BasePart,
	barrier: BasePart,
}

export type Built = {
	root: Folder,
	doors: { [string]: DoorInfo },
	volumes: { [string]: BasePart }, -- rest room / zone volumes by rect id
	objectives: { [string]: BasePart },
	spawns: { [string]: { CFrame } },
	-- One engine SpawnLocation per rest room; only the current one is Enabled.
	spawnLocations: { [string]: SpawnLocation },
	beds: { [string]: { BasePart } },
	crates: { BasePart },
	itemPoints: { BasePart },
	zombiePoints: { BasePart },
	markers: { BasePart },
	variants: { [string]: Folder },
	-- Cycle 5 item 5: candidate parts of the varying "coletar" objectives.
	spots: { [string]: { BasePart } },
	grade: BasePart,
	rolling: BasePart,
	gate: BasePart,
	areas: { number },
}

local ThingLooks = require(script.Parent.ThingLooks)

local Act1Builder = {}

local O = Layout.Origin
local WALL_H = Layout.WallHeight
local DOOR_H = Layout.DoorHeight

local WHITE = Color3.fromRGB(236, 236, 232)
local GREEN = Color3.fromRGB(96, 168, 104)
local YELLOW = Color3.fromRGB(240, 196, 40)
local RED = Color3.fromRGB(210, 50, 50)
local BLUE = Color3.fromRGB(60, 120, 230)

function Act1Builder.world(x: number, z: number, y: number?): Vector3
	return Vector3.new(O.x + x, O.y + (y or 0), O.z + z)
end

local world = Act1Builder.world

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function ghost(p: BasePart)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

local function tag(inst: Instance, name: string, attrs: { [string]: any }?)
	CollectionService:AddTag(inst, name)
	if attrs then
		for k, v in attrs do
			inst:SetAttribute(k, v)
		end
	end
end

local function rectCenter(r: Greybox.Rect): (number, number, number, number)
	return (r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.x1 - r.x0, r.z1 - r.z0
end

-- The door of a doorway rectangle spans its long side; travel is along the short one.
local function doorFrame(r: Greybox.Rect, height: number, y: number): (CFrame, Vector3)
	local cx, cz, w, d = rectCenter(r)
	local cf = CFrame.new(world(cx, cz, y))
	if w < d then
		return cf, Vector3.new(1, height, d)
	end
	return cf, Vector3.new(w, height, 1)
end

local function folderFor(root: Folder, r: Greybox.Rect, doorRoom: { [string]: string }): Folder
	local name = if r.kind == "descanso" then r.id else doorRoom[r.id] or ("Cap" .. r.chapter)
	local existing = root:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	return f
end

local function prompt(
	parent: BasePart,
	name: string,
	actionKey: string,
	objectKey: string?,
	hold: number
)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name
	pp.ActionText = i18n.t(actionKey, "pt")
	pp.ObjectText = if objectKey then i18n.t(objectKey, "pt") else ""
	pp.HoldDuration = hold
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp.Parent = parent
	return pp
end

function Act1Builder.build(): Built
	local existing = Workspace:FindFirstChild(CNames.Root)
	if existing then
		existing:Destroy()
	end
	local top = Instance.new("Folder")
	top.Name = CNames.Root
	local root = Instance.new("Folder")
	root.Name = "Ato1"
	root.Parent = top

	local doorRoom: { [string]: string } = {}
	for _, d in Layout.Doors do
		doorRoom[d.rect] = d.room
	end
	local rects = Layout.Rects
	local byId: { [string]: Greybox.Rect } = {}
	for _, r in rects do
		byId[r.id] = r
	end

	local built: Built = {
		root = root,
		doors = {},
		volumes = {},
		objectives = {},
		spawns = {},
		spawnLocations = {},
		beds = {},
		crates = {},
		itemPoints = {},
		zombiePoints = {},
		markers = {},
		variants = {},
		spots = {},
		grade = nil :: any,
		rolling = nil :: any,
		gate = nil :: any,
		areas = {},
	}

	-- Floors, lights and volumes.
	for _, r in rects do
		local parent = folderFor(root, r, doorRoom)
		local cx, cz, w, d = rectCenter(r)
		-- Cycle 4 item 8: a real school at night, not mint debug blocks.
		local look = Look.floor(r)
		local floor = part(
			"Chao_" .. r.id,
			Vector3.new(w, 1, d),
			CFrame.new(world(cx, cz, -0.5)),
			look.color,
			parent
		)
		floor.Material = Act1Decor.material(look.material, Enum.Material.SmoothPlastic)
		if r.kind ~= "descanso" and r.kind ~= "porta" then
			CollectionService:AddTag(floor, DNames.Tags.BuildPad)
		end
		-- Lights come from Act1Dressing / Act1Decor (night plan).
		local vol = part(
			"Volume_" .. r.id,
			Vector3.new(w, 12, d),
			CFrame.new(world(cx, cz, 6)),
			GREEN,
			parent
		)
		ghost(vol)
		built.volumes[r.id] = vol
	end

	-- Ceilings over indoor rectangles, flush with the wall tops. They do not
	-- cast shadows (lighting stays as before) and they stop the camera from
	-- rising above the walls (Zoom occlusion in campaign, see init.server).
	for _, r in rects do
		if Greybox.roofed(r.kind) then
			local parent = folderFor(root, r, doorRoom)
			local cx, cz, w, d = rectCenter(r)
			local ceiling = part(
				"Teto_" .. r.id,
				Vector3.new(w, 1, d),
				CFrame.new(world(cx, cz, WALL_H + 0.5)),
				Look.ceiling(r),
				parent
			)
			ceiling.Material = Enum.Material.SmoothPlastic
			ceiling.CastShadow = false
			ceiling.CanTouch = false
			-- Cycle 5 item 9: a dark cap just above, 1.5 studs wider on each
			-- side, closes the strips between neighbouring rooms' walls where
			-- the night sky showed (above the art room).
			local cap = part(
				"Telhado_" .. r.id,
				Vector3.new(w + 3, 0.6, d + 3),
				CFrame.new(world(cx, cz, WALL_H + 1.35)),
				Color3.fromRGB(30, 30, 34),
				parent
			)
			cap.CastShadow = false
			cap.CanCollide = false
			cap.CanQuery = false
			cap.CanTouch = false
		end
	end
	-- Courtyard path lights (chapter 3 was nearly black away from the lamps):
	-- low soft bollards along the ways to the janitor's room and generator.
	for _, xz in Layout.PathLights do
		local post = part(
			"LuzCaminho",
			Vector3.new(0.6, 1.4, 0.6),
			CFrame.new(world(xz[1], xz[2], 0.7)),
			Color3.fromRGB(70, 72, 76),
			folderFor(
				root,
				{ id = "", x0 = 0, z0 = 0, x1 = 0, z1 = 0, kind = "patio", chapter = 3 },
				doorRoom
			)
		)
		post.CanCollide = false
		post.CanQuery = false
		local lamp = Instance.new("PointLight")
		lamp.Range = 18
		lamp.Brightness = 0.7
		lamp.Color = Color3.fromRGB(255, 205, 140)
		lamp.Shadows = false
		lamp.Parent = post
	end

	-- Walls: every edge that does not touch another rectangle.
	for _, seg in Greybox.walls(rects) do
		local r = byId[seg.rect]
		local parent = folderFor(root, r, doorRoom)
		local a = seg.a - (if seg.startCorner then 0.5 else 0)
		local b = seg.b + (if seg.endCorner then 0.5 else 0)
		local mid = (a + b) / 2
		local len = b - a
		local cf, size
		if seg.axis == "x" then
			cf = CFrame.new(world(mid, seg.fixed, WALL_H / 2))
			size = Vector3.new(len, WALL_H, 1)
		else
			cf = CFrame.new(world(seg.fixed, mid, WALL_H / 2))
			size = Vector3.new(1, WALL_H, len)
		end
		local wl = Look.wall(r)
		local wall = part("Parede", size, cf, wl.color, parent)
		wall.Material = Act1Decor.material(wl.material, Enum.Material.SmoothPlastic)
		if r.kind == "saida" then
			-- Cycle 4 item 9: the exit is outdoors; its walls stay as
			-- invisible collision and Act1Decor draws a school fence there.
			wall.Transparency = 1
			wall.CastShadow = false
		end
		-- Painted lower band (indoor rooms), slightly thicker than the wall.
		if wl.band then
			local bandSize = if seg.axis == "x"
				then Vector3.new(len, 3.5, 1.3)
				else Vector3.new(1.3, 3.5, len)
			local bandCf = if seg.axis == "x"
				then CFrame.new(world(mid, seg.fixed, 1.75))
				else CFrame.new(world(seg.fixed, mid, 1.75))
			local band = part("Faixa", bandSize, bandCf, wl.band, parent)
			band.CanQuery = false
			band.CanTouch = false
		end
		-- Cycle 6 item 1c: thick invisible backing behind spawn-alcove and
		-- climax-room walls, so a pushed body cannot leave the room.
		local back = CatchGeometry.backing(seg, r, rects)
		if back then
			local hidden = part(
				"ParedeSeguranca",
				Vector3.new(back.x1 - back.x0, WALL_H, back.z1 - back.z0),
				CFrame.new(world((back.x0 + back.x1) / 2, (back.z0 + back.z1) / 2, WALL_H / 2)),
				wl.color,
				parent
			)
			hidden.Transparency = 1
			hidden.CastShadow = false
			hidden.CanQuery = false
			hidden.CanTouch = false
		end
	end

	-- Cycle 6 item 1c: an invisible collidable catch floor under the whole act.
	do
		local b = CatchGeometry.bounds(rects)
		local catch = part(
			"ChaoSeguranca",
			Vector3.new(b.x1 - b.x0, CatchGeometry.Thick, b.z1 - b.z0),
			CFrame.new(
				world(
					(b.x0 + b.x1) / 2,
					(b.z0 + b.z1) / 2,
					CatchGeometry.TopY - CatchGeometry.Thick / 2
				)
			),
			Color3.fromRGB(40, 40, 40),
			root
		)
		catch.Transparency = 1
		catch.CastShadow = false
		catch.CanQuery = false
		catch.CanTouch = false
	end

	-- Rest rooms: volume tags, spawns, beds.
	for _, room in Layout.RestRooms do
		local vol = built.volumes[room.room]
		tag(vol, CNames.Tags.RestRoom, { Capitulo = room.chapter, Final = false })
		vol:SetAttribute("Sala", room.room)
		local spawns = {}
		for index, s in Layout.Spawns[room.room] or {} do
			local pos = world(s[1], s[2], 3)
			local cf = CFrame.lookAt(pos, pos + Vector3.xAxis)
			table.insert(spawns, cf)
			local mark = part(
				"Spawn" .. index,
				Vector3.new(2, 0.2, 2),
				CFrame.new(world(s[1], s[2], 0.1)),
				GREEN,
				vol.Parent :: Instance
			)
			ghost(mark)
			tag(mark, CNames.Tags.RestSpawn, { Sala = room.room })
		end
		built.spawns[room.room] = spawns
		-- Without a SpawnLocation the engine drops a new character at the world
		-- origin after CharacterAdded (cycle 1 defect). This one keeps the
		-- engine's own placement inside the rest room.
		local list: { { number } } = Layout.Spawns[room.room] or {}
		local first = list[1]
		if first then
			local sl = Instance.new("SpawnLocation")
			sl.Name = "SpawnMotor"
			sl.Anchored = true
			sl.Size = Vector3.new(4, 0.2, 4)
			sl.CFrame = CFrame.new(world(first[1], first[2], 0.1))
			sl.Neutral = true
			sl.Duration = 0
			sl.Enabled = false
			sl.Transparency = 1
			sl.CanCollide = false
			sl.CanQuery = false
			sl.CanTouch = false
			sl.CastShadow = false
			local decal = sl:FindFirstChildOfClass("Decal")
			if decal then
				decal:Destroy()
			end
			sl.Parent = vol.Parent
			built.spawnLocations[room.room] = sl
		end
		local beds = {}
		for index, b in Layout.Beds[room.room] or {} do
			local bed = part(
				"Caminha" .. index,
				Vector3.new(3.4, 1.2, 4),
				CFrame.new(world(b[1], b[2], 0.6)),
				Look.bag(index),
				vol.Parent :: Instance
			)
			bed.Material = Act1Decor.material("Fabric", Enum.Material.SmoothPlastic)
			bed.Size = Vector3.new(3.4, 0.7, 4)
			bed.CFrame = CFrame.new(world(b[1], b[2], 0.35))
			bed.CanCollide = false
			local pillow = part(
				"Travesseiro",
				Vector3.new(2.6, 0.5, 1.1),
				CFrame.new(world(b[1], b[2] - 1.3, 0.9)),
				Color3.fromRGB(235, 232, 222),
				vol.Parent :: Instance
			)
			pillow.CanCollide = false
			pillow.CanQuery = false
			tag(bed, CNames.Tags.Bed, { Sala = room.room, Index = index })
			table.insert(beds, bed)
		end
		built.beds[room.room] = beds
	end

	-- Rest room doors: a 6 x 8 door, a lintel, and a zombie-only barrier.
	for _, d in Layout.Doors do
		local r = byId[d.rect]
		local parent = folderFor(root, r, doorRoom)
		local cf, size = doorFrame(r, DOOR_H, DOOR_H / 2)
		local door = part("PortaDescanso_" .. d.id, size, cf, Color3.fromRGB(214, 168, 60), parent)
		door.Material = Act1Decor.material("WoodPlanks", Enum.Material.SmoothPlastic)
		tag(
			door,
			CNames.Tags.RestDoor,
			{ Capitulo = d.chapter, Lado = d.side, Sala = d.room, PortaId = d.id }
		)
		local lcf, lsize = doorFrame(r, WALL_H - DOOR_H, DOOR_H + (WALL_H - DOOR_H) / 2)
		part(
			"Verga",
			Vector3.new(math.max(lsize.X, 2), lsize.Y, math.max(lsize.Z, 2)),
			lcf,
			Look.wall(r).color,
			parent
		)
		local bcf, bsize = doorFrame(r, WALL_H, WALL_H / 2)
		local barrier = part(
			"BarreiraZumbi",
			Vector3.new(math.max(bsize.X, 2), bsize.Y, math.max(bsize.Z, 2)),
			bcf,
			RED,
			parent
		)
		ghost(barrier)
		barrier.CanCollide = true
		barrier.CollisionGroup = CollisionGroups.Door
		built.doors[d.id] = {
			id = d.id,
			room = d.room,
			side = d.side,
			chapter = d.chapter,
			door = door,
			barrier = barrier,
		}
	end

	-- Exit zone.
	local exitVol = built.volumes[Layout.ExitZone]
	tag(exitVol, CNames.Tags.ExitZone, { Ato = 1 })

	-- Markers along each chapter route.
	for c = 1, Layout.Chapters do
		local parent = folderFor(
			root,
			{ id = "", x0 = 0, z0 = 0, x1 = 0, z1 = 0, kind = "corredor", chapter = c },
			doorRoom
		)
		for _, m in Greybox.markers(Layout.Routes[c], Layout.MarkerSpacing) do
			local mark =
				part("Marco", Vector3.new(1, 1, 1), CFrame.new(world(m.x, m.z, 0.5)), BLUE, parent)
			ghost(mark)
			tag(mark, CNames.Tags.Marker, { Capitulo = c, Distancia = m.distance })
			table.insert(built.markers, mark)
		end
		built.areas[c] = Greybox.area(rects, c)
		parent:SetAttribute(CNames.Attr.Area, built.areas[c])
	end

	-- Zombie and item points.
	for _, pnt in Layout.ZombiePoints do
		local parent = root:FindFirstChild("Cap" .. pnt.chapter) :: Instance
		local mark = part(
			"PontoZumbi",
			Vector3.new(2, 0.2, 2),
			CFrame.new(world(pnt.x, pnt.z, 0.1)),
			RED,
			parent
		)
		ghost(mark)
		tag(
			mark,
			CNames.Tags.ZombiePoint,
			{ Capitulo = pnt.chapter, Tipo = pnt.kind, Entrada = pnt.entrance }
		)
		-- Room id, so spawns can skip rooms a variant has locked (SpawnReach).
		mark:SetAttribute("Sala", SpawnReach.roomAt(Greybox, Layout, pnt.x, pnt.z))
		table.insert(built.zombiePoints, mark)
	end
	for _, pnt in Layout.ItemPoints do
		local parent = root:FindFirstChild("Cap" .. pnt.chapter) :: Instance
		local mark = part(
			"PontoItem",
			Vector3.new(1.5, 0.2, 1.5),
			CFrame.new(world(pnt.x, pnt.z, 0.1)),
			YELLOW,
			parent
		)
		ghost(mark)
		tag(mark, CNames.Tags.ItemPoint, { Capitulo = pnt.chapter, Categoria = pnt.kind })
		table.insert(built.itemPoints, mark)
	end

	-- Objectives.
	for _, o in Layout.Objectives do
		local parent = root:FindFirstChild("Cap" .. o.chapter) :: Instance
		local obj: BasePart
		if o.zone then
			local zr = byId[o.zone]
			local cx, cz, w, d = rectCenter(zr)
			obj = part(
				"Objetivo_" .. o.id,
				Vector3.new(w - 1, 12, d - 1),
				CFrame.new(world(cx, cz, 6)),
				YELLOW,
				parent
			)
			ghost(obj)
		elseif o.tipo == "coletar" then
			-- Invisible anchor for the tag; the real things are the spot parts.
			obj = part(
				"Objetivo_" .. o.id,
				Vector3.new(1, 1, 1),
				CFrame.new(world(o.x, o.z, 0.5)),
				YELLOW,
				parent
			)
			ghost(obj)
			local list = {}
			for i, sp in (Layout.Spots :: any)[o.spots or ""] or {} do
				local thing = part(
					o.id .. "_" .. i,
					if o.id == "chave"
						then Vector3.new(1.1, 0.25, 0.5)
						else Vector3.new(0.5, 0.9, 0.5),
					CFrame.new(world(sp.x, sp.z, 2.6)),
					if o.id == "chave"
						then Color3.fromRGB(230, 190, 70)
						else Color3.fromRGB(70, 140, 230),
					parent
				)
				thing.CanCollide = false
				thing:SetAttribute("Sala", sp.room)
				thing:SetAttribute("Spot", i)
				thing:SetAttribute("Coletar", o.id)
				-- Small table under it so it is at hand height.
				local stand = part(
					"Mesinha_" .. o.id .. "_" .. i,
					Vector3.new(2.4, 2, 2.4),
					CFrame.new(world(sp.x, sp.z, 1)),
					Color3.fromRGB(120, 96, 70),
					parent
				)
				stand:SetAttribute("Coletar", o.id)
				ThingLooks.apply(thing, o.spots or "")
				local pp = prompt(thing, "Pegar", "PromptTake", o.objectText, 0.4)
				pp.Enabled = false
				table.insert(list, thing)
			end
			built.spots[o.spots or ""] = list
		elseif o.tipo == "pegar" and o.spots then
			-- Carried thing that starts at one of its spots (moved at chapter start).
			obj = part(
				"Objetivo_" .. o.id,
				Vector3.new(1.2, 1.6, 0.8),
				CFrame.new(world(o.x, o.z, 0.8)),
				Color3.fromRGB(200, 40, 40),
				parent
			)
			obj.CanCollide = false
			ThingLooks.apply(obj, o.id)
			obj:SetAttribute("Home", obj.CFrame)
			prompt(obj, "Pegar", "PromptTake", o.objectText, 0.5)
		elseif o.tipo == "pegar" then
			part(
				"Pedestal_" .. o.id,
				Vector3.new(3, 3, 3),
				CFrame.new(world(o.x, o.z, 1.5)),
				WHITE,
				parent
			)
			obj = part(
				"Objetivo_" .. o.id,
				Vector3.new(1.2, 1.2, 2.4),
				CFrame.new(world(o.x, o.z, 3.7)),
				YELLOW,
				parent
			)
			obj.CanCollide = false
			ThingLooks.apply(obj, o.id)
			obj:SetAttribute("Home", obj.CFrame)
			prompt(obj, "Pegar", "PromptTake", o.objectText, 0.3)
			if o.id == "lanterna" then
				local light = Instance.new("SpotLight")
				light.Name = "Feixe"
				light.Range = 40
				light.Angle = 50
				light.Brightness = 3
				light.Face = Enum.NormalId.Front
				light.Enabled = false
				light.Parent = obj
			end
		else
			local size = if o.id == "gerador"
				then Vector3.new(6, 5, 4)
				elseif o.id == "radio" then Vector3.new(2, 1.4, 1.2)
				elseif o.id == "painel" then Vector3.new(2, 2.6, 0.5)
				elseif o.id == "abastecer" then Vector3.new(0.9, 0.9, 0.9)
				else Vector3.new(1.2, 2, 1.2)
			local y = if o.id == "radio"
				then 3.7
				elseif o.id == "botao" then 4
				elseif o.id == "painel" then 4
				elseif o.id == "abastecer" then 2.2
				else size.Y / 2
			if o.id == "radio" then
				part(
					"Mesa",
					Vector3.new(6, 3, 3),
					CFrame.new(world(o.x, o.z, 1.5)),
					Color3.fromRGB(150, 110, 70),
					parent
				)
			end
			obj = part("Objetivo_" .. o.id, size, CFrame.new(world(o.x, o.z, y)), YELLOW, parent)
			-- Cycle 5 item 6: a real thing (generator machine with one small
			-- light, button on a panel, radio with antenna...), no Neon block.
			ThingLooks.apply(obj, o.id)
			if o.id == "radio" or o.id == "gerador" then
				-- Their fronts face into the room (+Z there).
				obj.CFrame = obj.CFrame * CFrame.Angles(0, math.pi, 0)
			end
			prompt(obj, "Usar", "PromptUse", o.objectText, 2)
		end
		tag(obj, CNames.Tags.Objective, { ObjetivoId = o.id, Capitulo = o.chapter, Tipo = o.tipo })
		built.objectives[o.id] = obj
	end

	-- Cycle 5 item 5: corridor A grade (power out), opened by the panel.
	do
		local g = Layout.Grade
		local width = g.z1 - g.z0
		local grade = part(
			"GradeCorredor",
			Vector3.new(0.6, WALL_H, width),
			CFrame.new(world(g.x, (g.z0 + g.z1) / 2, WALL_H / 2)),
			Color3.fromRGB(110, 112, 118),
			root:FindFirstChild("Cap1") :: Instance
		)
		grade.Material = Enum.Material.DiamondPlate
		grade:SetAttribute("Closed", grade.CFrame)
		-- Bars so it reads as a grade, not a wall.
		for i = 1, 7 do
			local bar = part(
				"Barra",
				Vector3.new(0.8, WALL_H, 0.3),
				grade.CFrame * CFrame.new(-0.4, 0, -width / 2 + i * width / 8),
				Color3.fromRGB(80, 82, 88),
				grade
			)
			bar.CanCollide = false
			bar.CanQuery = false
		end
		built.grade = grade
	end

	-- Cantina rolling door and the courtyard back gate.
	do
		local r = byId.PEnrolar
		local cf, size = doorFrame(r, WALL_H, WALL_H / 2)
		local rolling = part(
			"PortaEnrolar",
			size,
			cf,
			Color3.fromRGB(170, 160, 120),
			root:FindFirstChild("Cap2") :: Instance
		)
		rolling.Material = Enum.Material.CorrodedMetal
		rolling:SetAttribute("Closed", cf)
		built.rolling = rolling
		local g = byId.PPortao
		local gcf, gsize = doorFrame(g, WALL_H, WALL_H / 2)
		local gate =
			part("PortaoFundos", gsize, gcf, YELLOW, root:FindFirstChild("Cap3") :: Instance)
		gate.Material = Enum.Material.DiamondPlate
		gate:SetAttribute("Closed", gcf)
		built.gate = gate
		-- Front gate: locked scenery on the courtyard's north wall.
		part(
			"PortaoFrente",
			Vector3.new(16, 12, 1.4),
			CFrame.new(world(680, -50, 6)),
			Color3.fromRGB(110, 90, 40),
			root:FindFirstChild("Cap3") :: Instance
		)
	end

	-- Chests (PieceCrate + CratePrompt, hooked by BuildService).
	for _, c in Layout.Crates do
		local parent = root:FindFirstChild("Cap" .. c.chapter) :: Instance
		local box = part(
			"Bau",
			Vector3.new(4, 3, 4),
			CFrame.new(world(c.x, c.z, 1.5)),
			Color3.fromRGB(150, 100, 55),
			parent
		)
		box.Material = Enum.Material.WoodPlanks
		box:SetAttribute("BaseColor", box.Color)
		if c.fixed then
			box:SetAttribute("FixedMaterial", c.fixed)
			if c.fixed == "Wood" then
				ThingLooks.apply(box, "Madeira")
			end
		end
		if c.amount then
			box:SetAttribute("Pieces", c.amount)
		end
		if c.group then
			box:SetAttribute("GroupChest", true)
		end
		box:SetAttribute("Capitulo", c.chapter)
		local pp = prompt(box, "CratePrompt", "PromptChest", if c.fixed then "Wood" else nil, 0.2)
		pp.MaxActivationDistance = 10
		CollectionService:AddTag(box, DNames.Tags.Crate)
		table.insert(built.crates, box)
	end

	-- Shop desks (rest rooms 1 and 2 only).
	for _, s in Layout.Shops do
		local r = Greybox.find(rects, s.x, s.z) :: Greybox.Rect
		local desk = part(
			"BalcaoLoja",
			Vector3.new(3, 3, 6),
			CFrame.new(world(s.x, s.z, 1.5)),
			Color3.fromRGB(196, 30, 58),
			folderFor(root, r, doorRoom)
		)
		CollectionService:AddTag(desk, DNames.Tags.Shop)
	end

	-- Fixed courtyard cover (not tagged Cover: zombies cannot break it).
	for _, c in Layout.Cover do
		local cover = part(
			c.name,
			Vector3.new(c.sx, c.sy, c.sz),
			CFrame.new(world(c.x, c.z, c.sy / 2)),
			Color3.fromRGB(110, 90, 70),
			root:FindFirstChild("Cap3") :: Instance
		)
		cover.Material = if c.name == "Canteiro"
			then Enum.Material.Brick
			else Enum.Material.WoodPlanks
	end

	-- Variants: option 2 locks the bathroom (players only) or tips the library tables.
	for _, v in Layout.Variants do
		local f = Instance.new("Folder")
		f.Name = "Variante_" .. v.id
		f.Parent = root:FindFirstChild("Cap" .. v.chapter)
		tag(f, CNames.Tags.Variant, { Capitulo = v.chapter, Opcoes = v.options, VarianteId = v.id })
		local option = Instance.new("Folder")
		option.Name = "Opcao2"
		option.Parent = f
		local r = byId[v.rect]
		local cf, size = doorFrame(
			r,
			if v.lockKind == "tables" then 3 else DOOR_H,
			if v.lockKind == "tables" then 1.5 else DOOR_H / 2
		)
		local lock = part(
			if v.lockKind == "tables" then "MesasViradas" else "PortaTrancada",
			size,
			cf,
			Color3.fromRGB(120, 80, 50),
			option
		)
		if v.lockKind == "boundary" then
			-- Players cannot pass; zombies still walk through (no stuck spawns inside).
			lock.CollisionGroup = CollisionGroups.Boundary
		end
		lock:SetAttribute("Solid", true)
		built.variants[v.id] = f
	end

	-- Light dressing that never blocks the path.
	local camp = root:FindFirstChild("Descanso0") :: Instance
	for i = 0, 5 do
		local bag = part(
			"SacoDeDormir",
			Vector3.new(6, 0.6, 3),
			CFrame.new(world(6 + (i % 2) * 8, -14 + math.floor(i / 2) * 4.5, 0.3)),
			Look.bag(i + 1),
			camp
		)
		bag.Material = Act1Decor.material("Fabric", Enum.Material.SmoothPlastic)
		bag.CanCollide = false
	end
	part(
		"Telao",
		Vector3.new(0.6, 8, 20),
		CFrame.new(world(0.8, 0, 6)),
		Color3.fromRGB(30, 30, 36),
		camp
	)
	part(
		"MesaProfessora",
		Vector3.new(4, 3, 8),
		CFrame.new(world(36, 12, 1.5)),
		Color3.fromRGB(150, 110, 70),
		camp
	)
	local cantina = root:FindFirstChild("Cap2") :: Instance
	for i = 0, 3 do
		for _, z in { -14, 14 } do
			part(
				"MesaCantina",
				Vector3.new(8, 3, 4),
				CFrame.new(world(406 + i * 14, z, 1.5)),
				Color3.fromRGB(170, 140, 100),
				cantina
			).Material =
				Act1Decor.material("WoodPlanks", Enum.Material.SmoothPlastic)
		end
	end
	for i = 0, 3 do
		part(
			"Estante",
			Vector3.new(8, 8, 2),
			CFrame.new(world(306 + i * 10, -38.5, 4)),
			Color3.fromRGB(120, 80, 50),
			cantina
		)
	end
	local gap = part(
		"VaoPorta",
		Vector3.new(1, 0.1, 11),
		CFrame.new(world(200, 0, 0.05)),
		YELLOW,
		root:FindFirstChild("Cap1") :: Instance
	)
	gap.CanCollide = false
	gap.CanQuery = false

	-- Night look, props and lights (cycle 4 item 8).
	local decor = Act1Decor.build(root)
	print(
		string.format(
			"[Ato1] cenario: %d pecas, %d luzes (%d com sombra)",
			decor.parts,
			decor.lights,
			decor.shadows
		)
	)

	top.Parent = Workspace
	return built
end

-- DebugMapa: show zombie points in red and markers in blue.
function Act1Builder.setDebug(built: Built, on: boolean)
	for _, p in built.zombiePoints do
		p.Transparency = if on then 0.2 else 1
	end
	for _, p in built.markers do
		p.Transparency = if on then 0.2 else 1
	end
end

return Act1Builder
