--!strict
--[[
	A generic neighborhood church: white walls, a dark roof, a bell.
	No name on the building and no copy of a real church.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local ChurchBuilder = {}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local block = Instance.new("Part")
	block.Name = name
	block.Anchored = true
	block.Size = size
	block.CFrame = cf
	block.Color = color
	block.Material = material or Enum.Material.SmoothPlastic
	block.TopSurface = Enum.SurfaceType.Smooth
	block.BottomSurface = Enum.SurfaceType.Smooth
	block.Parent = parent
	return block
end

function ChurchBuilder.build()
	local existing = Workspace:FindFirstChild(Names.Church)
	if existing then
		return
	end
	local origin = Balance.ChurchOrigin
	local root = Instance.new("Folder")
	root.Name = Names.Church

	local ground = part(
		root,
		"Ground",
		Vector3.new(100, 1, 80),
		CFrame.new(origin + Vector3.new(0, 0.5, 0)),
		Color3.fromRGB(186, 176, 158),
		Enum.Material.Cobblestone
	)
	ground.CanCollide = true

	local wallColor = Color3.fromRGB(236, 232, 224)
	local roofColor = Color3.fromRGB(48, 42, 46)
	local y = origin.Y + 1
	-- Nave walls with a door gap on the west side. No sign.
	part(
		root,
		"WallNorth",
		Vector3.new(64, 14, 2),
		CFrame.new(origin + Vector3.new(0, y + 7, -24)),
		wallColor
	)
	part(
		root,
		"WallSouth",
		Vector3.new(64, 14, 2),
		CFrame.new(origin + Vector3.new(0, y + 7, 24)),
		wallColor
	)
	part(
		root,
		"WallEast",
		Vector3.new(2, 14, 48),
		CFrame.new(origin + Vector3.new(32, y + 7, 0)),
		wallColor
	)
	part(
		root,
		"WallWestHigh",
		Vector3.new(2, 6, 48),
		CFrame.new(origin + Vector3.new(-32, y + 11, 0)),
		wallColor
	)
	part(
		root,
		"WallWestLeft",
		Vector3.new(2, 8, 16),
		CFrame.new(origin + Vector3.new(-32, y + 4, -16)),
		wallColor
	)
	part(
		root,
		"WallWestRight",
		Vector3.new(2, 8, 16),
		CFrame.new(origin + Vector3.new(-32, y + 4, 16)),
		wallColor
	)

	local roof = Instance.new("WedgePart")
	roof.Name = "Roof"
	roof.Anchored = true
	roof.Size = Vector3.new(50, 8, 34)
	roof.CFrame = CFrame.new(origin + Vector3.new(0, y + 18, 0)) * CFrame.Angles(0, math.pi / 2, 0)
	roof.Color = roofColor
	roof.Material = Enum.Material.Slate
	roof.Parent = root

	-- A plain steeple and a bell. Not a landmark anyone would name.
	part(
		root,
		"Steeple",
		Vector3.new(8, 18, 8),
		CFrame.new(origin + Vector3.new(-24, y + 16, 0)),
		wallColor
	)
	local cap = Instance.new("WedgePart")
	cap.Name = "SteepleCap"
	cap.Anchored = true
	cap.Size = Vector3.new(8, 6, 8)
	cap.CFrame = CFrame.new(origin + Vector3.new(-24, y + 28, 0))
	cap.Color = roofColor
	cap.Parent = root
	local bell = part(
		root,
		"Bell",
		Vector3.new(2.2, 2.2, 2.2),
		CFrame.new(origin + Vector3.new(0, y + 6, 0)),
		Color3.fromRGB(196, 30, 58),
		Enum.Material.SmoothPlastic
	)
	bell.Shape = Enum.PartType.Ball
	bell:SetAttribute("Site", "church")
	bell:SetAttribute("Approach", Vector3.new(origin.X, 1, origin.Z + 10))
	CollectionService:AddTag(bell, Names.Tags.Trophy)

	for index, side in { -10, 10 } do
		local window = part(
			root,
			"Window" .. tostring(index),
			Vector3.new(4, 6, 0.4),
			CFrame.new(origin + Vector3.new(side, y + 7, -23.2)),
			Color3.fromRGB(255, 214, 140),
			Enum.Material.Neon
		)
		window.CanCollide = false
	end

	local function entrance(id: string, offset: Vector3)
		local pad = part(
			root,
			"Spawn" .. id,
			Vector3.new(6, 1, 6),
			CFrame.new(origin + offset),
			Color3.fromRGB(90, 90, 96)
		)
		pad.CanCollide = false
		pad.Transparency = 1
		pad:SetAttribute("EntranceId", id)
		pad:SetAttribute("Site", "church")
		CollectionService:AddTag(pad, Names.Tags.Entrance)
	end
	entrance("ChurchWest", Vector3.new(-62, 4, -18))
	entrance("ChurchEast", Vector3.new(62, 4, 18))

	local spawn = part(
		root,
		"ChurchSpawn",
		Vector3.new(6, 1, 6),
		CFrame.new(origin + Vector3.new(-18, 3, 8)),
		Color3.fromRGB(245, 245, 245)
	)
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn:SetAttribute("Site", "church")
	CollectionService:AddTag(spawn, Names.Tags.Spawn)

	root.Parent = Workspace
	print("[Bears Bootcamp] neighborhood church built")
end

return ChurchBuilder
