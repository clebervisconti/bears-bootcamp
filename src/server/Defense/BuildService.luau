--!strict
--[[
	Pieces from crates. Player cover is anchored, 80 health, grid-snapped.
	Barricades snap to door and window markers.
]]

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local CollisionGroups = require(script.Parent.CollisionGroups)
local PlayerState = require(script.Parent.PlayerState)
local Toast = require(script.Parent.Toast)

local Placement = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Defense"):WaitForChild("Placement")
)

local BuildService = {}

local PIECES = {
	WoodDoor = true,
	MetalDoor = true,
	StoneWall = true,
	Stairs = true,
	Trap = true,
	BearPost = true,
}

-- 2000 also covers the campaign greybox near z 1400; Placement still checks pads.
local function finite(v: Vector3): boolean
	return v.X == v.X
		and v.Y == v.Y
		and v.Z == v.Z
		and math.abs(v.X) < 2000
		and math.abs(v.Z) < 2000
end

local function rootPos(player: Player): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function coverFolder(): Folder
	local existing = Workspace:FindFirstChild(Names.Cover)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = Names.Cover
	folder.Parent = Workspace
	return folder
end

local function hookCrate(box: Instance)
	if not box:IsA("BasePart") then
		return
	end
	local kept = false
	for _, child in box:GetChildren() do
		if child:IsA("ProximityPrompt") and child.Name == "CratePrompt" then
			if kept then
				child:Destroy()
			else
				kept = true
				child.MaxActivationDistance = 10
			end
		end
	end
	local prompt = box:FindFirstChild("CratePrompt")
	if not prompt or not prompt:IsA("ProximityPrompt") then
		return
	end
	prompt.Triggered:Connect(function(player)
		if box:GetAttribute("Opened") == true then
			return
		end
		local pos = rootPos(player)
		if not pos or (pos - box.Position).Magnitude > 12 then
			return
		end
		local rec = PlayerState.get(player)
		if not rec or rec.downed or rec.finished then
			return
		end
		box:SetAttribute("Opened", true)
		prompt.Enabled = false
		box.Color = Color3.fromRGB(90, 90, 90)
		local fixed = box:GetAttribute("FixedMaterial")
		local material = if typeof(fixed) == "string" then fixed else Balance.rollMaterial()
		local amount = box:GetAttribute("Pieces")
		if typeof(amount) ~= "number" then
			amount = Balance.ChestAmount
		end
		if material == "Trap" then
			amount = Balance.ChestTrapAmount
		end
		-- Courtyard chests are one shared pile. A builder role does not double them.
		if player:GetAttribute("Role") == "Builder" and box:GetAttribute("GroupChest") ~= true then
			amount *= 2
		end
		PlayerState.addMaterial(player, material, amount)
		Toast.send(player, "Chest" .. material, amount)
	end)
end

function BuildService.init()
	for _, inst in CollectionService:GetTagged(Names.Tags.Crate) do
		hookCrate(inst)
	end
	CollectionService:GetInstanceAddedSignal(Names.Tags.Crate):Connect(hookCrate)
end

function BuildService.damage(part: BasePart, amount: number)
	if not CollectionService:HasTag(part, Names.Tags.Cover) then
		return
	end
	local health = part:GetAttribute("CoverHealth")
	if typeof(health) ~= "number" then
		return
	end
	health -= amount
	part:SetAttribute("CoverHealth", health)
	local maxCover = part:GetAttribute("MaxCoverHealth")
	if typeof(maxCover) == "number" and maxCover > 0 then
		local share = health / maxCover
		if share < 0.34 then
			part.Color = Color3.fromRGB(90, 62, 40)
		elseif share < 0.67 then
			part.Color = Color3.fromRGB(150, 110, 70)
		end
	end
	-- A short flash so players see the hit.
	if health > 0 and part:IsA("BasePart") then
		local color = part.Color
		part.Color = Color3.fromRGB(255, 90, 60)
		task.delay(0.12, function()
			if part.Parent and part.Color == Color3.fromRGB(255, 90, 60) then
				part.Color = color
			end
		end)
	end
	if part:GetAttribute("PlayerBuilt") == true then
		print(string.format("[Bears Bootcamp] cover hit %s health %d", part.Name, health))
	end
	if health <= 0 then
		part.CanCollide = false
		part.CanQuery = false
		part.Transparency = 1
		CollectionService:RemoveTag(part, Names.Tags.Cover)
	end
