--!strict
--[[
	Act 1 look (cycle 4 item 8): an abandoned-for-the-night school during a
	blackout, still readable on a phone at low graphics.

	- Night lighting (campaign only, server-set so it replicates): moonlit
	  sky, cool ambient that never goes black, a light ColorCorrection and a
	  thin blue Atmosphere (the mist of the story).
	- Lights from Act1Dressing.plan: dim cool corridor panels (every third
	  one flickers on the client, Campaign/Flicker), one warm light per rest
	  room (the only shadow casters), red emergency lights over the rest-room
	  doors and the back gate, amber guide lights over the "usar" objectives,
	  courtyard lamp posts. The warm rest rooms and amber guides are the
	  brightest things ahead: the way to go.
	- Original props built from simple parts (lockers, desks, easels, boards
	  with Portuguese notes, counters, vending machines without brands,
	  tents, lanterns, lamp posts, string lights), placed by the pure plan so
	  they stay off paths, doors, spawns and gameplay points.
	Returns part / light / shadow counts (also on the root as attributes).
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CampaignFolder = Shared:WaitForChild("Campaign")
local Layout = require(CampaignFolder:WaitForChild("Act1Layout"))
local Greybox = require(CampaignFolder:WaitForChild("Greybox"))
local Dressing = require(CampaignFolder:WaitForChild("Act1Dressing"))
local i18n = require(Shared:WaitForChild("i18n"))
local CourtyardDecor = require(script.Parent.CourtyardDecor)

local Act1Decor = {}

Act1Decor.FlickerTag = "LuzPisca"
-- B11: rest rooms (the camp room is the first thing a child sees) are warm
-- and readable: string-light fills and brighter lanterns, no extra shadows.
Act1Decor.RestFill = { range = 18, brightness = 0.9 }
Act1Decor.Lantern = { range = 14, brightness = 1.2 } -- was 9 / 0.8
Act1Decor.RestWarm = { range = 34, brightness = 2 } -- was 28 / 1.7

local O = Layout.Origin

local function world(x: number, z: number, y: number): Vector3
	return Vector3.new(O.x + x, O.y + y, O.z + z)
end

-- Material by name with a fallback, so an unknown enum never breaks the build.
function Act1Decor.material(name: string, fallback: Enum.Material): Enum.Material
	local ok, value = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	if ok and typeof(value) == "EnumItem" then
		return value :: Enum.Material
	end
	return fallback
end

export type Counts = { parts: number, lights: number, shadows: number }

local counts: Counts = { parts = 0, lights = 0, shadows = 0 }

-- Courtyard lamp lights by group (cycle 6 item 3), for setYardLevel.
local yardLamps: { { light: PointLight, head: BasePart, group: number } } = {}

local function part(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	parent: Instance,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.Parent = parent
	counts.parts += 1
	return p
end

-- Decoration that nobody walks into or shoots: no collide/query/touch.
local function soft(p: BasePart): BasePart
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function light(
	host: BasePart,
	range: number,
	brightness: number,
	color: Color3,
	shadows: boolean
): PointLight
	local l = Instance.new("PointLight")
	l.Range = range
	l.Brightness = brightness
	l.Color = color
	l.Shadows = shadows
	l.Parent = host
	counts.lights += 1
	if shadows then
		counts.shadows += 1
	end
	return l
end

-- Cycle 6 item 9: a thin board shows its GUI on the face that looks into
-- the room (Front or Back, whichever points at the room centre), so no
-- sheet is ever blank from inside.
function Act1Decor.faceToward(host: BasePart, target: Vector3?): Enum.NormalId
	if not target then
		return Enum.NormalId.Front
	end
	local to = target - host.Position
	return if host.CFrame.LookVector:Dot(to) >= 0 then Enum.NormalId.Front else Enum.NormalId.Back
end

local function note(
	host: BasePart,
	key: string,
	paper: Color3,
	ink: Color3,
	font: Enum.Font,
	toward: Vector3?
)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Bilhete"
	gui.Face = Act1Decor.faceToward(host, toward)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.5
	gui.MaxDistance = 70
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -24, 1, -24)
	label.Position = UDim2.fromOffset(12, 12)
	label.BackgroundColor3 = paper
	label.BackgroundTransparency = 0
	label.TextColor3 = ink
	label.Font = font
	label.TextScaled = true
	label.TextWrapped = true
	label.AutoLocalize = false
	label.Text = i18n.t(key, "pt")
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = label
end

-- Cycle 5 item 9: a real little children's drawing from GUI shapes (five
-- simple bear faces holding hands and a yellow bus), no placeholder text.
local function circle(parent: Instance, x: number, y: number, d: number, color: Color3, z: number?)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromOffset(d, d)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z or 2
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	f.Parent = parent
	return f
end

local function rect(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	z: number?,
	round: number?
)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z or 2
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, round)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

