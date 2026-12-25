--!strict
--[[
	Cycle 6 item 3: the courtyard (finale arena) as a school yard at night,
	from simple original parts: covered walkway, benches, two trees on the
	planters, a painted court with a hoop, a bicycle rack, the campfire stage
	with two tents and string lights, a flagpole, recycling bins and a soft
	moonlight. Positions come from Act1Dressing.courtyardPlan (pure, checked
	by Lune against routes, wave lanes, doors and gameplay points).
	Decoration only: thin/soft parts do not collide or block raycasts.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CampaignShared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Campaign")
local Layout = require(CampaignShared:WaitForChild("Act1Layout"))
local Dressing = require(CampaignShared:WaitForChild("Act1Dressing"))

local CourtyardDecor = {}

local O = Layout.Origin

export type Counts = { parts: number, lights: number }
local counts: Counts = { parts = 0, lights = 0 }

local function world(x: number, z: number, y: number): Vector3
	return Vector3.new(O.x + x, O.y + y, O.z + z)
end

local function mat(name: string): Enum.Material
	local ok, value = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	if ok and typeof(value) == "EnumItem" then
		return value :: Enum.Material
	end
	return Enum.Material.SmoothPlastic
end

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

local function soft(p: BasePart): BasePart
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function light(host: BasePart, range: number, brightness: number, color: Color3)
	local l = Instance.new("PointLight")
	l.Range = range
	l.Brightness = brightness
	l.Color = color
	l.Shadows = false
	l.Parent = host
	counts.lights += 1
end

local WOOD = Color3.fromRGB(150, 104, 62)
local METAL = Color3.fromRGB(70, 74, 80)
local WARM = Color3.fromRGB(255, 196, 130)

local function facing(p: Dressing.Prop, y: number): CFrame
	local pos = world(p.x, p.z, y)
	return CFrame.lookAt(pos, pos + Vector3.new(p.nx, 0, p.nz))
end

local function vertical(height: number, d: number): Vector3
	return Vector3.new(height, d, d)
end
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function bench(p: Dressing.Prop, parent: Instance)
	local base = facing(p, 0)
	part(
		"BancoAssento",
		Vector3.new(5, 0.3, 1.4),
		base * CFrame.new(0, 1.4, 0),
		WOOD,
		parent,
		mat("WoodPlanks")
	)
	soft(
		part(
			"BancoEncosto",
			Vector3.new(5, 1.1, 0.25),
			base * CFrame.new(0, 2.3, 0.6) * CFrame.Angles(math.rad(-10), 0, 0),
			WOOD,
			parent,
			mat("WoodPlanks")
		)
	)
	for _, sx in { -2.1, 2.1 } do
		soft(
			part(
				"BancoPe",
				Vector3.new(0.3, 1.25, 1.3),
				base * CFrame.new(sx, 0.62, 0),
				METAL,
				parent,
				mat("Metal")
			)
		)
	end
end

local function bikeRack(p: Dressing.Prop, parent: Instance)
	local base = facing(p, 0)
	-- The rack runs across the facing direction; bikes park facing the wall.
	part(
		"Bicicletario",
		Vector3.new(7, 0.3, 0.3),
		base * CFrame.new(0, 0.15, 0),
		METAL,
		parent,
		mat("Metal")
	)
	for i = 0, 3 do
		soft(
			part(
				"BicicletarioArco",
				Vector3.new(0.2, 1.6, 0.2),
				base * CFrame.new(-3 + i * 2, 0.95, 0),
				METAL,
				parent
			)
		)
	end
	local colors =
		{ Color3.fromRGB(200, 60, 60), Color3.fromRGB(60, 120, 210), Color3.fromRGB(250, 190, 40) }
	for i, x in { -2, 0, 2 } do
		local bike = base * CFrame.new(x, 0, 1.2)
		for _, dz in { -1.1, 1.1 } do
			local wheel = soft(
				part(
					"Roda",
					Vector3.new(0.15, 1.8, 1.8),
					bike * CFrame.new(0, 0.9, dz),
					Color3.fromRGB(30, 30, 32),
					parent
				)
			)
			wheel.Shape = Enum.PartType.Cylinder
		end
		soft(
			part(
				"Quadro",
				Vector3.new(0.18, 0.18, 2.2),
				bike * CFrame.new(0, 1.35, 0),
				colors[i],
				parent,
				mat("Metal")
			)
		)
		soft(
			part(
				"Selim",
				Vector3.new(0.35, 0.15, 0.7),
				bike * CFrame.new(0, 1.85, 0.5),
				Color3.fromRGB(30, 30, 32),
				parent
			)
		)
		soft(
			part(
				"Guidao",
				Vector3.new(1.1, 0.12, 0.12),
				bike * CFrame.new(0, 1.95, -0.9),
				METAL,
				parent
			)
		)
	end
end

local function flagpole(p: Dressing.Prop, parent: Instance)
	local base = facing(p, 0)
	part(
		"BandeiraBase",
		Vector3.new(2, 0.6, 2),
		base * CFrame.new(0, 0.3, 0),
		Color3.fromRGB(150, 150, 146),
		parent,
		mat("Concrete")
	)
	local pole = part(
		"Mastro",
		vertical(14, 0.35),
		base * CFrame.new(0, 7.6, 0) * UPRIGHT,
		Color3.fromRGB(200, 200, 205),
		parent,
		mat("Metal")
	)
	pole.Shape = Enum.PartType.Cylinder
	-- The school flag: blue cloth with a yellow sun (original, no real flag).
	local flag = soft(
		part(
			"Bandeira",
			Vector3.new(3.6, 2.2, 0.08),
			base * CFrame.new(1.95, 13.2, 0),
			Color3.fromRGB(40, 90, 180),
			parent,
			mat("Fabric")
		)
	)
	local sun = soft(
		part(
			"BandeiraSol",
			Vector3.new(0.14, 1.1, 1.1),
			flag.CFrame * CFrame.Angles(0, math.rad(90), 0),
			Color3.fromRGB(250, 200, 50),
			parent
		)
	)
	sun.Shape = Enum.PartType.Cylinder
end

local function bin(p: Dressing.Prop, parent: Instance, index: number)
	local colors =
		{ Color3.fromRGB(50, 140, 70), Color3.fromRGB(50, 100, 190), Color3.fromRGB(220, 170, 40) }
	local base = facing(p, 0)
	local body = part(
		"Lixeira",
		vertical(2.4, 1.4),
		base * CFrame.new(0, 1.2, 0) * UPRIGHT,
		colors[index % 3 + 1],
		parent
	)
	body.Shape = Enum.PartType.Cylinder
	local lid = soft(
		part(
			"LixeiraTampa",
			vertical(0.2, 1.55),
			base * CFrame.new(0, 2.5, 0) * UPRIGHT,
			Color3.fromRGB(40, 40, 44),
			parent
		)
	)
	lid.Shape = Enum.PartType.Cylinder
end

local function hoop(p: Dressing.Prop, parent: Instance)
	local base = facing(p, 0)
	local pole = part(
		"CestaPoste",
		vertical(10, 0.4),
		base * CFrame.new(0, 5, 0) * UPRIGHT,
		METAL,
		parent,
		mat("Metal")
	)
	pole.Shape = Enum.PartType.Cylinder
	soft(
		part(
			"CestaBraco",
			Vector3.new(0.25, 0.25, 1.4),
			base * CFrame.new(0, 9.5, -0.7),
			METAL,
			parent
		)
	)
	soft(
		part(
			"Tabela",
			Vector3.new(4, 2.8, 0.15),
			base * CFrame.new(0, 10, -1.45),
			Color3.fromRGB(235, 235, 235),
			parent
		)
	)
	soft(
		part(
			"TabelaQuadro",
			Vector3.new(1.6, 1.1, 0.05),
			base * CFrame.new(0, 9.6, -1.55),
			Color3.fromRGB(230, 90, 40),
			parent
		)
	)
	-- Rim: four thin orange bars around a 1.4-stud square.
	local rim = base * CFrame.new(0, 9, -2.3)
	local orange = Color3.fromRGB(240, 110, 30)
	soft(part("Aro", Vector3.new(1.4, 0.1, 0.1), rim * CFrame.new(0, 0, -0.65), orange, parent))
	soft(part("Aro", Vector3.new(1.4, 0.1, 0.1), rim * CFrame.new(0, 0, 0.65), orange, parent))
	soft(part("Aro", Vector3.new(0.1, 0.1, 1.4), rim * CFrame.new(-0.65, 0, 0), orange, parent))
	soft(part("Aro", Vector3.new(0.1, 0.1, 1.4), rim * CFrame.new(0.65, 0, 0), orange, parent))
end

local function walkwayPost(p: Dressing.Prop, parent: Instance, roofY: number)
	part(
		"CoberturaPoste",
		Vector3.new(0.5, roofY, 0.5),
		CFrame.new(world(p.x, p.z, roofY / 2)),
		METAL,
		parent,
		mat("Metal")
	)
end

local function court(c: { x0: number, z0: number, x1: number, z1: number }, parent: Instance)
	local cx, cz = (c.x0 + c.x1) / 2, (c.z0 + c.z1) / 2
	local w, d = c.x1 - c.x0, c.z1 - c.z0
	soft(
		part(
			"Quadra",
			Vector3.new(w, 0.04, d),
			CFrame.new(world(cx, cz, 0.02)),
			Color3.fromRGB(64, 104, 130),
			parent
		)
	)
	local white = Color3.fromRGB(235, 235, 230)
	local t = 0.3
	soft(
		part(
			"QuadraLinha",
			Vector3.new(w, 0.03, t),
			CFrame.new(world(cx, c.z0 + t / 2, 0.055)),
			white,
			parent
		)
	)
	soft(
		part(
			"QuadraLinha",
			Vector3.new(w, 0.03, t),
			CFrame.new(world(cx, c.z1 - t / 2, 0.055)),
			white,
			parent
		)
	)
	soft(
		part(
			"QuadraLinha",
			Vector3.new(t, 0.03, d),
			CFrame.new(world(c.x0 + t / 2, cz, 0.055)),
			white,
			parent
		)
	)
	soft(
		part(
			"QuadraLinha",
			Vector3.new(t, 0.03, d),
			CFrame.new(world(c.x1 - t / 2, cz, 0.055)),
			white,
			parent
		)
	)
	soft(
		part(
			"QuadraLinha",
			Vector3.new(t, 0.03, d),
			CFrame.new(world(cx, cz, 0.055)),
			white,
			parent
		)
	)
	-- Centre circle as a flat white disc with a court-coloured middle.
	local ring = soft(
		part(
			"QuadraCirculo",
			Vector3.new(0.03, 6, 6),
			CFrame.new(world(cx, cz, 0.05)) * UPRIGHT,
			white,
			parent
		)
	)
	ring.Shape = Enum.PartType.Cylinder
	local inner = soft(
		part(
			"QuadraCirculo",
			Vector3.new(0.035, 5.4, 5.4),
			CFrame.new(world(cx, cz, 0.052)) * UPRIGHT,
			Color3.fromRGB(64, 104, 130),
			parent
		)
	)
	inner.Shape = Enum.PartType.Cylinder
end

local function tree(t: { number }, parent: Instance, index: number)
	local x, z, top = t[1], t[2], t[3]
	soft(
		part(
			"Terra",
			Vector3.new(15.2, 0.2, 3.2),
			CFrame.new(world(x, z, top + 0.1)),
			Color3.fromRGB(70, 110, 52),
			parent,
			mat("Grass")
		)
	)
	local trunk = soft(
		part(
			"Tronco",
			vertical(6, 0.9),
			CFrame.new(world(x, z, top + 3)) * UPRIGHT,
			Color3.fromRGB(96, 66, 42),
			parent,
			mat("Wood")
		)
	)
	trunk.Shape = Enum.PartType.Cylinder
	local greens = { Color3.fromRGB(46, 96, 54), Color3.fromRGB(58, 110, 60) }
	for k, c in { { 0, 7.2, 0, 6 }, { 1.2, 9, 0.6, 4.6 }, { -1.3, 8.6, -0.5, 4 } } do
		local ball = soft(
			part(
				"Copa",
				Vector3.new(c[4], c[4], c[4]),
				CFrame.new(world(x + c[1], z + c[3], top + c[2])),
				greens[(index + k) % 2 + 1],
				parent,
				mat("Grass")
			)
		)
		ball.Shape = Enum.PartType.Ball
	end
end

-- Campfire, two tents and string lights on the campfire stage.
local function stage(c: { [string]: any }, parent: Instance)
	local top = c.sy
	local x0, x1 = c.x - c.sx / 2 + 0.8, c.x + c.sx / 2 - 0.8
	local z0, z1 = c.z - c.sz / 2 + 0.8, c.z + c.sz / 2 - 0.8
	-- Campfire: two crossed logs, a stone ring, a soft flame and a warm light.
	local fx, fz = c.x, c.z - 2
	for _, a in { 30, -30 } do
		local log = soft(
			part(
				"Lenha",
				Vector3.new(2.4, 0.45, 0.45),
				CFrame.new(world(fx, fz, top + 0.3)) * CFrame.Angles(0, math.rad(a), 0),
				Color3.fromRGB(90, 60, 36),
				parent,
				mat("Wood")
			)
		)
		log.Shape = Enum.PartType.Cylinder
	end
	local ring = soft(
		part(
			"Pedras",
			vertical(0.3, 3.2),
			CFrame.new(world(fx, fz, top + 0.15)) * UPRIGHT,
			Color3.fromRGB(110, 108, 104),
			parent,
			mat("Slate")
		)
	)
	ring.Shape = Enum.PartType.Cylinder
	local flame = soft(
		part(
			"Chama",
			Vector3.new(0.9, 1.4, 0.9),
			CFrame.new(world(fx, fz, top + 1.1)),
			Color3.fromRGB(255, 150, 60),
			parent,
			Enum.Material.Neon
		)
	)
	flame.Shape = Enum.PartType.Ball
	flame.Transparency = 0.2
	light(flame, 22, 1.3, Color3.fromRGB(255, 160, 80))
	-- Tents along the back edge.
	for i, tx in { c.x - 6, c.x + 6 } do
		local cloth = if i == 1 then Color3.fromRGB(60, 130, 90) else Color3.fromRGB(210, 110, 50)
		local base = CFrame.new(world(tx, z1 - 2.2, top + 1.6))
		for _, side in { -1, 1 } do
			local w = Instance.new("WedgePart")
			w.Name = "Barraca"
			w.Anchored = true
			w.CanCollide = false
			w.CanQuery = false
			w.CanTouch = false
			w.CastShadow = false
			w.Size = Vector3.new(4, 3.2, 2)
			w.CFrame = base * CFrame.new(side, 0, 0) * CFrame.Angles(0, math.rad(-90 * side), 0)
			w.Color = cloth
			w.Material = mat("Fabric")
			w.Parent = parent
			counts.parts += 1
		end
	end
	-- String lights between four corner poles (front and back runs).
	local poleH = 6
	for _, px in { x0, x1 } do
		for _, pz in { z0, z1 } do
			soft(
				part(
					"VaralPoste",
					Vector3.new(0.25, poleH, 0.25),
					CFrame.new(world(px, pz, top + poleH / 2)),
					METAL,
					parent
				)
			)
		end
	end
	local bulbs = {
		Color3.fromRGB(255, 200, 120),
		Color3.fromRGB(255, 140, 90),
		Color3.fromRGB(140, 200, 255),
		Color3.fromRGB(180, 240, 140),
	}
	for _, pz in { z0, z1 } do
		local y = top + poleH - 0.4
		soft(
			part(
				"VaralFio",
				Vector3.new(x1 - x0, 0.06, 0.06),
				CFrame.new(world(c.x, pz, y)),
				Color3.fromRGB(30, 30, 30),
				parent
			)
		)
		local n = math.floor((x1 - x0) / 2.4)
		for k = 1, n - 1 do
			local bx = x0 + k * (x1 - x0) / n
			local sag = math.sin(math.pi * k / n) * 0.6
			local bulb = soft(
				part(
					"Lampada",
					Vector3.new(0.35, 0.35, 0.35),
					CFrame.new(world(bx, pz, y - 0.25 - sag)),
					bulbs[k % #bulbs + 1],
					parent,
					Enum.Material.Neon
				)
			)
			bulb.Shape = Enum.PartType.Ball
			if k == math.floor(n / 2) then
				light(bulb, 16, 0.8, WARM)
			end
		end
	end
end

function CourtyardDecor.build(parent: Instance): Counts
	counts = { parts = 0, lights = 0 }
	local folder = Instance.new("Folder")
	folder.Name = "Patio"
	local plan = Dressing.courtyardPlan(Layout)
	local bins = 0
	for _, p in plan.props do
		if p.kind == "banco" then
			bench(p, folder)
		elseif p.kind == "bicicletario" then
			bikeRack(p, folder)
		elseif p.kind == "bandeira" then
			flagpole(p, folder)
		elseif p.kind == "lixeira" then
			bins += 1
			bin(p, folder, bins)
		elseif p.kind == "cesta" then
			hoop(p, folder)
		elseif p.kind == "coberturaPoste" then
			walkwayPost(p, folder, plan.roof.y)
		end
	end
	local r = plan.roof
	soft(
		part(
			"Cobertura",
			Vector3.new(r.x1 - r.x0, 0.4, r.z1 - r.z0),
			CFrame.new(world((r.x0 + r.x1) / 2, (r.z0 + r.z1) / 2, r.y + 0.2)),
			Color3.fromRGB(70, 120, 96),
			folder,
			mat("CorrugatedSteel")
		)
	)
	court(plan.court, folder)
	for index, t in plan.trees do
		tree(t, folder, index)
	end
	for _, c in Layout.Cover do
		if c.name == "PalcoFogueira" then
			stage(c :: any, folder)
		end
	end
	-- Soft moonlight high over the yard (cool, no shadows).
	for _, m in plan.moons do
		local moon = soft(
			part(
				"Luar",
				Vector3.new(1, 1, 1),
				CFrame.new(world(m[1], m[2], m[3])),
				Color3.new(0, 0, 0),
				folder
			)
		)
		moon.Transparency = 1
		light(moon, 60, 0.45, Color3.fromRGB(160, 180, 235))
	end
	folder.Parent = parent
	return counts
end

return CourtyardDecor
