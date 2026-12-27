--!strict
--[[
	Pinheiral, an original night city around the school.
	A 9 x 9 grid of blocks: the school sits in the middle block, downtown towers
	around it, then schools, shops, a hospital, parks, houses, and mansions.
	Anchored parts only. Built once under a detached folder, then parented.
	Zombie spawns are on the ring road, far from the school, on all sides.
]]

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))

local CityBuilder = {}

local PITCH = 192 -- block + road
local BLOCK = 160
local ROAD = PITCH - BLOCK
local HALF_GRID = 4 -- blocks -4..4
local TOP = 0.5 -- top of block slabs and the school ground
local CITY_NAME = "Pinheiral"

local C = {
	Asphalt = Color3.fromRGB(38, 40, 46),
	Sidewalk = Color3.fromRGB(120, 122, 128),
	Grass = Color3.fromRGB(58, 96, 52),
	Line = Color3.fromRGB(230, 196, 70),
	Trunk = Color3.fromRGB(96, 70, 48),
	Leaf = Color3.fromRGB(46, 110, 60),
	Roof = Color3.fromRGB(150, 60, 50),
	RoofDark = Color3.fromRGB(70, 70, 80),
	Window = Color3.fromRGB(255, 214, 140),
	WindowDark = Color3.fromRGB(30, 36, 48),
	Lamp = Color3.fromRGB(255, 200, 130),
	Water = Color3.fromRGB(60, 140, 200),
	White = Color3.fromRGB(240, 240, 236),
}

local HOUSE_COLORS = {
	Color3.fromRGB(236, 220, 190),
	Color3.fromRGB(200, 222, 236),
	Color3.fromRGB(240, 200, 200),
	Color3.fromRGB(210, 236, 200),
	Color3.fromRGB(250, 236, 170),
	Color3.fromRGB(220, 210, 240),
	Color3.fromRGB(245, 245, 245),
}

local TOWER_COLORS = {
	Color3.fromRGB(110, 120, 140),
	Color3.fromRGB(150, 150, 160),
	Color3.fromRGB(80, 90, 110),
	Color3.fromRGB(170, 160, 140),
	Color3.fromRGB(120, 100, 90),
}

local rng = Random.new(20261213)

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if collide == false then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end

local function wedge(parent: Instance, size: Vector3, cf: CFrame, color: Color3)
	local w = Instance.new("WedgePart")
	w.Name = "Roof"
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = Enum.Material.SmoothPlastic
	w.Parent = parent
end

local function sign(host: BasePart, text: string, distance: number?)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromOffset(220, 44)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.MaxDistance = distance or 160
	gui.LightInfluence = 0
	gui.Parent = host
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.AutoLocalize = false
	label.Text = text
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
end

