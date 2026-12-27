--!strict
--[[
	The defended school: Cleber's library school model (PropTemplates.School),
	plus the spawn, shop desk, chests and the hidden trophy. A 5-stud dummy
	stays in the hall. Built under a detached folder, then parented once.
]]

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local Colors = Config.Colors

local FLOOR = 0.5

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

-- Ground-floor classrooms: a subject, a teacher at the board, and the room's box.
-- ClassService pays players who sit at a desk inside one of these boxes.
local CLASSES = {
	{
		name = "NW",
		subject = "Matemática",
		teacher = "TeacherA",
		side = -1,
		z = -28,
		min = Vector3.new(-34, 0, -44),
		max = Vector3.new(0, 10, -10),
	},
	{
		name = "NE",
		subject = "Português",
		teacher = "TeacherB",
		side = 1,
		z = -28,
		min = Vector3.new(0, 0, -44),
		max = Vector3.new(34, 10, -10),
	},
	{
		name = "SW",
		subject = "Ciências",
		teacher = "TeacherB",
		side = -1,
		z = 27,
		min = Vector3.new(-34, 0, 10),
		max = Vector3.new(0, 10, 44),
	},
	{
		name = "SE",
		subject = "História",
		teacher = "TeacherA",
		side = 1,
		z = 27,
		min = Vector3.new(0, 0, 10),
		max = Vector3.new(34, 10, 44),
	},
}

local function buildClasses(parent: Instance, props: Instance?)
	local folder = Instance.new("Folder")
	folder.Name = "Classes"
	for _, class in CLASSES do
		-- The boards hang on the wall at x = 0; the room lies on the class's side of it.
		local normal = Vector3.new(class.side, 0, 0)
		local room = Instance.new("Part")
		room.Name = "Classroom" .. class.name
		room.Anchored = true
		room.CanCollide = false
		room.CanQuery = false
		room.CanTouch = false
		room.Transparency = 1
		room.Size = class.max - class.min
		room.Position = (class.max + class.min) / 2
		room:SetAttribute("Subject", class.subject)
		tag(room, Names.Tags.Classroom)
		room.Parent = folder

		local sign = part(
			folder,
			"Subject" .. class.name,
			Vector3.new(12, 1.6, 0.1),
			CFrame.lookAt(
				Vector3.new(0.45 * class.side, FLOOR + 8.4, class.z),
				Vector3.new(0.45 * class.side, FLOOR + 8.4, class.z) + normal
			),
			Color3.fromRGB(245, 240, 225),
			{ material = Enum.Material.SmoothPlastic, canCollide = false }
		)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(30, 60, 120)
		label.Text = class.subject
		label.Parent = gui
		gui.Parent = sign

		local template = props and props:FindFirstChild(class.teacher)
		if template and template:IsA("Model") then
			local teacher = template:Clone()
			teacher.Name = "Prof. " .. (class.subject:match("^[^/]+") or ""):gsub("%s+$", "")
			for _, d in teacher:GetDescendants() do
				if d:IsA("LuaSourceContainer") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
				end
			end
			local spot = Vector3.new(3.5 * class.side, FLOOR, class.z)
			teacher:PivotTo(CFrame.lookAt(spot, spot + normal))
			local box, size = teacher:GetBoundingBox()
			teacher:PivotTo(
				teacher:GetPivot() + Vector3.new(0, FLOOR - (box.Position.Y - size.Y / 2), 0)
			)
			local humanoid = teacher:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.DisplayName = teacher.Name
				humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				humanoid.NameDisplayDistance = 40
			end
			teacher.Parent = folder
		end
	end
	folder.Parent = parent
end