-- Cycle 6 item 9: the sheets in the rest rooms are a drawn camp map (no
-- tiny text): three rooms joined by a dotted path, a bear face at the
-- start, a star on the generator and the bus at the gate.
function Act1Decor.campMap(host: BasePart, toward: Vector3?)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Mapa"
	gui.Face = Act1Decor.faceToward(host, toward)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0.3
	gui.MaxDistance = 70
	gui.Parent = host
	local paper = rect(gui, 0.5, 0.5, 0.96, 0.94, Color3.fromRGB(250, 240, 205), 1, 6)
	local rooms = {
		{ 0.16, 0.66, Color3.fromRGB(240, 150, 90) },
		{ 0.5, 0.36, Color3.fromRGB(110, 170, 230) },
		{ 0.84, 0.62, Color3.fromRGB(130, 200, 120) },
	}
	for i, r in rooms do
		rect(paper, r[1], r[2], 0.22, 0.3, r[3] :: Color3, 2, 4)
		if i < #rooms then
			local nx, ny = rooms[i + 1][1] :: number, rooms[i + 1][2] :: number
			for k = 1, 4 do
				local t = k / 5
				circle(
					paper,
					(r[1] :: number) + (nx - (r[1] :: number)) * t,
					(r[2] :: number) + (ny - (r[2] :: number)) * t,
					7,
					Color3.fromRGB(200, 60, 50),
					3
				)
			end
		end
	end
	-- Bear face at the start.
	local bx, by = 0.16, 0.66
	circle(paper, bx - 0.04, by - 0.1, 12, Color3.fromRGB(150, 95, 55), 4)
	circle(paper, bx + 0.04, by - 0.1, 12, Color3.fromRGB(150, 95, 55), 4)
	circle(paper, bx, by, 30, Color3.fromRGB(150, 95, 55), 5)
	circle(paper, bx, by + 0.05, 12, Color3.fromRGB(245, 220, 180), 6)
	circle(paper, bx - 0.025, by - 0.03, 5, Color3.fromRGB(30, 30, 30), 6)
	circle(paper, bx + 0.025, by - 0.03, 5, Color3.fromRGB(30, 30, 30), 6)
	-- Star on the middle room (the generator), bus on the last one.
	local star = rect(paper, 0.5, 0.36, 0.08, 0.14, Color3.fromRGB(255, 210, 50), 4, 2)
	star.Rotation = 45
	rect(paper, 0.5, 0.36, 0.08, 0.14, Color3.fromRGB(255, 210, 50), 4, 2)
	local bus = rect(paper, 0.84, 0.62, 0.18, 0.14, Color3.fromRGB(250, 200, 40), 4, 4)
	rect(bus, 0.3, 0.35, 0.25, 0.35, Color3.fromRGB(150, 200, 240), 5, 2)
	rect(bus, 0.7, 0.35, 0.25, 0.35, Color3.fromRGB(150, 200, 240), 5, 2)
	circle(paper, 0.79, 0.7, 9, Color3.fromRGB(40, 40, 44), 5)
	circle(paper, 0.89, 0.7, 9, Color3.fromRGB(40, 40, 44), 5)
end

