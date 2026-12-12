--!strict
--[[
	Ground-floor school, Leopoldina-inspired colors, not a measured copy
	and not official branding. Anchored parts. A 5-stud dummy stays in the lobby.
	Built under a detached folder, then parented once.
]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local CollisionGroups = require(script.Parent.Parent.Defense.CollisionGroups)

local Colors = Config.Colors

local FLOOR = 0.5
local WALL_H = 14
local DOOR_H = 8
local THICK = 1

local SchoolBuilder = {}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	opts: {
		material: Enum.Material?,
		transparency: number?,
		canCollide: boolean?,
		canQuery: boolean?,
	}?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Locked = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = if opts and opts.material then opts.material else Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = true
	if opts and opts.transparency ~= nil then
		p.Transparency = opts.transparency
	end
	if opts and opts.canCollide ~= nil then
		p.CanCollide = opts.canCollide
	end
	if opts and opts.canQuery ~= nil then
		p.CanQuery = opts.canQuery
	end
	p.Parent = parent
	return p
end

local function tag(inst: Instance, name: string)
	CollectionService:AddTag(inst, name)
end

local function lamp(parent: Instance, name: string, position: Vector3)
	local pole = part(
		parent,
		name,
		Vector3.new(7, 0.6, 0.6),
		CFrame.new(position + Vector3.new(0, FLOOR + 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Colors.SchoolBlack,
		{ material = Enum.Material.Metal }
	)
	pole.Shape = Enum.PartType.Cylinder
	local bulb = part(
		parent,
		name .. "Bulb",
		Vector3.new(1.2, 1.2, 1.2),
		CFrame.new(position + Vector3.new(0, FLOOR + 7.2, 0)),
		Colors.Lamp
	)
	bulb.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = Colors.Lamp
	light.Brightness = 0.35
	light.Range = 18
	light.Shadows = false
	light.Parent = bulb
end

local function roomLight(parent: Instance, name: string, position: Vector3)
	local host = part(
		parent,
		name,
		Vector3.new(0.4, 0.2, 0.4),
		CFrame.new(position),
		Colors.Lamp,
		{ canCollide = false, canQuery = false }
	)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 170)
	light.Brightness = 0.3
	light.Range = 16
	light.Shadows = false
	light.Parent = host
end

local function billboard(host: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(0.12, 0.04)
	gui.StudsOffset = Vector3.new(0, 2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 70
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Colors.SchoolBlack
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Colors.SchoolWhite
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = text
	label.AutoLocalize = false
	label.Parent = gui
end

local function marker(parent: Instance, name: string, text: string, position: Vector3): Part
	local p =
		part(parent, name, Vector3.new(0.4, 0.4, 0.4), CFrame.new(position), Colors.SchoolRed, {
			canCollide = false,
			canQuery = false,
		})
	billboard(p, text)
	return p
end

type Gap = { number }

local function segments(a: number, b: number, gaps: { Gap }): { { number } }
	local cuts = table.clone(gaps)
	table.sort(cuts, function(u, v)
		return u[1] < v[1]
	end)
	local out = {}
	local cursor = a
	for _, cut in cuts do
		local g0 = cut[1]
		local g1 = cut[2]
		if g0 > cursor + 0.25 then
			table.insert(out, { cursor, g0 })
		end
		cursor = math.max(cursor, g1)
	end
	if b > cursor + 0.25 then
		table.insert(out, { cursor, b })
	end
	return out
end

local function header(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3)
	if size.X < 0.25 or size.Y < 0.25 or size.Z < 0.25 then
		return
	end
	part(parent, name, size, cframe, color)
end

-- Wall running along Z (constant X). Gaps are {z0, z1} openings from the floor up to DOOR_H.
local function wallX(
	parent: Instance,
	name: string,
	x: number,
	z0: number,
	z1: number,
	gaps: { Gap },
	color: Color3
)
	local y = FLOOR - 0.1 + WALL_H / 2
	for index, seg in segments(z0, z1, gaps) do
		local length = seg[2] - seg[1]
		part(
			parent,
			name .. "_" .. index,
			Vector3.new(THICK, WALL_H, length),
			CFrame.new(x, y, (seg[1] + seg[2]) / 2),
			color
		)
	end
	for index, gap in gaps do
		local width = gap[2] - gap[1]
		local top = WALL_H - DOOR_H
		if width > 0.25 and top > 0.25 then
			header(
				parent,
				name .. "_Head" .. index,
				Vector3.new(THICK, top, width),
				CFrame.new(x, FLOOR + DOOR_H + top / 2, (gap[1] + gap[2]) / 2),
				color
			)
		end
	end
end

local function wallZ(
	parent: Instance,
	name: string,
	z: number,
	x0: number,
	x1: number,
	gaps: { Gap },
	color: Color3
)
	local y = FLOOR - 0.1 + WALL_H / 2
	for index, seg in segments(x0, x1, gaps) do
		local length = seg[2] - seg[1]
		part(
			parent,
			name .. "_" .. index,
			Vector3.new(length, WALL_H, THICK),
			CFrame.new((seg[1] + seg[2]) / 2, y, z),
			color
		)
	end
	for index, gap in gaps do
		local width = gap[2] - gap[1]
		local top = WALL_H - DOOR_H
		if width > 0.25 and top > 0.25 then
			header(
				parent,
				name .. "_Head" .. index,
				Vector3.new(width, top, THICK),
				CFrame.new((gap[1] + gap[2]) / 2, FLOOR + DOOR_H + top / 2, z),
				color
			)
		end
	end
end

local function snapPoint(parent: Instance, name: string, cframe: CFrame, kind: string)
	local p = part(parent, name, Vector3.new(0.4, 0.4, 0.4), cframe, Colors.SchoolRed, {
		canCollide = false,
		canQuery = false,
		transparency = 1,
	})
	p.Anchored = true
	p:SetAttribute("SnapKind", kind)
	tag(p, Names.Tags.Snap)
end

local function breachWindow(parent: Instance, name: string, cframe: CFrame, size: Vector3)
	local glass = part(parent, name, size, cframe, Colors.Glass, { material = Enum.Material.Glass })
	glass:SetAttribute("CoverHealth", 80)
	glass:SetAttribute("MaxCoverHealth", 80)
	glass:SetAttribute("CoverKind", "Window")
	tag(glass, Names.Tags.Cover)
end

local function crate(parent: Instance, name: string, position: Vector3)
	local box = part(
		parent,
		name,
		Vector3.new(3, 3, 3),
		CFrame.new(position + Vector3.new(0, FLOOR + 1.5, 0)),
		Colors.SchoolRed
	)
	box:SetAttribute("Pieces", 4)
	box:SetAttribute("Opened", false)
	tag(box, Names.Tags.Crate)
	local light = Instance.new("PointLight")
	light.Color = Colors.MissionGlow
	light.Brightness = 0.25
	light.Range = 8
	light.Shadows = false
	light.Parent = box
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CratePrompt"
	prompt.ActionText = "Pieces"
	prompt.ObjectText = "+4"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.ClickablePrompt = false
	prompt.Parent = box
	billboard(box, "+4")
end

local function applyNight()
	Lighting.ClockTime = 20.5
	Lighting.Brightness = 1.1
	Lighting.Ambient = Color3.fromRGB(90, 98, 122)
	Lighting.OutdoorAmbient = Color3.fromRGB(72, 80, 112)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.25
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000
	local existing = Lighting:FindFirstChild("SchoolGrade")
	local grade = if existing and existing:IsA("ColorCorrectionEffect")
		then existing
		else Instance.new("ColorCorrectionEffect")
	grade.Name = "SchoolGrade"
	grade.Brightness = 0.03
	grade.Contrast = 0.08
	grade.Saturation = -0.04
	grade.TintColor = Color3.fromRGB(255, 236, 214)
	grade.Parent = Lighting
end

local function buildDummy(parent: Instance)
	local model = Instance.new("Model")
	model.Name = Names.Dummy
	local function limb(name: string, size: Vector3, cf: CFrame, color: Color3)
		local p = part(model, name, size, cf, color, { canCollide = false, canQuery = false })
		return p
	end
	local base = Vector3.new(-10, FLOOR, 8)
	limb(
		"Legs",
		Vector3.new(1.6, 2.4, 0.8),
		CFrame.new(base + Vector3.new(0, 1.2, 0)),
		Colors.SchoolBlack
	)
	limb(
		"Torso",
		Vector3.new(2, 1.6, 1),
		CFrame.new(base + Vector3.new(0, 3.2, 0)),
		Colors.SchoolRed
	)
	limb(
		"Head",
		Vector3.new(1.2, 1, 1.2),
		CFrame.new(base + Vector3.new(0, 4.5, 0)),
		Colors.ZombieSkin
	)
	model.Parent = parent
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		billboard(head, "5 studs")
	end
end

function SchoolBuilder.build()
	applyNight()
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		-- Position in the place file does not move the part: Studio keeps CFrame.
		-- A slab left at the origin fills the yard and blocks every wall.
		baseplate.Anchored = true
		baseplate.Locked = true
		baseplate.Size = Vector3.new(512, 20, 512)
		baseplate.CFrame = CFrame.new(0, -10, 0)
		baseplate.Color = Color3.fromRGB(18, 20, 26)
	end

	local old = Workspace:FindFirstChild(Names.School)
	if old then
		old:Destroy()
	end
	local cover = Workspace:FindFirstChild(Names.Cover)
	if cover then
		cover:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = Names.School

	local x0, x1 = -48, 48
	local z0, z1 = -40, 16
	local fenceX0, fenceX1 = -70, 70
	local fenceZ0, fenceZ1 = -58, 76

	part(
		root,
		"Ground",
		Vector3.new(fenceX1 - fenceX0, 1, fenceZ1 - fenceZ0),
		CFrame.new(0, 0, (fenceZ0 + fenceZ1) / 2),
		Colors.NightGround,
		{ material = Enum.Material.Concrete }
	)

	local white = Colors.SchoolWhite
	local red = Colors.SchoolRed

	-- Shell. Door gaps are 6 or 8 studs wide and 8 tall, above a 5-stud character.
	wallZ(root, "WallSouth", z1, x0, x1, { { -4, 4 } }, white)
	wallZ(root, "WallNorth", z0, x0, x1, { { -4, 4 } }, white)
	wallX(root, "WallWest", x0, z0, z1, { { -24, -18 } }, white)
	wallX(root, "WallEast", x1, z0, z1, { { -24, -18 } }, white)

	-- Halls and rooms.
	wallX(root, "WestHallOuter", -22, z0, z1, { { 6, 12 }, { -28, -22 } }, white)
	wallX(root, "WestHallInner", -14, z0, z1, { { 6, 12 }, { -28, -22 } }, white)
	wallX(root, "EastHallInner", 14, z0, z1, { { 6, 12 }, { -28, -22 } }, white)
	wallX(root, "EastHallOuter", 22, z0, z1, { { 6, 12 }, { -28, -22 } }, white)
	wallZ(root, "LobbyBack", 2, -14, 14, { { -3, 3 } }, white)
	wallZ(root, "CafeFront", -12, -14, 14, { { -4, 4 } }, white)
	wallZ(root, "ClassSplitWest", 2, -48, -22, {}, white)
	wallZ(root, "ClassSplitEast", 2, 22, 48, {}, white)

	-- Red band sticks out 0.15 so it does not share a face with the wall.
	part(root, "RedBandSouth", Vector3.new(90, 1.5, 0.4), CFrame.new(0, FLOOR + 8, z1 + 0.7), red)
	part(root, "RedBandNorth", Vector3.new(90, 1.5, 0.4), CFrame.new(0, FLOOR + 8, z0 - 0.7), red)
	part(
		root,
		"BlackTrimSouth",
		Vector3.new(96, 1.2, 0.4),
		CFrame.new(0, FLOOR + 0.8, z1 + 0.55),
		Colors.SchoolBlack
	)

	-- Decorative tower, not a second floor.
	part(root, "Tower", Vector3.new(8, 26, 8), CFrame.new(-56, FLOOR + 13, 22), red)

	-- Roof sits 0.05 into the wall tops so the seam does not flicker.
	part(
		root,
		"Roof",
		Vector3.new(x1 - x0 + 2, 1, z1 - z0 + 2),
		CFrame.new(0, FLOOR + WALL_H + 0.45, (z0 + z1) / 2),
		Colors.SchoolWhite
	)

	-- Fence, 10 studs so a default jump does not leave the yard.
	local fenceH = 10
	local fy = FLOOR + fenceH / 2
	local function fenceRun(name: string, size: Vector3, cf: CFrame)
		part(root, name, size, cf, white)
		local rail = part(
			root,
			name .. "Rail",
			Vector3.new(size.X, 0.4, size.Z),
			cf * CFrame.new(0, fenceH / 2 + 0.15, 0),
			red
		)
		rail.Size = Vector3.new(math.max(0.4, size.X - 0.2), 0.35, math.max(0.4, size.Z - 0.2))
	end
	-- South fence with a front-gate gap, filled by a player-only boundary.
	fenceRun("FenceSouthL", Vector3.new(64, fenceH, 1), CFrame.new(-38, fy, fenceZ1))
	fenceRun("FenceSouthR", Vector3.new(64, fenceH, 1), CFrame.new(38, fy, fenceZ1))
	fenceRun("FenceNorthL", Vector3.new(64, fenceH, 1), CFrame.new(-38, fy, fenceZ0))
	fenceRun("FenceNorthR", Vector3.new(64, fenceH, 1), CFrame.new(38, fy, fenceZ0))
	fenceRun(
		"FenceWest",
		Vector3.new(1, fenceH, fenceZ1 - fenceZ0),
		CFrame.new(fenceX0, fy, (fenceZ0 + fenceZ1) / 2)
	)
	-- East fence with a court-edge gap.
	fenceRun("FenceEastL", Vector3.new(1, fenceH, 60), CFrame.new(fenceX1, fy, 40))
	fenceRun("FenceEastR", Vector3.new(1, fenceH, 60), CFrame.new(fenceX1, fy, -28))

	local function boundary(name: string, size: Vector3, cf: CFrame)
		local wall = part(root, name, size, cf, white, { transparency = 1, canQuery = false })
		wall.CollisionGroup = CollisionGroups.Boundary
		tag(wall, Names.Tags.Boundary)
	end
	boundary("GateFront", Vector3.new(12, fenceH, 1), CFrame.new(0, fy, fenceZ1))
	boundary("GateBack", Vector3.new(12, fenceH, 1), CFrame.new(0, fy, fenceZ0))
	boundary("GateCourt", Vector3.new(1, fenceH, 12), CFrame.new(fenceX1, fy, 6))

	-- Entrances just inside the fence. Shamblers start at the front.
	local function entrance(name: string, id: string, position: Vector3)
		local pad = part(
			root,
			name,
			Vector3.new(8, 0.3, 8),
			CFrame.new(position),
			red,
			{ material = Enum.Material.Neon }
		)
		pad.Color = Color3.fromRGB(90, 20, 32)
		pad:SetAttribute("EntranceId", id)
		tag(pad, Names.Tags.Entrance)
		local spawn = part(
			root,
			name .. "Spawn",
			Vector3.new(1, 1, 1),
			CFrame.new(position + Vector3.new(0, 3, 0)),
			red,
			{ transparency = 1, canCollide = false, canQuery = false }
		)
		spawn:SetAttribute("EntranceId", id)
		tag(spawn, Names.Tags.Entrance)
	end
	entrance("EntranceFront", "Front", Vector3.new(0, FLOOR + 0.2, 66))
	entrance("EntranceBack", "Back", Vector3.new(0, FLOOR + 0.2, -50))
	entrance("EntranceCourt", "Court", Vector3.new(60, FLOOR + 0.2, 6))

	-- Snap points for barricades, in the door gaps.
	local function doorSnap(name: string, position: Vector3, look: Vector3)
		snapPoint(root, name, CFrame.lookAt(position, position + look), "Door")
	end
	doorSnap("SnapFront", Vector3.new(0, FLOOR + 4, z1), Vector3.new(0, 0, 1))
	doorSnap("SnapBack", Vector3.new(0, FLOOR + 4, z0), Vector3.new(0, 0, -1))
	doorSnap("SnapWest", Vector3.new(x0, FLOOR + 4, -21), Vector3.new(-1, 0, 0))
	doorSnap("SnapEast", Vector3.new(x1, FLOOR + 4, -21), Vector3.new(1, 0, 0))
	doorSnap("SnapLobby", Vector3.new(0, FLOOR + 4, 2), Vector3.new(0, 0, 1))
	doorSnap("SnapCafe", Vector3.new(0, FLOOR + 4, -12), Vector3.new(0, 0, 1))

	breachWindow(root, "WindowWest", CFrame.new(x0, FLOOR + 5, 8), Vector3.new(0.4, 4, 6))
	breachWindow(root, "WindowEast", CFrame.new(x1, FLOOR + 5, 8), Vector3.new(0.4, 4, 6))
	snapPoint(
		root,
		"SnapWindowWest",
		CFrame.lookAt(Vector3.new(x0, FLOOR + 4, 8), Vector3.new(x0 - 1, FLOOR + 4, 8)),
		"Window"
	)
	snapPoint(
		root,
		"SnapWindowEast",
		CFrame.lookAt(Vector3.new(x1, FLOOR + 4, 8), Vector3.new(x1 + 1, FLOOR + 4, 8)),
		"Window"
	)

	-- Black window strips, inset from the wall face.
	for i, z in { -30, -8, 10 } do
		part(
			root,
			"StripWest" .. i,
			Vector3.new(0.2, 3, 4),
			CFrame.new(x0 - 0.6, FLOOR + 6, z),
			Colors.SchoolBlack,
			{
				canCollide = false,
				canQuery = false,
			}
		)
		part(
			root,
			"StripEast" .. i,
			Vector3.new(0.2, 3, 4),
			CFrame.new(x1 + 0.6, FLOOR + 6, z),
			Colors.SchoolBlack,
			{
				canCollide = false,
				canQuery = false,
			}
		)
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = Names.Spawn
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = CFrame.new(0, FLOOR + 0.5, 10)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.AllowTeamChangeOnTouch = false
	spawn.Color = Colors.SchoolRed
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = root
	tag(spawn, Names.Tags.Spawn)

	local desk = part(
		root,
		Names.Shop,
		Vector3.new(8, 3.5, 2.5),
		CFrame.new(0, FLOOR + 1.75, 5),
		Colors.SchoolWhite
	)
	desk.Material = Enum.Material.SmoothPlastic
	local deskTop =
		part(root, "ShopTop", Vector3.new(8.2, 0.3, 2.7), CFrame.new(0, FLOOR + 3.6, 5), red)
	deskTop.CanCollide = false
	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.Name = "ShopPrompt"
	shopPrompt.ActionText = "Shop"
	shopPrompt.ObjectText = "Coins"
	shopPrompt.HoldDuration = 0
	shopPrompt.MaxActivationDistance = 10
	shopPrompt.RequiresLineOfSight = false
	shopPrompt.ClickablePrompt = false
	shopPrompt.KeyboardKeyCode = Enum.KeyCode.E
	shopPrompt.Parent = desk
	tag(desk, Names.Tags.Shop)

	-- Ten crates, four pieces each.
	local crates = {
		{ "CrateC1a", Vector3.new(-36, 0, 10) },
		{ "CrateC1b", Vector3.new(-30, 0, 6) },
		{ "CrateC2a", Vector3.new(-36, 0, -20) },
		{ "CrateC2b", Vector3.new(-30, 0, -32) },
		{ "CrateC3a", Vector3.new(36, 0, 10) },
		{ "CrateC3b", Vector3.new(30, 0, 6) },
		{ "CrateC4a", Vector3.new(36, 0, -20) },
		{ "CrateC4b", Vector3.new(30, 0, -32) },
		{ "CrateCafeA", Vector3.new(-6, 0, -28) },
		{ "CrateCafeB", Vector3.new(6, 0, -24) },
	}
	for _, item in crates do
		crate(root, item[1] :: string, item[2] :: Vector3)
	end

	lamp(root, "LampA", Vector3.new(-24, 0, 40))
	lamp(root, "LampB", Vector3.new(24, 0, 40))
	lamp(root, "LampC", Vector3.new(-24, 0, 58))
	lamp(root, "LampD", Vector3.new(24, 0, 58))
	roomLight(root, "LightLobby", Vector3.new(0, FLOOR + 12, 9))
	roomLight(root, "LightCafe", Vector3.new(0, FLOOR + 12, -26))
	roomLight(root, "LightC1", Vector3.new(-34, FLOOR + 12, 9))
	roomLight(root, "LightC2", Vector3.new(-34, FLOOR + 12, -24))
	roomLight(root, "LightC3", Vector3.new(34, FLOOR + 12, 9))
	roomLight(root, "LightC4", Vector3.new(34, FLOOR + 12, -24))

	marker(root, "SignYard", "Pátio / Courtyard", Vector3.new(0, FLOOR + 2, 46))
	marker(root, "SignFront", "Portão / Front gate", Vector3.new(0, FLOOR + 2, 70))
	marker(root, "SignLobby", "Entrada / Lobby", Vector3.new(0, FLOOR + 4, 12))
	marker(root, "SignShop", "Secretaria / Shop", Vector3.new(0, FLOOR + 5, 5))
	marker(root, "SignWest", "Corredor oeste / West hall", Vector3.new(-18, FLOOR + 4, 0))
	marker(root, "SignEast", "Corredor leste / East hall", Vector3.new(18, FLOOR + 4, 0))
	marker(root, "SignC1", "Sala 1 / Classroom 1", Vector3.new(-34, FLOOR + 4, 12))
	marker(root, "SignC2", "Sala 2 / Classroom 2", Vector3.new(-34, FLOOR + 4, -24))
	marker(root, "SignC3", "Sala 3 / Classroom 3", Vector3.new(34, FLOOR + 4, 12))
	marker(root, "SignC4", "Sala 4 / Classroom 4", Vector3.new(34, FLOOR + 4, -24))
	marker(root, "SignCafe", "Cantina / Cafeteria", Vector3.new(0, FLOOR + 4, -26))
	marker(root, "SignBack", "Fundo / Back gate", Vector3.new(0, FLOOR + 2, -52))
	marker(root, "SignCourt", "Borda da quadra / Court edge", Vector3.new(62, FLOOR + 2, 6))

	buildDummy(root)

	local built = Workspace:FindFirstChild(Names.Cover)
	if not built then
		local folder = Instance.new("Folder")
		folder.Name = Names.Cover
		folder.Parent = Workspace
	end

	root.Parent = Workspace
	return root
end

function SchoolBuilder.floorY(): number
	return FLOOR
end

return SchoolBuilder