local function buildDummy(parent: Instance)
	local model = Instance.new("Model")
	model.Name = Names.Dummy
	local function limb(name: string, size: Vector3, cf: CFrame, color: Color3)
		local p = part(model, name, size, cf, color, { canCollide = false, canQuery = false })
		return p
	end
	local base = Vector3.new(-26, FLOOR, 7)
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
		billboard(head, "5 de altura")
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
		-- The whole city sits on this slab. Its top is the street.
		baseplate.Size = Vector3.new(2048, 20, 2048)
		baseplate.CFrame = CFrame.new(0, -10, 0)
		baseplate.Color = Color3.fromRGB(38, 40, 46)
		baseplate.Material = Enum.Material.Asphalt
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

	-- Cleber's school model (from the Roblox library), centered on the block.
	-- Classrooms sit in the four corners and a hall runs west to east between them.
	-- The way in is the glass door at the west end of the hall (x = -34).
	-- The hall spans z -10..10. Rooms: NW, NE (z < -10) and SW, SE (z > 10).
	part(
		root,
		"Ground",
		Vector3.new(110, 1, 130),
		CFrame.new(0, 0, 0),
		Colors.NightGround,
		{ material = Enum.Material.Concrete }
	)

	local ServerStorage = game:GetService("ServerStorage")
	local props = ServerStorage:FindFirstChild("PropTemplates")
	local schoolTemplate = props and props:FindFirstChild("School")
	if schoolTemplate and schoolTemplate:IsA("Model") then
		local building = schoolTemplate:Clone()
		building.Name = "SchoolBuilding"
		for _, d in building:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		for _, d in building:GetDescendants() do
			if d:IsA("BasePart") then
				local size = d.Size
				-- Only the exterior roof slab. Upper walls, trim and the
				-- Y 11.6 ceiling decks stay collidable.
				if d.Position.Y > 20 and size.Y <= 1.2 and size.X >= 40 and size.Z >= 40 then
					d.CanCollide = false
				end
			elseif d:IsA("TextLabel") or d:IsA("TextButton") then
				local text = d.Text
				if text == "School" then
					d.Text = "Escola"
				elseif text == "Science" then
					d.Text = "Ciências"
				elseif text == "English" then
					d.Text = "Inglês"
				elseif text == "Music" then
					d.Text = "Música"
				elseif text == "Art" then
					d.Text = "Artes"
				elseif text == "Math" then
					d.Text = "Matemática"
				elseif text == "History" then
					d.Text = "História"
				end
			end
		end
		building.Parent = root
	else
		warn(
			"[SchoolBuilder] PropTemplates.School is missing: run tools/inject_props.py after rojo build"
		)
	end

	local red = Colors.SchoolRed

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = Names.Spawn
	spawn.Size = Vector3.new(6, 0.2, 6)
	-- Open hall, not the crate corner (playtest BB-007).
	spawn.CFrame = CFrame.new(6, FLOOR + 0.12, 16)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.AllowTeamChangeOnTouch = false
	spawn.Color = Colors.SchoolBlack
	spawn.Transparency = 0.35
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = root
	tag(spawn, Names.Tags.Spawn)

	-- Shop desk against the north wall of the hall, next to the door.
	local desk = part(
		root,
		Names.Shop,
		Vector3.new(8, 3.5, 2.5),
		CFrame.new(-20, FLOOR + 1.75, -8.2),
		Colors.SchoolWhite
	)
	desk.Material = Enum.Material.SmoothPlastic
	local deskTop =
		part(root, "ShopTop", Vector3.new(8.2, 0.3, 2.7), CFrame.new(-20, FLOOR + 3.6, -8.2), red)
	deskTop.CanCollide = false
	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.Name = "ShopPrompt"
	shopPrompt.ActionText = "Loja"
	shopPrompt.ObjectText = "R$"
	shopPrompt.HoldDuration = 0
	shopPrompt.MaxActivationDistance = 10
	shopPrompt.RequiresLineOfSight = false
	shopPrompt.ClickablePrompt = false
	shopPrompt.KeyboardKeyCode = Enum.KeyCode.E
	shopPrompt.Parent = desk
	tag(desk, Names.Tags.Shop)

	-- Ten shared courtyard chests. The sign says wood before anyone opens one.
	local function groupChest(index: number, position: Vector3)
		local box = part(
			root,
			"GroupChest" .. tostring(index),
			Vector3.new(3, 2, 2),
			CFrame.new(position),
			Color3.fromRGB(120, 76, 40),
			{ material = Enum.Material.Wood }
		)
		part(
			root,
			"GroupChestLid" .. tostring(index),
			Vector3.new(3.1, 0.4, 2.1),
			CFrame.new(position + Vector3.new(0, 1.2, 0)),
			Color3.fromRGB(230, 180, 50),
			{ material = Enum.Material.Wood, canCollide = false }
		)
		box:SetAttribute("Pieces", Balance.CratePieces)
		box:SetAttribute("Opened", false)
		box:SetAttribute("FixedMaterial", "Wood")
		box:SetAttribute("GroupChest", true)
		box:SetAttribute("LabelPt", "Madeira")
		box:SetAttribute("LabelEn", "Wood")
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "CratePrompt"
		prompt.ActionText = "Abrir baú"
		prompt.ObjectText = "Madeira"
		prompt.HoldDuration = 0.2
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.ClickablePrompt = false
		prompt.Parent = box
		tag(box, Names.Tags.Crate)
	end
	for index = 0, 9 do
		local x = if index < 5 then -48 else -40
		local z = -16 + (index % 5) * 8
		groupChest(index + 1, Vector3.new(x, FLOOR + 1.2, z))
	end

	-- The trophy hides in the far corner of the south-east classroom.
	-- If a zombie reaches it, the night is lost.
	local TROPHY = Vector3.new(30, FLOOR, 40)
	part(
		root,
		"TrophyStand",
		Vector3.new(2.6, 2.5, 2.6),
		CFrame.new(TROPHY + Vector3.new(0, 1.25, 0)),
		Colors.SchoolBlack,
		{ material = Enum.Material.Marble }
	)
	local cup = part(
		root,
		"Trophy",
		Vector3.new(1, 1, 1),
		CFrame.new(TROPHY + Vector3.new(0, 4, 0)),
		Color3.fromRGB(255, 200, 40),
		{ transparency = 1, canCollide = false, canQuery = false }
	)
	-- Zombies walk to this floor spot in front of the stand.
	cup:SetAttribute("Approach", Vector3.new(TROPHY.X - 3, 1, TROPHY.Z - 3))
	tag(cup, Names.Tags.Trophy)
	local mark = Instance.new("Highlight")
	mark.Name = "TrophyMark"
	mark.FillColor = Color3.fromRGB(255, 200, 40)
	mark.OutlineColor = Color3.fromRGB(255, 255, 255)
	mark.FillTransparency = 0.6
	mark.Parent = cup
	local board = Instance.new("BillboardGui")
	board.Name = "TrophySign"
	board.Size = UDim2.fromOffset(120, 36)
	board.StudsOffset = Vector3.new(0, 3, 0)
	board.AlwaysOnTop = false
	board.MaxDistance = 120
	board.Parent = cup
	local sign = Instance.new("TextLabel")
	sign.Size = UDim2.fromScale(1, 1)
	sign.BackgroundTransparency = 1
	sign.Text = "Troféu"
	sign.TextColor3 = Color3.fromRGB(255, 230, 140)
	sign.Font = Enum.Font.GothamBold
	sign.TextScaled = true
	sign.Parent = board
	local template = props and props:FindFirstChild("Trophy")
	if template and template:IsA("Model") then
		local model = template:Clone()
		model.Name = "TrophyModel"
		for _, d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		local size = model:GetExtentsSize()
		if size.Y > 0.1 then
			model:ScaleTo(model:GetScale() * 2.6 / size.Y)
		end
		local box, boxSize = model:GetBoundingBox()
		local bottom = box.Position - Vector3.new(0, boxSize.Y / 2, 0)
		model:PivotTo(model:GetPivot() + (TROPHY + Vector3.new(0, 2.5, 0) - bottom))
		model.Parent = root
	else
		cup.Transparency = 0
		cup.Material = Enum.Material.Neon
		cup.Size = Vector3.new(1.6, 2.4, 1.6)
	end
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 210, 90)
	glow.Range = 8
	glow.Brightness = 0.8
	glow.Parent = cup

	lamp(root, "LampA", Vector3.new(-42, 0, -10))
	lamp(root, "LampB", Vector3.new(-42, 0, 10))
	roomLight(root, "LightHallW", Vector3.new(-20, FLOOR + 9, 0))
	roomLight(root, "LightHallE", Vector3.new(16, FLOOR + 9, 0))
	roomLight(root, "LightNW", Vector3.new(-17, FLOOR + 9, -27))
	roomLight(root, "LightNE", Vector3.new(17, FLOOR + 9, -27))
	roomLight(root, "LightSW", Vector3.new(-17, FLOOR + 9, 27))
	roomLight(root, "LightSE", Vector3.new(17, FLOOR + 9, 27))

	marker(root, "SignEntrance", "Entrada", Vector3.new(-40, FLOOR + 4, 0))
	marker(root, "SignShop", "Secretaria", Vector3.new(-20, FLOOR + 5, -8.2))
	marker(root, "SignDefend", "Defenda a escola!", Vector3.new(0, FLOOR + 28, 0))

	buildDummy(root)
	buildClasses(root, props)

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