function Act1Decor.drawing(host: BasePart, toward: Vector3?)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Desenho"
	gui.Face = Act1Decor.faceToward(host, toward)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = 0.5
	gui.MaxDistance = 70
	gui.Parent = host
	local paper = rect(gui, 0.5, 0.5, 0.94, 0.92, Color3.fromRGB(248, 244, 232), 1)
	-- Grass line and sun (crayon colours).
	rect(paper, 0.5, 0.93, 1, 0.08, Color3.fromRGB(110, 190, 90), 2)
	circle(paper, 0.9, 0.14, 22, Color3.fromRGB(255, 210, 60), 2)
	-- Yellow bus on the right.
	local bus = rect(paper, 0.74, 0.7, 0.42, 0.24, Color3.fromRGB(250, 200, 40), 3, 6)
	for i = 0, 2 do
		rect(bus, 0.2 + i * 0.25, 0.32, 0.18, 0.3, Color3.fromRGB(150, 200, 240), 4, 2)
	end
	circle(paper, 0.6, 0.83, 14, Color3.fromRGB(40, 40, 44), 4)
	circle(paper, 0.88, 0.83, 14, Color3.fromRGB(40, 40, 44), 4)
	-- Five bear faces holding hands (one line of arms) on the left.
	local furs = {
		Color3.fromRGB(170, 105, 60),
		Color3.fromRGB(236, 228, 214),
		Color3.fromRGB(62, 48, 42),
		Color3.fromRGB(214, 160, 70),
		Color3.fromRGB(120, 136, 168),
	}
	rect(paper, 0.3, 0.72, 0.48, 0.02, Color3.fromRGB(120, 80, 50), 2)
	for i, fur in furs do
		local x = 0.08 + (i - 1) * 0.11
		circle(paper, x - 0.03, 0.42, 9, fur, 3)
		circle(paper, x + 0.03, 0.42, 9, fur, 3)
		circle(paper, x, 0.5, 20, fur, 4)
		circle(paper, x, 0.54, 9, Color3.fromRGB(245, 220, 180), 5)
		circle(paper, x - 0.02, 0.48, 3, Color3.fromRGB(30, 30, 30), 5)
		circle(paper, x + 0.02, 0.48, 3, Color3.fromRGB(30, 30, 30), 5)
		rect(paper, x, 0.68, 0.035, 0.12, fur, 3, 3)
	end
end

-- Campaign night: dark and cool, never black (low graphics included).
function Act1Decor.lighting()
	Lighting.ClockTime = 0.4
	Lighting.Brightness = 1
	Lighting.ExposureCompensation = 0.25
	Lighting.Ambient = Color3.fromRGB(74, 80, 102)
	Lighting.OutdoorAmbient = Color3.fromRGB(70, 78, 108)
	Lighting.EnvironmentDiffuseScale = 0.2
	Lighting.EnvironmentSpecularScale = 0.2
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000
	local grade = Lighting:FindFirstChild("CampanhaNoite")
	if not grade then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "CampanhaNoite"
		grade.Parent = Lighting
	end
	local cc = grade :: ColorCorrectionEffect
	cc.Brightness = 0.02
	cc.Contrast = 0.12
	cc.Saturation = -0.12
	cc.TintColor = Color3.fromRGB(212, 222, 255)
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmo then
		atmo = Instance.new("Atmosphere")
		atmo.Parent = Lighting
	end
	local a = atmo :: Atmosphere
	a.Density = 0.3
	a.Offset = 0.1
	a.Color = Color3.fromRGB(112, 126, 166)
	a.Decay = Color3.fromRGB(58, 68, 100)
	a.Glare = 0
	a.Haze = 1.2
end

local LOCKER_COLORS = {
	Color3.fromRGB(60, 100, 140),
	Color3.fromRGB(70, 120, 110),
	Color3.fromRGB(140, 70, 60),
}

local function wallCf(p: Dressing.Prop, y: number): CFrame
	local pos = world(p.x, p.z, y)
	return CFrame.lookAt(pos, pos + Vector3.new(p.nx, 0, p.nz))
end