end

function BuildService.nearestCover(position: Vector3, reach: number): BasePart?
	local best: BasePart? = nil
	local bestDist = reach
	for _, inst in CollectionService:GetTagged(Names.Tags.Cover) do
		if inst:IsA("BasePart") and inst.CanCollide then
			local dist = (inst.Position - position).Magnitude
			if dist < bestDist then
				best = inst
				bestDist = dist
			end
		end
	end
	return best
end

local function nearestSnap(position: Vector3): BasePart?
	local best: BasePart? = nil
	local bestDist = 8
	for _, inst in CollectionService:GetTagged(Names.Tags.Snap) do
		if inst:IsA("BasePart") then
			local dist = (inst.Position - position).Magnitude
			if dist < bestDist then
				best = inst
				bestDist = dist
			end
		end
	end
	return best
end

-- A trap lies flat on the floor. Players walk over it; TrapService kills the
-- first zombie that steps on it.
local function placeTrap(player: Player, cf: CFrame)
	local spec = (Balance.Pieces :: any).Trap
	local pad = Instance.new("Part")
	pad.Name = "Trap"
	pad.Size = spec.size
	pad.CFrame = cf
	pad.Anchored = true
	pad.CanCollide = false
	pad.CanTouch = false
	pad.Transparency = 1
	pad:SetAttribute("OwnerId", player.UserId)
	local ServerStorage = game:GetService("ServerStorage")
	local props = ServerStorage:FindFirstChild("PropTemplates")
	local template = props and props:FindFirstChild("Trap")
	if template and template:IsA("Model") then
		local model = template:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
			end
		end
		local extents = model:GetExtentsSize()
		local widest = math.max(extents.X, extents.Z)
		if widest > 0.1 then
			model:ScaleTo(model:GetScale() * spec.size.X / widest)
		end
		local box, boxSize = model:GetBoundingBox()
		local floor = cf.Position - Vector3.new(0, spec.size.Y / 2, 0)
		local bottom = box.Position - Vector3.new(0, boxSize.Y / 2, 0)
		model:PivotTo(model:GetPivot() + (floor - bottom))
		model.Parent = pad
	else
		pad.Transparency = 0
		pad.Shape = Enum.PartType.Cylinder
		pad.Size = Vector3.new(spec.size.Y, spec.size.X, spec.size.Z)
		pad.CFrame = CFrame.new(cf.Position) * CFrame.Angles(0, 0, math.pi / 2)
		pad.Color = spec.color
		pad.Material = Enum.Material.DiamondPlate
	end
	pad.Parent = coverFolder()
	CollectionService:AddTag(pad, Names.Tags.Trap)
end

local placePuff: (Vector3) -> ()