local function light(host: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = host
end

local function tree(parent: Instance, x: number, z: number, scale: number?)
	local s = scale or rng:NextNumber(0.8, 1.4)
	local trunk = part(
		parent,
		"Trunk",
		Vector3.new(1.4 * s, 8 * s, 1.4 * s),
		CFrame.new(x, TOP + 4 * s, z),
		C.Trunk,
		Enum.Material.Wood
	)
	trunk.Shape = Enum.PartType.Cylinder
	trunk.CFrame = CFrame.new(x, TOP + 4 * s, z) * CFrame.Angles(0, 0, math.rad(90))
	trunk.Size = Vector3.new(8 * s, 1.4 * s, 1.4 * s)
	local leaves = part(
		parent,
		"Leaves",
		Vector3.new(8, 8, 8) * s,
		CFrame.new(x, TOP + 9 * s, z),
		C.Leaf,
		Enum.Material.Grass,
		false
	)
	leaves.Shape = Enum.PartType.Ball
end

-- Every house has a chest with building pieces inside. Uses the crate tag,
-- so BuildService hands out the pieces.
local function chest(parent: Instance, x: number, z: number)
	local box = part(
		parent,
		"Chest",
		Vector3.new(3, 2, 2),
		CFrame.new(x, TOP + 1.2, z),
		Color3.fromRGB(120, 76, 40),
		Enum.Material.Wood
	)
	part(
		parent,
		"ChestLid",
		Vector3.new(3.1, 0.4, 2.1),
		CFrame.new(x, TOP + 2.4, z),
		Color3.fromRGB(230, 180, 50),
		Enum.Material.Metal,
		false
	)
	box:SetAttribute("Pieces", Balance.ChestAmount)
	box:SetAttribute("Opened", false)
	box:SetAttribute("CityChest", true)
	box:SetAttribute("LabelPt", "Baú")
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CratePrompt"
	prompt.ActionText = "Abrir baú"
	prompt.ObjectText = "Baú"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = box
	CollectionService:AddTag(box, Names.Tags.Crate)
end

-- A walkable box with a door gap. `door` is the side facing the street: "N","S","E","W".
-- Walls are hollow so players can hide inside. Window strips glow at night.
local function shell(
	parent: Instance,
	cx: number,
	cz: number,
	w: number,
	d: number,
	h: number,
	door: string,
	color: Color3,
	doorWidth: number?
)
	local t = 1
	local y = TOP + h / 2
	local dw = doorWidth or 6
	local dh = math.min(9, h - 1)
	local function sideX(name: string, x: number, hasDoor: boolean)
		if hasDoor then
			local seg = (d - dw) / 2
			part(
				parent,
				name .. "A",
				Vector3.new(t, h, seg),
				CFrame.new(x, y, cz - d / 2 + seg / 2),
				color
			)
			part(
				parent,
				name .. "B",
				Vector3.new(t, h, seg),
				CFrame.new(x, y, cz + d / 2 - seg / 2),
				color
			)
			part(
				parent,
				name .. "Top",
				Vector3.new(t, h - dh, dw),
				CFrame.new(x, TOP + dh + (h - dh) / 2, cz),
				color
			)
		else
			part(parent, name, Vector3.new(t, h, d), CFrame.new(x, y, cz), color)
		end
	end
	local function sideZ(name: string, z: number, hasDoor: boolean)
		if hasDoor then
			local seg = (w - dw) / 2
			part(
				parent,
				name .. "A",
				Vector3.new(seg, h, t),
				CFrame.new(cx - w / 2 + seg / 2, y, z),
				color
			)
			part(
				parent,
				name .. "B",
				Vector3.new(seg, h, t),
				CFrame.new(cx + w / 2 - seg / 2, y, z),
				color
			)
			part(
				parent,
				name .. "Top",
				Vector3.new(dw, h - dh, t),
				CFrame.new(cx, TOP + dh + (h - dh) / 2, z),
				color
			)
		else
			part(parent, name, Vector3.new(w, h, t), CFrame.new(cx, y, z), color)
		end
	end
	sideX("WallW", cx - w / 2 + t / 2, door == "W")
	sideX("WallE", cx + w / 2 - t / 2, door == "E")
	sideZ("WallN", cz - d / 2 + t / 2, door == "N")
	sideZ("WallS", cz + d / 2 - t / 2, door == "S")
	-- Floor sits a little above the yard so the two never flicker (QA B4).
	part(
		parent,
		"Floor",
		Vector3.new(w - 0.2, 0.3, d - 0.2),
		CFrame.new(cx, TOP + 0.25, cz),
		Color3.fromRGB(150, 120, 90),
		Enum.Material.WoodPlanks
	)
	local inside =
		part(parent, "Ceiling", Vector3.new(w, 1, d), CFrame.new(cx, TOP + h + 0.5, cz), color)
	-- Warm interior light.
	local bulb = part(
		parent,
		"Bulb",
		Vector3.new(0.5, 0.5, 0.5),
		CFrame.new(cx, TOP + h - 1, cz),
		C.Lamp,
		Enum.Material.Neon,
		false
	)
	light(bulb, C.Lamp, math.min(28, math.max(w, d)), 0.6)
	-- Window strips on the outside.
	local lit = if rng:NextNumber() < 0.65 then C.Window else C.WindowDark
	local mat = if lit == C.Window then Enum.Material.Neon else Enum.Material.Glass
	local wy = TOP + math.min(5.5, h * 0.55)
	for _, info in
		{
			{ cx - w / 2 - 0.1, cz, Vector3.new(0.2, 3, d * 0.5), "W" },
			{ cx + w / 2 + 0.1, cz, Vector3.new(0.2, 3, d * 0.5), "E" },
			{ cx, cz - d / 2 - 0.1, Vector3.new(w * 0.5, 3, 0.2), "N" },
			{ cx, cz + d / 2 + 0.1, Vector3.new(w * 0.5, 3, 0.2), "S" },
		}
	do
		if info[4] ~= door then
			part(parent, "Window", info[3], CFrame.new(info[1], wy, info[2]), lit, mat, false)
		end
	end
	return inside
end

local function gable(
	parent: Instance,
	cx: number,
	cz: number,
	w: number,
	d: number,
	baseY: number,
	color: Color3,
	alongX: boolean
)
	local rh = math.min(w, d) * 0.35
	if alongX then
		-- Ridge runs along X; slopes face north and south.
		wedge(
			parent,
			Vector3.new(w + 2, rh, d / 2 + 1),
			CFrame.new(cx, baseY + rh / 2, cz - d / 4 - 0.5),
			color
		)
		wedge(
			parent,
			Vector3.new(w + 2, rh, d / 2 + 1),
			CFrame.new(cx, baseY + rh / 2, cz + d / 4 + 0.5) * CFrame.Angles(0, math.pi, 0),
			color
		)
	else
		wedge(
			parent,
			Vector3.new(d + 2, rh, w / 2 + 1),
			CFrame.new(cx - w / 4 - 0.5, baseY + rh / 2, cz) * CFrame.Angles(0, math.pi / 2, 0),
			color
		)
		wedge(
			parent,
			Vector3.new(d + 2, rh, w / 2 + 1),
			CFrame.new(cx + w / 4 + 0.5, baseY + rh / 2, cz) * CFrame.Angles(0, -math.pi / 2, 0),
			color
		)
	end
end

local function slab(
	parent: Instance,
	bx: number,
	bz: number,
	color: Color3,
	material: Enum.Material
)
	part(
		parent,
		"Lot",
		Vector3.new(BLOCK, 1, BLOCK),
		CFrame.new(bx, TOP - 0.5, bz),
		Color3.fromRGB(120, 122, 128),
		Enum.Material.Concrete
	)
	part(
		parent,
		"Yard",
		Vector3.new(BLOCK - 12, 0.2, BLOCK - 12),
		CFrame.new(bx, TOP + 0.1, bz),
		color,
		material
	)
end

-- Door faces the nearest street edge of the block.
local function doorToward(dx: number, dz: number): string
	if math.abs(dx) > math.abs(dz) then
		return if dx > 0 then "E" else "W"
	end
	return if dz > 0 then "S" else "N"
end

local function house(
	parent: Instance,
	bx: number,
	bz: number,
	ox: number,
	oz: number,
	index: number
)
	local model = Instance.new("Model")
	model.Name = "House" .. index
	local w = rng:NextInteger(20, 28)
	local d = rng:NextInteger(18, 24)
	local h = 11
	local cx, cz = bx + ox, bz + oz
	local door = doorToward(ox, oz)
	local color = HOUSE_COLORS[rng:NextInteger(1, #HOUSE_COLORS)]
	shell(model, cx, cz, w, d, h, door, color)
	chest(model, cx, cz)
	gable(
		model,
		cx,
		cz,
		w,
		d,
		TOP + h + 1,
		if rng:NextNumber() < 0.5 then C.Roof else C.RoofDark,
		door == "N" or door == "S"
	)
	-- Little fence-free front yard tree.
	tree(model, cx + (if ox > 0 then -w / 2 - 6 else w / 2 + 6), cz)
	model.Parent = parent
end

local function residential(parent: Instance, bx: number, bz: number)
	slab(parent, bx, bz, C.Grass, Enum.Material.Grass)
	local n = 0
	for _, ox in { -48, 0, 48 } do
		for _, oz in { -44, 44 } do
			n += 1
			if not (ox == 0 and rng:NextNumber() < 0.3) then
				house(parent, bx, bz, ox, oz, n)
			else
				tree(parent, bx + ox, bz + oz, 1.6)
			end
		end
	end
end

local function mansion(parent: Instance, bx: number, bz: number, index: number)
	slab(parent, bx, bz, C.Grass, Enum.Material.Grass)
	local model = Instance.new("Model")
	model.Name = "Mansion" .. index
	local color = HOUSE_COLORS[rng:NextInteger(1, #HOUSE_COLORS)]
	local door = if bz > 0 then "N" else "S"
	local front = if door == "S" then 1 else -1
	-- Two stacked shells: ground floor walkable, upper floor is a balcony level.
	shell(model, bx, bz, 70, 44, 14, door, color, 10)
	chest(model, bx - 20, bz)
	chest(model, bx + 20, bz)
	-- Upper floor sits on the ground floor's roof. It is scenery for now.
	local upper = Instance.new("Model")
	upper.Name = "Upper"
	shell(upper, bx, bz, 54, 36, 12, "none", color)
	upper:PivotTo(upper:GetPivot() + Vector3.new(0, 15, 0))
	upper.Parent = model
	gable(model, bx, bz, 54, 36, TOP + 15 + 12 + 1, C.RoofDark, true)
	-- Columns at the entrance.
	for _, x in { -8, 8 } do
		local col = part(
			model,
			"Column",
			Vector3.new(16, 2, 2),
			CFrame.new(bx + x, TOP + 8, bz + front * 26) * CFrame.Angles(0, 0, math.rad(90)),
			C.White,
			Enum.Material.Marble
		)
		col.Shape = Enum.PartType.Cylinder
	end
	part(
		model,
		"Porch",
		Vector3.new(24, 1, 8),
		CFrame.new(bx, TOP + 15.5, bz + front * 26),
		C.White,
		Enum.Material.Marble
	)
	-- Pool and garden wall.
	part(
		model,
		"PoolEdge",
		Vector3.new(34, 1, 18),
		CFrame.new(bx, TOP + 0.5, bz - front * 48),
		C.White,
		Enum.Material.Marble
	)
	part(
		model,
		"Pool",
		Vector3.new(30, 0.4, 14),
		CFrame.new(bx, TOP + 1.1, bz - front * 48),
		C.Water,
		Enum.Material.Glass,
		false
	).Transparency =
		0.2
	for _, info in
		{
			{
				Vector3.new(BLOCK - 20, 4, 1),
				CFrame.new(bx, TOP + 2, bz - front * (BLOCK / 2 - 10)),
			},
			{ Vector3.new(1, 4, BLOCK - 20), CFrame.new(bx - (BLOCK / 2 - 10), TOP + 2, bz) },
			{ Vector3.new(1, 4, BLOCK - 20), CFrame.new(bx + (BLOCK / 2 - 10), TOP + 2, bz) },
		}
	do
		part(model, "GardenWall", info[1], info[2], C.White, Enum.Material.Brick)
	end
	for i = 1, 6 do
		tree(model, bx + rng:NextInteger(-64, 64), bz - front * rng:NextInteger(30, 66))
	end
	local plate = part(
		model,
		"SignHost",
		Vector3.new(1, 1, 1),
		CFrame.new(bx, TOP + 32, bz),
		C.White,
		nil,
		false
	)
	plate.Transparency = 1
	sign(plate, "Mansão / Mansion", 260)
	model.Parent = parent
end

local function tower(
	parent: Instance,
	cx: number,
	cz: number,
	w: number,
	d: number,
	floors: number,
	index: number
)
	local model = Instance.new("Model")
	model.Name = "Tower" .. index
	local h = floors * 10
	local color = TOWER_COLORS[rng:NextInteger(1, #TOWER_COLORS)]
	part(
		model,
		"Body",
		Vector3.new(w, h, d),
		CFrame.new(cx, TOP + h / 2, cz),
		color,
		Enum.Material.Concrete
	)
	-- Lobby box at street level so the base reads as a door.
	part(
		model,
		"Lobby",
		Vector3.new(w * 0.4, 8, 0.4),
		CFrame.new(cx, TOP + 4, cz + d / 2 + 0.2),
		C.Window,
		Enum.Material.Neon,
		false
	)
	for f = 1, floors - 1 do
		local y = TOP + f * 10 + 4
		for _, face in { 1, 2, 3, 4 } do
			local lit = rng:NextNumber() < 0.55
			local col = if lit then C.Window else C.WindowDark
			local mat = if lit then Enum.Material.Neon else Enum.Material.Glass
			if face == 1 then
				part(
					model,
					"Win",
					Vector3.new(w - 4, 3.5, 0.3),
					CFrame.new(cx, y, cz + d / 2 + 0.15),
					col,
					mat,
					false
				)
			elseif face == 2 then
				part(
					model,
					"Win",
					Vector3.new(w - 4, 3.5, 0.3),
					CFrame.new(cx, y, cz - d / 2 - 0.15),
					col,
					mat,
					false
				)
			elseif face == 3 then
				part(
					model,
					"Win",
					Vector3.new(0.3, 3.5, d - 4),
					CFrame.new(cx + w / 2 + 0.15, y, cz),
					col,
					mat,
					false
				)
			else
				part(
					model,
					"Win",
					Vector3.new(0.3, 3.5, d - 4),
					CFrame.new(cx - w / 2 - 0.15, y, cz),
					col,
					mat,
					false
				)
			end
		end
	end
	local beacon = part(
		model,
		"Beacon",
		Vector3.new(1.5, 1.5, 1.5),
		CFrame.new(cx, TOP + h + 1, cz),
		Color3.fromRGB(255, 60, 60),
		Enum.Material.Neon,
		false
	)
	beacon.Shape = Enum.PartType.Ball
	model.Parent = parent
end

local function downtown(parent: Instance, bx: number, bz: number, startIndex: number, tall: boolean)
	slab(parent, bx, bz, Color3.fromRGB(100, 102, 108), Enum.Material.Concrete)
	local n = startIndex
	for _, ox in { -38, 38 } do
		for _, oz in { -38, 38 } do
			n += 1
			if rng:NextNumber() < 0.85 then
				local floors = if tall then rng:NextInteger(8, 16) else rng:NextInteger(4, 8)
				tower(
					parent,
					bx + ox,
					bz + oz,
					rng:NextInteger(36, 52),
					rng:NextInteger(36, 52),
					floors,
					n
				)
			else
				tree(parent, bx + ox, bz + oz, 1.5)
			end
		end
	end
end

-- Landmarks: walkable big shells with a sign. Names are generic and original.
local function landmark(
	parent: Instance,
	bx: number,
	bz: number,
	label: string,
	color: Color3,
	roof: Color3,
	w: number,
	d: number,
	h: number
)
	slab(parent, bx, bz, C.Grass, Enum.Material.Grass)
	local model = Instance.new("Model")
	model.Name = (label:match("^[^/]+") or "Landmark"):gsub("%s", "")
	local door = if bz > 0 then "N" else "S"
	shell(model, bx, bz, w, d, h, door, color, 12)
	chest(model, bx - w / 4, bz)
	chest(model, bx + w / 4, bz)
	part(
		model,
		"Band",
		Vector3.new(w + 0.6, 2, d + 0.6),
		CFrame.new(bx, TOP + h - 2, bz),
		roof,
		nil,
		false
	)
	local host = part(
		model,
		"SignHost",
		Vector3.new(1, 1, 1),
		CFrame.new(bx, TOP + h + 4, bz),
		color,
		nil,
		false
	)
	host.Transparency = 1
	sign(host, label, 320)
	for i = 1, 5 do
		tree(
			model,
			bx + rng:NextInteger(-68, 68),
			bz + (if door == "S" then -1 else 1) * rng:NextInteger(50, 68)
		)
	end
	model.Parent = parent
	return model
end

-- Cleber's library gun shop (PropTemplates.GunShop), its front facing east,
-- toward the school's glass door. The counter inside works as a shop.
local function gunShop(parent: Instance, bx: number, bz: number)
	slab(parent, bx, bz, C.Sidewalk, Enum.Material.Concrete)
	local props = ServerStorage:FindFirstChild("PropTemplates")
	local template = props and props:FindFirstChild("GunShop")
	if not template or not template:IsA("Model") then
		warn(
			"[CityBuilder] PropTemplates.GunShop is missing: run tools/inject_props.py after rojo build"
		)
		return
	end
	local model = template:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local box, size = model:GetBoundingBox()
	-- The model's front is its -Z side; a quarter turn points it at +X.
	local turn = CFrame.Angles(0, -math.pi / 2, 0)
	local front = bx + BLOCK / 2 - 8
	local center = Vector3.new(front - size.Z / 2, TOP + 0.2 + size.Y / 2, bz)
	model:PivotTo(CFrame.new(center) * turn * box:ToObjectSpace(model:GetPivot()))
	local counter = model:FindFirstChild("ShopCounter", true)
	if counter and counter:IsA("BasePart") then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ShopPrompt"
		prompt.ActionText = "Loja de armas"
		prompt.ObjectText = "R$"
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.ClickablePrompt = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.Parent = counter
		CollectionService:AddTag(counter, Names.Tags.Shop)
	end
	-- Big name over the roof, the same sign the police station has.
	local host = part(
		model,
		"SignHost",
		Vector3.new(1, 1, 1),
		CFrame.new(center.X, TOP + size.Y + 4, bz),
		C.White,
		nil,
		false
	)
	host.Transparency = 1
	sign(host, "Loja de Armas / Gun Shop", 320)
	model.Parent = parent
	chest(parent, bx - 60, bz - 50)
	chest(parent, bx - 60, bz + 50)
	for _ = 1, 4 do
		tree(parent, bx + rng:NextInteger(-70, -40), bz + rng:NextInteger(-70, 70))
	end
end

local function school(parent: Instance, bx: number, bz: number, label: string, color: Color3)
	local model = landmark(parent, bx, bz, label, color, Color3.fromRGB(30, 30, 30), 100, 50, 16)
	-- Sports court in front.
	local front = if bz > 0 then -1 else 1
	part(
		model,
		"Court",
		Vector3.new(60, 0.3, 34),
		CFrame.new(bx, TOP + 0.25, bz + front * 50),
		Color3.fromRGB(60, 110, 160),
		Enum.Material.SmoothPlastic
	)
	for _, x in { -28, 28 } do
		part(
			model,
			"Hoop",
			Vector3.new(0.6, 10, 0.6),
			CFrame.new(bx + x, TOP + 5, bz + front * 50),
			C.White
		)
	end
	local pole = part(
		model,
		"FlagPole",
		Vector3.new(0.5, 24, 0.5),
		CFrame.new(bx + 44, TOP + 12, bz + front * 30),
		C.White,
		Enum.Material.Metal
	)
	part(
		model,
		"Flag",
		Vector3.new(6, 4, 0.2),
		pole.CFrame * CFrame.new(3, 9, 0),
		color,
		nil,
		false
	)
end

local function park(parent: Instance, bx: number, bz: number, label: string?)
	slab(parent, bx, bz, C.Grass, Enum.Material.Grass)
	local model = Instance.new("Model")
	model.Name = "Park"
	part(
		model,
		"PathA",
		Vector3.new(BLOCK - 12, 0.3, 8),
		CFrame.new(bx, TOP + 0.25, bz),
		Color3.fromRGB(180, 160, 120),
		Enum.Material.Sand
	)
	part(
		model,
		"PathB",
		Vector3.new(8, 0.3, BLOCK - 12),
		CFrame.new(bx, TOP + 0.25, bz),
		Color3.fromRGB(180, 160, 120),
		Enum.Material.Sand
	)
	local basin = part(
		model,
		"Fountain",
		Vector3.new(3, 18, 18),
		CFrame.new(bx, TOP + 1.5, bz) * CFrame.Angles(0, 0, math.rad(90)),
		C.White,
		Enum.Material.Marble
	)
	basin.Shape = Enum.PartType.Cylinder
	local water = part(
		model,
		"Water",
		Vector3.new(0.4, 15, 15),
		CFrame.new(bx, TOP + 3.1, bz) * CFrame.Angles(0, 0, math.rad(90)),
		C.Water,
		Enum.Material.Neon,
		false
	)
	water.Shape = Enum.PartType.Cylinder
	light(water, C.Water, 20, 0.6)
	for i = 1, 14 do
		local x = rng:NextInteger(-70, 70)
		local z = rng:NextInteger(-70, 70)
		if math.abs(x) > 12 and math.abs(z) > 12 then
			tree(model, bx + x, bz + z)
		end
	end
	for _, o in
		{
			Vector3.new(20, 0, 8),
			Vector3.new(-20, 0, -8),
			Vector3.new(8, 0, -24),
			Vector3.new(-8, 0, 24),
		}
	do
		part(
			model,
			"Bench",
			Vector3.new(6, 1, 2),
			CFrame.new(bx + o.X, TOP + 1.5, bz + o.Z),
			Color3.fromRGB(120, 80, 50),
			Enum.Material.Wood
		)
	end
	chest(model, bx + 20, bz + 20)
	chest(model, bx - 20, bz - 20)
	if label then
		local host = part(
			model,
			"SignHost",
			Vector3.new(1, 1, 1),
			CFrame.new(bx, TOP + 10, bz),
			C.White,
			nil,
			false
		)
		host.Transparency = 1
		sign(host, label, 260)
	end
	model.Parent = parent
end

local SHOPS = {
	"Mercado / Market",
	"Padaria / Bakery",
	"Pizzaria / Pizza",
	"Sorveteria / Ice cream",
	"Loja de brinquedos / Toy shop",
	"Lanchonete / Snack bar",
	"Farmácia / Pharmacy",
	"Livraria / Bookshop",
}
local shopIndex = 0

local function shops(parent: Instance, bx: number, bz: number)
	slab(parent, bx, bz, Color3.fromRGB(100, 102, 108), Enum.Material.Concrete)
	local colors = {
		Color3.fromRGB(220, 90, 70),
		Color3.fromRGB(70, 150, 200),
		Color3.fromRGB(240, 190, 60),
		Color3.fromRGB(110, 190, 110),
	}
	for i, ox in { -48, 0, 48 } do
		for _, oz in { -46, 46 } do
			shopIndex += 1
			local model = Instance.new("Model")
			model.Name = "Shop" .. shopIndex
			local door = if oz > 0 then "S" else "N"
			local color = HOUSE_COLORS[rng:NextInteger(1, #HOUSE_COLORS)]
			shell(model, bx + ox, bz + oz, 36, 28, 13, door, color, 10)
			chest(model, bx + ox, bz + oz)
			local awn = colors[(shopIndex % #colors) + 1]
			local dir = if door == "S" then 1 else -1
			part(
				model,
				"Awning",
				Vector3.new(30, 0.6, 5),
				CFrame.new(bx + ox, TOP + 10, bz + oz + dir * 16.5),
				awn,
				nil,
				false
			)
			local host = part(
				model,
				"SignHost",
				Vector3.new(1, 1, 1),
				CFrame.new(bx + ox, TOP + 15, bz + oz + dir * 14),
				awn,
				nil,
				false
			)
			host.Transparency = 1
			sign(host, SHOPS[(shopIndex - 1) % #SHOPS + 1], 120)
			model.Parent = parent
		end
	end
end

local function roads(parent: Instance)
	local extent = (HALF_GRID + 0.5) * PITCH
	local length = extent * 2 + ROAD
	for k = -HALF_GRID - 1, HALF_GRID do
		local c = (k + 0.5) * PITCH
		-- Center lines along each road. The asphalt is the baseplate.
		part(
			parent,
			"LineZ",
			Vector3.new(0.6, 0.1, length),
			CFrame.new(c, 0.06, 0),
			C.Line,
			Enum.Material.Neon,
			false
		)
		part(
			parent,
			"LineX",
			Vector3.new(length, 0.1, 0.6),
			CFrame.new(0, 0.06, c),
			C.Line,
			Enum.Material.Neon,
			false
		)
	end
	-- Lamp at every intersection, on a corner so cars and zombies pass.
	for i = -HALF_GRID - 1, HALF_GRID do
		for j = -HALF_GRID - 1, HALF_GRID do
			local x = (i + 0.5) * PITCH + ROAD / 2 + 2
			local z = (j + 0.5) * PITCH + ROAD / 2 + 2
			part(
				parent,
				"LampPole",
				Vector3.new(0.6, 14, 0.6),
				CFrame.new(x, TOP + 7, z),
				Color3.fromRGB(30, 30, 34),
				Enum.Material.Metal
			)
			local bulb = part(
				parent,
				"LampBulb",
				Vector3.new(2, 1, 2),
				CFrame.new(x, TOP + 14.5, z),
				C.Lamp,
				Enum.Material.Neon,
				false
			)
			light(bulb, C.Lamp, 50, 1.2)
		end
	end
	-- A tree line at the city edge so the world has an end.
	local edge = extent + ROAD + 40
	for t = -edge, edge, 36 do
		tree(parent, t, edge, 2)
		tree(parent, t, -edge, 2)
		tree(parent, edge, t, 2)
		tree(parent, -edge, t, 2)
	end
end

local function zombieSpawns(parent: Instance)
	for _, item in Balance.EdgeSpawns do
		local id = item.id
		local pos = Vector3.new(item.x, 3, item.z)
		local marker = part(
			parent,
			id .. "Spawn",
			Vector3.new(1, 1, 1),
			CFrame.new(pos),
			Color3.fromRGB(120, 20, 30),
			nil,
			false
		)
		marker.Transparency = 1
		marker:SetAttribute("EntranceId", id)
		CollectionService:AddTag(marker, Names.Tags.Entrance)
		local glow = part(
			parent,
			id .. "Glow",
			Vector3.new(10, 0.2, 10),
			CFrame.new(item.x, 0.15, item.z),
			Color3.fromRGB(40, 80, 50),
			Enum.Material.SmoothPlastic,
			false
		)
		glow.Transparency = 1
	end
end

-- Block plan. (0,0) is the defended school, built by SchoolBuilder.
local function planFor(i: number, j: number): string
	local fixed: { [string]: string } = {
		["0,1"] = "Plaza",
		["1,0"] = "Hospital",
		-- Cleber's gun shop sits across the street from the school door (2026-12-14).
		["-1,0"] = "GunShop",
		["-1,1"] = "Police",
		["0,-1"] = "Mall",
		["2,2"] = "SchoolA",
		["-3,1"] = "SchoolB",
		["2,-3"] = "SchoolC",
		["-2,-2"] = "Fire",
		["3,0"] = "Park",
		["-1,3"] = "Park",
		["0,-3"] = "Shops",
		["2,1"] = "Shops",
		["-2,2"] = "Shops",
		["-4,-4"] = "Mansion",
		["4,4"] = "Mansion",
		["-4,4"] = "Mansion",
		["4,-4"] = "Mansion",
		["4,1"] = "Mansion",
		["-4,-1"] = "Mansion",
		["1,-4"] = "Mansion",
		["-1,4"] = "Mansion",
	}
	local key = i .. "," .. j
	if fixed[key] then
		return fixed[key]
	end
	local d = math.max(math.abs(i), math.abs(j))
	if d <= 1 then
		return "Downtown"
	end
	if d == 2 then
		return if rng:NextNumber() < 0.5 then "Midtown" else "Houses"
	end
	return if rng:NextNumber() < 0.12 then "Park" else "Houses"
end

local function applyNight()
	-- Early night, bright enough for kids to read the streets.
	Lighting.ClockTime = 19.6
	-- Technology is not writable from a game script; setting it aborted the night loop.
	Lighting.Brightness = 2
	if not Lighting:FindFirstChild("NightAtmosphere") then
		local atmo = Instance.new("Atmosphere")
		atmo.Name = "NightAtmosphere"
		atmo.Density = 0.35
		atmo.Offset = 0.2
		atmo.Color = Color3.fromRGB(150, 170, 210)
		atmo.Decay = Color3.fromRGB(50, 60, 90)
		atmo.Glare = 0
		atmo.Haze = 1.4
		atmo.Parent = Lighting
	end
	if not Lighting:FindFirstChild("NightBloom") then
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "NightBloom"
		bloom.Intensity = 0.6
		bloom.Size = 20
		bloom.Threshold = 0.95
		bloom.Parent = Lighting
	end
	Lighting.ExposureCompensation = 0.3
	Lighting.Ambient = Color3.fromRGB(130, 136, 165)
	Lighting.OutdoorAmbient = Color3.fromRGB(135, 142, 175)
	Lighting.FogColor = Color3.fromRGB(40, 46, 70)
	Lighting.FogStart = 300
	Lighting.FogEnd = 1400
end

local built = false

local function refillChests(root: Instance)
	for _, inst in CollectionService:GetTagged(Names.Tags.Crate) do
		if
			inst:IsA("BasePart")
			and inst:GetAttribute("CityChest") == true
			and inst:IsDescendantOf(root)
		then
			inst:SetAttribute("Opened", false)
			inst.Color = Color3.fromRGB(120, 76, 40)
			local prompt = inst:FindFirstChild("CratePrompt")
			if prompt and prompt:IsA("ProximityPrompt") then
				prompt.Enabled = true
			end
		end
	end
end

-- Chests fill up again at the start of each truce (Cleber, 2026-12-14).
function CityBuilder.refill()
	local existing = Workspace:FindFirstChild("City")
	if existing then
		refillChests(existing)
	end
end

function CityBuilder.ensure()
	applyNight()
	local existing = Workspace:FindFirstChild("City")
	if built and existing then
		refillChests(existing)
		return
	end
	built = true
	local old = Workspace:FindFirstChild("City")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "City"
	roads(root)
	local towers, mansions = 0, 0
	for i = -HALF_GRID, HALF_GRID do
		for j = -HALF_GRID, HALF_GRID do
			if i == 0 and j == 0 then
				continue
			end
			local bx, bz = i * PITCH, j * PITCH
			local block = Instance.new("Folder")
			block.Name = string.format("Block_%d_%d", i, j)
			local plan = planFor(i, j)
			if plan == "Houses" then
				residential(block, bx, bz)
			elseif plan == "Downtown" then
				downtown(block, bx, bz, towers, true)
				towers += 4
			elseif plan == "Midtown" then
				downtown(block, bx, bz, towers, false)
				towers += 4
			elseif plan == "Mansion" then
				mansions += 1
				mansion(block, bx, bz, mansions)
			elseif plan == "Park" then
				park(block, bx, bz, nil)
			elseif plan == "Plaza" then
				park(block, bx, bz, "Praça " .. CITY_NAME .. " / " .. CITY_NAME .. " Square")
			elseif plan == "Shops" or plan == "Mall" then
				shops(block, bx, bz)
			elseif plan == "Hospital" then
				landmark(
					block,
					bx,
					bz,
					"Hospital",
					C.White,
					Color3.fromRGB(200, 40, 40),
					110,
					70,
					24
				)
			elseif plan == "GunShop" then
				gunShop(block, bx, bz)
			elseif plan == "Police" then
				landmark(
					block,
					bx,
					bz,
					"Polícia / Police",
					Color3.fromRGB(200, 210, 230),
					Color3.fromRGB(30, 60, 160),
					80,
					50,
					16
				)
			elseif plan == "Fire" then
				landmark(
					block,
					bx,
					bz,
					"Bombeiros / Fire station",
					Color3.fromRGB(230, 220, 210),
					Color3.fromRGB(200, 40, 30),
					80,
					50,
					18
				)
			elseif plan == "SchoolA" then
				school(block, bx, bz, "Escola do Lago / Lake School", Color3.fromRGB(60, 120, 200))
			elseif plan == "SchoolB" then
				school(
					block,
					bx,
					bz,
					"Escola das Flores / Flower School",
					Color3.fromRGB(230, 150, 40)
				)
			elseif plan == "SchoolC" then
				school(block, bx, bz, "Escola da Colina / Hill School", Color3.fromRGB(70, 160, 90))
			end
			block.Parent = root
		end
	end
	zombieSpawns(root)
	root.Parent = Workspace
	local count = 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			count += 1
		end
	end
	print(string.format("[Bears Bootcamp] city %s built: %d parts", CITY_NAME, count))
end

function CityBuilder.halfSize(): number
	return (HALF_GRID + 0.5) * PITCH + ROAD
end

return CityBuilder