local roomCentres: { [string]: Vector3 } = {}
local function centreOf(room: string): Vector3?
	local c = roomCentres[room]
	if c then
		return c
	end
	local r = Layout.rect(room)
	if not r then
		return nil
	end
	c = world((r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, 5.5)
	roomCentres[room] = c
	return c
end

local function buildProp(p: Dressing.Prop, parent: Instance, index: number)
	local metal = Act1Decor.material("Metal", Enum.Material.SmoothPlastic)
	local wood = Act1Decor.material("WoodPlanks", Enum.Material.Wood)
	local fabric = Act1Decor.material("Fabric", Enum.Material.SmoothPlastic)
	local facing = wallCf(p, 0)
	if p.kind == "armario" then
		local cf = wallCf(p, 3.5)
		local body = part(
			"Armario",
			Vector3.new(2.9, 7, 1),
			cf,
			LOCKER_COLORS[(index % 3) + 1],
			parent,
			metal
		)
		body.CanQuery = false
	elseif p.kind == "mural" or p.kind == "lousa" or p.kind == "bilhete" then
		local size = if p.kind == "lousa"
			then Vector3.new(10, 4, 0.2)
			elseif p.kind == "mural" then Vector3.new(6, 3.5, 0.2)
			else Vector3.new(3, 2.2, 0.1)
		local color = if p.kind == "lousa"
			then Color3.fromRGB(34, 64, 50)
			elseif p.kind == "mural" then Color3.fromRGB(160, 120, 80)
			else Color3.fromRGB(240, 236, 220)
		local board = soft(
			part(
				if p.kind == "lousa" then "Lousa" else "Mural",
				size,
				wallCf(p, 5.5),
				color,
				parent
			)
		)
		local toward = centreOf(p.room)
		local rest = Layout.rect(p.room)
		if p.kind == "bilhete" and rest and rest.kind == "descanso" then
			Act1Decor.campMap(board, toward)
		elseif p.text then
			if p.kind == "lousa" then
				note(
					board,
					p.text,
					Color3.fromRGB(34, 64, 50),
					Color3.fromRGB(235, 235, 225),
					Enum.Font.PatrickHand,
					toward
				)
			else
				note(
					board,
					p.text,
					Color3.fromRGB(248, 244, 225),
					Color3.fromRGB(40, 40, 60),
					Enum.Font.PatrickHand,
					toward
				)
			end
		end
	elseif p.kind == "varal" then
		local len = math.max(4, ((p :: any).len or 8) :: number)
		local cf = wallCf(p, 10.5)
		soft(part("VaralFio", Vector3.new(len, 0.08, 0.08), cf, Color3.fromRGB(30, 30, 30), parent))
		local warm = {
			Color3.fromRGB(255, 200, 120),
			Color3.fromRGB(255, 150, 90),
			Color3.fromRGB(255, 225, 160),
		}
		local bulbs = math.clamp(math.floor(len / 3), 3, 8)
		for i = 1, bulbs do
			local t = (i - 0.5) / bulbs - 0.5
			local bulb = soft(
				part(
					"Lampadinha",
					Vector3.new(0.4, 0.4, 0.4),
					cf * CFrame.new(t * len, -0.25, 0),
					warm[(i % 3) + 1],
					parent,
					Enum.Material.Neon
				)
			)
			bulb.Shape = Enum.PartType.Ball
			-- B11: the string lights really light the rest room (one warm
			-- fill in the middle of each run, no shadows).
			if i == math.ceil(bulbs / 2) then
				light(
					bulb,
					Act1Decor.RestFill.range,
					Act1Decor.RestFill.brightness,
					Color3.fromRGB(255, 190, 120),
					false
				)
			end
		end
	elseif p.kind == "carteira" then
		local base = facing
		part(
			"Carteira",
			Vector3.new(3, 0.3, 2),
			base * CFrame.new(0, 2.6, 0),
			Color3.fromRGB(170, 130, 85),
			parent,
			wood
		)
		part(
			"PeCarteira",
			Vector3.new(0.4, 2.45, 0.4),
			base * CFrame.new(0, 1.22, 0),
			Color3.fromRGB(70, 70, 75),
			parent,
			metal
		)
		part(
			"Cadeira",
			Vector3.new(1.8, 0.3, 1.6),
			base * CFrame.new(0, 1.6, 1.6),
			Color3.fromRGB(60, 90, 140),
			parent
		)
		part(
			"Encosto",
			Vector3.new(1.8, 1.6, 0.25),
			base * CFrame.new(0, 2.5, 2.35),
			Color3.fromRGB(60, 90, 140),
			parent
		)
	elseif p.kind == "cavalete" then
		local base = facing
		part(
			"Cavalete",
			Vector3.new(0.25, 5, 0.25),
			base * CFrame.new(-0.7, 2.5, 0) * CFrame.Angles(0.15, 0, 0),
			Color3.fromRGB(150, 110, 70),
			parent,
			wood
		)
		part(
			"Cavalete",
			Vector3.new(0.25, 5, 0.25),
			base * CFrame.new(0.7, 2.5, 0) * CFrame.Angles(0.15, 0, 0),
			Color3.fromRGB(150, 110, 70),
			parent,
			wood
		)
		local canvas = part(
			"Tela",
			Vector3.new(2, 1.6, 0.1),
			base * CFrame.new(0, 3.6, -0.3) * CFrame.Angles(0.15, 0, 0),
			Color3.fromRGB(245, 240, 230),
			parent
		)
		Act1Decor.drawing(canvas, centreOf(p.room))
	elseif p.kind == "arquivo" then
		part(
			"Arquivo",
			Vector3.new(2.4, 4.5, 1.8),
			facing * CFrame.new(0, 2.25, 0),
			Color3.fromRGB(110, 115, 120),
			parent,
			metal
		)
	elseif p.kind == "balcao" then
		part(
			"Balcao",
			Vector3.new(p.w, 3.4, p.d),
			CFrame.new(world(p.x, p.z, 1.7)),
			Color3.fromRGB(180, 175, 165),
			parent
		)
		part(
			"TampoBalcao",
			Vector3.new(p.w + 0.2, 0.2, p.d + 0.2),
			CFrame.new(world(p.x, p.z, 3.5)),
			Color3.fromRGB(120, 120, 125),
			parent,
			metal
		)
	elseif p.kind == "maquina" then
		part(
			"Maquina",
			Vector3.new(2.8, 7, 2.4),
			facing * CFrame.new(0, 3.5, 0),
			Color3.fromRGB(70, 80, 95),
			parent,
			metal
		)
		local panel = soft(
			part(
				"Vitrine",
				Vector3.new(2, 4, 0.1),
				facing * CFrame.new(-0.2, 4.2, -1.22),
				Color3.fromRGB(150, 200, 230),
				parent,
				Enum.Material.Neon
			)
		)
		panel.Transparency = 0.35
		light(panel, 7, 0.5, Color3.fromRGB(150, 200, 255), false)
	elseif p.kind == "barraca" then
		local base = facing * CFrame.new(0, 2, 0)
		local cloth = if index % 2 == 0
			then Color3.fromRGB(200, 90, 50)
			else Color3.fromRGB(60, 130, 90)
		local w1 = Instance.new("WedgePart")
		w1.Name = "Barraca"
		w1.Anchored = true
		w1.Size = Vector3.new(p.d, 4, p.w / 2)
		w1.CFrame = base * CFrame.new(-p.w / 4, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		w1.Color = cloth
		w1.Material = fabric
		w1.Parent = parent
		local w2 = w1:Clone()
		w2.CFrame = base * CFrame.new(p.w / 4, 0, 0) * CFrame.Angles(0, math.rad(-90), 0)
		w2.Parent = parent
		counts.parts += 2
	elseif p.kind == "lampiao" then
		part(
			"Lampiao",
			Vector3.new(0.8, 0.3, 0.8),
			CFrame.new(world(p.x, p.z, 0.15)),
			Color3.fromRGB(40, 40, 40),
			parent,
			metal
		)
		local glass = soft(
			part(
				"Chama",
				Vector3.new(0.6, 1, 0.6),
				CFrame.new(world(p.x, p.z, 0.8)),
				Color3.fromRGB(255, 180, 90),
				parent,
				Enum.Material.Neon
			)
		)
		light(
			glass,
			Act1Decor.Lantern.range,
			Act1Decor.Lantern.brightness,
			Color3.fromRGB(255, 170, 90),
			false
		)
	elseif p.kind == "poste" then
		local pole = part(
			"Poste",
			Vector3.new(10, 0.6, 0.6),
			CFrame.new(world(p.x, p.z, 5)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(50, 52, 56),
			parent,
			metal
		)
		pole.Shape = Enum.PartType.Cylinder
	end
end

local function buildLight(l: Dressing.LightSpec, parent: Instance, rects: { [string]: any })
	local pos = world(l.x, l.z, l.y)
	if l.kind == "corredor" or l.kind == "sala" then
		local panel = soft(
			part(
				"Luminaria",
				Vector3.new(3, 0.25, 1),
				CFrame.new(pos + Vector3.new(0, 0.6, 0)),
				Color3.fromRGB(205, 220, 245),
				parent,
				Enum.Material.Neon
			)
		)
		light(
			panel,
			if l.kind == "sala" then 24 else 20,
			if l.kind == "sala" then 0.75 else 0.85,
			Color3.fromRGB(190, 205, 255),
			false
		)
		if l.flicker then
			CollectionService:AddTag(panel, Act1Decor.FlickerTag)
		end
	elseif l.kind == "quente" then
		local host = soft(
			part(
				"LuzQuente",
				Vector3.new(0.6, 0.6, 0.6),
				CFrame.new(pos),
				Color3.fromRGB(255, 190, 120),
				parent,
				Enum.Material.Neon
			)
		)
		host.Shape = Enum.PartType.Ball
		light(
			host,
			Act1Decor.RestWarm.range,
			Act1Decor.RestWarm.brightness,
			Color3.fromRGB(255, 175, 105),
			l.shadows
		)
	elseif l.kind == "emergencia" then
		local r = rects[l.room]
		local thinX = r ~= nil and (r.x1 - r.x0) < (r.z1 - r.z0)
		local size = if thinX then Vector3.new(3, 0.6, 1.4) else Vector3.new(1.4, 0.6, 3)
		local lamp = soft(
			part(
				"LuzEmergencia",
				size,
				CFrame.new(pos),
				Color3.fromRGB(255, 70, 40),
				parent,
				Enum.Material.Neon
			)
		)
		light(lamp, 13, 1.4, Color3.fromRGB(255, 80, 50), false)
	elseif l.kind == "objetivo" then
		local guide = soft(
			part(
				"LuzGuia",
				Vector3.new(0.7, 0.7, 0.7),
				CFrame.new(pos),
				Color3.fromRGB(255, 180, 60),
				parent,
				Enum.Material.Neon
			)
		)
		guide.Shape = Enum.PartType.Ball
		-- Softer (cycle 5 item 6): the small generator house was flooded.
		light(guide, 12, 0.9, Color3.fromRGB(255, 180, 70), false)
	elseif l.kind == "poste" then
		local head = soft(
			part(
				"LuzPoste",
				Vector3.new(1.4, 0.6, 1.4),
				CFrame.new(pos + Vector3.new(0, 0.3, 0)),
				Color3.fromRGB(210, 220, 255),
				parent,
				Enum.Material.Neon
			)
		)
		local group = l.group or 1
		local dim = Dressing.lampState(group, 0)
		local lamp = light(head, dim.range, dim.brightness, Color3.fromRGB(190, 205, 255), false)
		head.Transparency = 0.5
		head:SetAttribute("LampGroup", group)
		table.insert(yardLamps, { light = lamp, head = head, group = group })
	end
end

-- Item 9: school fence on the exit edges, the street, the school bus.
local function buildExit(parent: Instance)
	local plan = Dressing.exitPlan(Layout, Greybox)
	local metal = Act1Decor.material("Metal", Enum.Material.SmoothPlastic)
	local grey = Color3.fromRGB(120, 124, 128)
	for _, f in plan.fences do
		local len = math.max(math.abs(f.x1 - f.x0), math.abs(f.z1 - f.z0))
		local alongX = math.abs(f.x1 - f.x0) >= math.abs(f.z1 - f.z0)
		local mx, mz = (f.x0 + f.x1) / 2, (f.z0 + f.z1) / 2
		local function sized(l: number, h: number, t: number): Vector3
			return if alongX then Vector3.new(l, h, t) else Vector3.new(t, h, l)
		end
		soft(
			part(
				"Alambrado",
				sized(len, 5.4, 0.1),
				CFrame.new(world(mx, mz, 3)),
				grey,
				parent,
				Act1Decor.material("ForceField", metal)
			)
		).Transparency =
			0.45
		for _, y in { 0.5, 5.8 } do
			part(
				"Trilho",
				sized(len, 0.25, 0.25),
				CFrame.new(world(mx, mz, y)),
				Color3.fromRGB(60, 62, 66),
				parent,
				metal
			)
		end
		local posts = math.max(2, math.floor(len / 4) + 1)
		for i = 0, posts - 1 do
			local t = -len / 2 + i * len / (posts - 1)
			local px = if alongX then mx + t else mx
			local pz = if alongX then mz else mz + t
			part(
				"PosteCerca",
				Vector3.new(0.35, 6.2, 0.35),
				CFrame.new(world(px, pz, 3.1)),
				Color3.fromRGB(60, 62, 66),
				parent,
				metal
			)
		end
	end
	local s = plan.street
	local sw, sd = s.x1 - s.x0, s.z1 - s.z0
	-- Cycle 5 item 9: ground all around the exit yard and the street, so no
	-- stars show below the fence. Top just under the floors (no z-fight).
	local e = Layout.rect(Layout.ExitZone)
	if e then
		local gx0, gx1 = e.x0 - 30, s.x1 + 30
		local gz0, gz1 = math.min(e.z0, s.z0) - 30, math.max(e.z1, s.z1) + 30
		part(
			"ChaoFora",
			Vector3.new(gx1 - gx0, 1, gz1 - gz0),
			CFrame.new(world((gx0 + gx1) / 2, (gz0 + gz1) / 2, -0.56)),
			Color3.fromRGB(50, 66, 44),
			parent,
			Act1Decor.material("Grass", Enum.Material.Grass)
		)
	end
	part(
		"Rua",
		Vector3.new(sw, 1, sd),
		CFrame.new(world((s.x0 + s.x1) / 2, (s.z0 + s.z1) / 2, -0.5)),
		Color3.fromRGB(52, 54, 58),
		parent,
		Act1Decor.material("Asphalt", Enum.Material.Concrete)
	)
	part(
		"Calcada",
		Vector3.new(4, 1.2, sd),
		CFrame.new(world(s.x0 + 2, (s.z0 + s.z1) / 2, -0.4)),
		Color3.fromRGB(140, 140, 136),
		parent,
		Enum.Material.Concrete
	)
	for i = 0, 5 do
		soft(
			part(
				"Faixa",
				Vector3.new(0.4, 0.05, 4),
				CFrame.new(world(s.x0 + sw * 0.62, s.z0 + 6 + i * (sd - 12) / 5, 0.03)),
				Color3.fromRGB(230, 220, 160),
				parent
			)
		)
	end
	-- The school bus (original, simple parts), lights on, waiting.
	local b = plan.bus
	local base = CFrame.new(world(b.x, b.z, 0))
	local yellow = Color3.fromRGB(240, 186, 40)
	part(
		"Onibus",
		Vector3.new(b.width, 6.5, b.length),
		base * CFrame.new(0, 4.4, 0),
		yellow,
		parent,
		metal
	)
	part(
		"TetoOnibus",
		Vector3.new(b.width - 0.4, 0.5, b.length - 0.6),
		base * CFrame.new(0, 7.9, 0),
		Color3.fromRGB(235, 232, 220),
		parent
	)
	for _, side in { -1, 1 } do
		local glass = part(
			"Janelas",
			Vector3.new(0.1, 2, b.length - 6),
			base * CFrame.new(side * (b.width / 2 + 0.05), 5.6, 1),
			Color3.fromRGB(140, 170, 200),
			parent,
			Enum.Material.Glass
		)
		glass.Transparency = 0.2
		part(
			"FaixaOnibus",
			Vector3.new(0.1, 0.4, b.length - 0.4),
			base * CFrame.new(side * (b.width / 2 + 0.06), 3.6, 0),
			Color3.fromRGB(30, 30, 30),
			parent
		)
		for _, z in { -b.length / 2 + 4, b.length / 2 - 4 } do
			local wheel = part(
				"Roda",
				Vector3.new(0.9, 2.6, 2.6),
				base * CFrame.new(side * (b.width / 2 - 0.3), 1.3, z),
				Color3.fromRGB(25, 25, 25),
				parent
			)
			wheel.Shape = Enum.PartType.Cylinder
		end
	end
	local front = base * CFrame.new(0, 0, -b.length / 2)
	part(
		"ParaBrisa",
		Vector3.new(b.width - 1, 2.4, 0.1),
		front * CFrame.new(0, 5.8, -0.05),
		Color3.fromRGB(140, 170, 200),
		parent,
		Enum.Material.Glass
	).Transparency =
		0.2
	part(
		"ParaChoque",
		Vector3.new(b.width, 0.8, 0.4),
		front * CFrame.new(0, 1.6, -0.2),
		Color3.fromRGB(30, 30, 30),
		parent
	)
	for _, side in { -1, 1 } do
		local head = soft(
			part(
				"Farol",
				Vector3.new(0.9, 0.6, 0.2),
				front * CFrame.new(side * (b.width / 2 - 1), 2.6, -0.15),
				Color3.fromRGB(255, 240, 200),
				parent,
				Enum.Material.Neon
			)
		)
		local beam = Instance.new("SpotLight")
		beam.Face = Enum.NormalId.Front
		beam.Range = 30
		beam.Angle = 45
		beam.Brightness = 2
		beam.Color = Color3.fromRGB(255, 240, 210)
		-- Front face = -Z, the bus front: the beam lights the street ahead.
		beam.Parent = head
		counts.lights += 1
	end
	local sign = soft(
		part(
			"Letreiro",
			Vector3.new(0.1, 1.4, 12),
			base * CFrame.new(b.width / 2 + 0.08, 7, 0),
			yellow,
			parent
		)
	)
	sign.CFrame = sign.CFrame * CFrame.Angles(0, math.rad(-90), 0)
	note(
		sign,
		"BusSign",
		Color3.fromRGB(30, 30, 30),
		Color3.fromRGB(255, 220, 90),
		Enum.Font.GothamBold
	)
	-- Inside light: warm windows, the bus is waiting for them.
	local cabin = soft(
		part(
			"LuzOnibus",
			Vector3.new(0.5, 0.5, 0.5),
			base * CFrame.new(0, 5.5, 0),
			Color3.fromRGB(255, 220, 150),
			parent
		)
	)
	cabin.Transparency = 1
	light(cabin, 18, 1.2, Color3.fromRGB(255, 210, 140), false)
	for _, l in plan.lamps do
		local pole = part(
			"PosteRua",
			Vector3.new(12, 0.6, 0.6),
			CFrame.new(world(l[1], l[2], 6)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(50, 52, 56),
			parent,
			metal
		)
		pole.Shape = Enum.PartType.Cylinder
		local headL = soft(
			part(
				"LuzRua",
				Vector3.new(1.6, 0.6, 1.6),
				CFrame.new(world(l[1], l[2], 12.2)),
				Color3.fromRGB(255, 200, 130),
				parent,
				Enum.Material.Neon
			)
		)
		light(headL, 32, 1.3, Color3.fromRGB(255, 190, 120), false)
	end
end

-- Cycle 6 item 3: the courtyard lamps come on one group per finale wave
-- cleared (level 0..3); before that they are dim.
function Act1Decor.setYardLevel(level: number)
	for _, y in yardLamps do
		local st = Dressing.lampState(y.group, level)
		y.light.Brightness = st.brightness
		y.light.Range = st.range
		y.head.Transparency = if level >= y.group then 0 else 0.5
	end
end

function Act1Decor.build(root: Folder): Counts
	counts = { parts = 0, lights = 0, shadows = 0 }
	table.clear(yardLamps)
	Act1Decor.lighting()
	local folder = Instance.new("Folder")
	folder.Name = "Cenario"
	local rects: { [string]: any } = {}
	for _, r in Layout.Rects do
		rects[r.id] = r
	end
	local props, lights = Dressing.plan(Layout, Greybox)
	for index, p in props do
		buildProp(p, folder, index)
	end
	for _, l in lights do
		buildLight(l, folder, rects)
	end
	buildExit(folder)
	local yard = CourtyardDecor.build(folder)
	counts.parts += yard.parts
	counts.lights += yard.lights
	folder.Parent = root
	root:SetAttribute("DecorParts", counts.parts)
	root:SetAttribute("DecorLights", counts.lights)
	root:SetAttribute("DecorShadows", counts.shadows)
	return counts
end

return Act1Decor