-- The server accepts a cell only when Placement.check returns ok.
function BuildService.place(player: Player, pieceId: string, where: Vector3, turn: number?): string?
	if not PIECES[pieceId] then
		return "Blocked"
	end
	local rec = PlayerState.get(player)
	if not rec or rec.downed or rec.finished then
		return "CantNow"
	end
	if not finite(where) then
		return "Blocked"
	end
	local origin = rootPos(player)
	if not origin or (origin - where).Magnitude > 24 then
		return "TooFar"
	end
	local spec = (Balance.Pieces :: any)[pieceId]
	local size: Vector3 = spec.size
	local ignore = {}
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local reason, cf = Placement.check(pieceId, where, origin, turn, ignore)
	if reason ~= "ok" or not cf then
		return reason
	end
	if pieceId == "Trap" then
		-- A trap from a chest or the shop, or built from metal (Cleber, 2026-12-14).
		if
			not PlayerState.tryMaterial(player, "Trap", 1)
			and not PlayerState.tryMaterial(player, "Metal", Balance.TrapMetalCost)
		then
			return "NoMetal"
		end
	elseif not PlayerState.tryMaterial(player, spec.material, spec.cost) then
		return "No" .. spec.material
	end
	if spec.trap then
		placeTrap(player, cf)
		player:SetAttribute("BuiltOnce", true)
		placePuff(cf.Position)
		return nil
	end
	if spec.tower then
		local towers = 0
		for _, inst in CollectionService:GetTagged(Names.Tags.BearTower) do
			if inst:IsA("BasePart") and inst.Parent then
				towers += 1
			end
		end
		if towers >= Balance.TowerCap then
			PlayerState.addMaterial(player, spec.material, spec.cost)
			return "TowerCap"
		end
		local post = Instance.new("Part")
		post.Name = "BearPost"
		post.Shape = Enum.PartType.Cylinder
		post.Size = Vector3.new(spec.size.Y, 2.4, 2.4)
		post.CFrame = CFrame.new(cf.Position) * CFrame.Angles(0, 0, math.pi / 2)
		post.Color = spec.color
		post.Material = Enum.Material.Wood
		post.Anchored = true
		post.CanCollide = true
		post:SetAttribute("CoverHealth", spec.health)
		post:SetAttribute("MaxCoverHealth", spec.health)
		post:SetAttribute("PlayerBuilt", true)
		post.TopSurface = Enum.SurfaceType.Smooth
		post.BottomSurface = Enum.SurfaceType.Smooth
		local band = Instance.new("Part")
		band.Name = "Band"
		band.Size = Vector3.new(0.5, 2.8, 2.8)
		band.CFrame = post.CFrame
		band.Color = Color3.fromRGB(245, 245, 245)
		band.Material = Enum.Material.SmoothPlastic
		band.Anchored = true
		band.CanCollide = false
		band.CanQuery = false
		band.Parent = post
		local cap = Instance.new("Part")
		cap.Name = "Cap"
		cap.Shape = Enum.PartType.Ball
		cap.Size = Vector3.new(2.2, 2.2, 2.2)
		cap.CFrame = CFrame.new(cf.Position + Vector3.new(0, spec.size.Y / 2, 0))
		cap.Color = Color3.fromRGB(28, 28, 28)
		cap.Anchored = true
		cap.CanCollide = false
		cap.CanQuery = false
		cap.Parent = post
		post:SetAttribute("Tier", 1)
		post:SetAttribute("NextFire", 0)
		post:SetAttribute("Owner", player.UserId)
		post.Parent = coverFolder()
		CollectionService:AddTag(post, Names.Tags.BearTower)
		CollectionService:AddTag(post, Names.Tags.Cover)
		player:SetAttribute("BuiltOnce", true)
		placePuff(cf.Position)
		return nil
	end
	local block: BasePart
	if spec.stairs then
		block = Instance.new("WedgePart")
	else
		block = Instance.new("Part")
	end
	block.Name = pieceId
	block.Anchored = true
	block.Size = size
	block.CFrame = cf
	block.Color = spec.color
	block.Material = if spec.material == "Metal"
		then Enum.Material.DiamondPlate
		elseif spec.material == "Stone" then Enum.Material.Slate
		else Enum.Material.WoodPlanks
	block.TopSurface = Enum.SurfaceType.Smooth
	block.BottomSurface = Enum.SurfaceType.Smooth
	block:SetAttribute("CoverHealth", spec.health)
	block:SetAttribute("MaxCoverHealth", spec.health)
	block:SetAttribute("CoverKind", pieceId)
	block:SetAttribute("PlayerBuilt", true)
	if spec.door then
		-- Players walk through their own doors; zombies have to break them.
		block.CollisionGroup = CollisionGroups.Door
		block.Transparency = 0.15
	end
	block.Parent = coverFolder()
	-- Stairs have health too: a bar, and zombies can break them (QA M1).
	CollectionService:AddTag(block, Names.Tags.Cover)
	player:SetAttribute("BuiltOnce", true)
	placePuff(cf.Position)
	return nil
end

placePuff = function(position: Vector3)
	local host = Instance.new("Part")
	host.Name = "PlacePuff"
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.Transparency = 1
	host.Size = Vector3.new(1, 1, 1)
	host.Position = position
	host.Parent = Workspace
	local dust = Instance.new("ParticleEmitter")
	dust.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245))
	dust.LightEmission = 0
	dust.Size = NumberSequence.new(0.45, 0)
	dust.Lifetime = NumberRange.new(0.25, 0.45)
	dust.Speed = NumberRange.new(2, 5)
	dust.Rate = 0
	dust.Parent = host
	dust:Emit(12)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxasset://sounds/button.wav"
	sound.Volume = 0.45
	sound.Parent = host
	sound:Play()
	task.delay(1, function()
		host:Destroy()
	end)
end

return BuildService
