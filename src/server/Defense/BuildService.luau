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

local PlayerState = require(script.Parent.PlayerState)
local Toast = require(script.Parent.Toast)

local BuildService = {}

local PIECES = { Block = true, Fence = true, Barricade = true, Wall = true }

local function finite(v: Vector3): boolean
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 500 and math.abs(v.Z) < 500
end

local function snap4(n: number): number
	return math.round(n / 4) * 4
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
		PlayerState.addPieces(player, Balance.CratePieces)
		Toast.send(player, "Crate")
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

function BuildService.place(player: Player, pieceId: string, where: Vector3): string?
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
	local spec = Balance.Pieces[pieceId]
	local cf: CFrame
	if pieceId == "Barricade" then
		local snap = nearestSnap(where)
		if not snap then
			return "Blocked"
		end
		if (origin - snap.Position).Magnitude > 24 then
			return "TooFar"
		end
		cf = CFrame.new(snap.Position) * (snap.CFrame - snap.CFrame.Position)
	else
		local x = snap4(where.X)
		local z = snap4(where.Z)
		if math.abs(x) > 66 or z > 72 or z < -54 then
			return "Blocked"
		end
		cf = CFrame.new(x, 0.5 + spec.size.Y / 2, z)
	end
	local size = spec.size
	if pieceId == "Barricade" then
		cf = CFrame.new(cf.Position.X, 0.5 + size.Y / 2, cf.Position.Z) * (cf - cf.Position)
	end
	local cost = spec.cost
	if rec.pieces < cost then
		return "NoPieces"
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	local ground = Workspace:FindFirstChild(Names.School)
		and (Workspace:FindFirstChild(Names.School) :: Instance):FindFirstChild("Ground")
	if ground then
		table.insert(exclude, ground)
	end
	params.FilterDescendantsInstances = exclude
	local shrink = Vector3.new(size.X * 0.75, size.Y * 0.7, size.Z * 0.75)
	for _, hit in Workspace:GetPartBoundsInBox(cf, shrink, params) do
		if hit.CanCollide and hit.Transparency < 1 and not string.find(hit.Name, "Head") then
			return "Blocked"
		end
	end
	if not PlayerState.tryPieces(player, cost) then
		return "NoPieces"
	end
	local block = Instance.new("Part")
	block.Name = pieceId
	block.Anchored = true
	block.Size = size
	block.CFrame = cf
	block.Color = if pieceId == "Wall"
		then Color3.fromRGB(196, 30, 58)
		else Color3.fromRGB(245, 245, 245)
	block.Material = Enum.Material.SmoothPlastic
	block.TopSurface = Enum.SurfaceType.Smooth
	block.BottomSurface = Enum.SurfaceType.Smooth
	block:SetAttribute("CoverHealth", Balance.CoverHealth)
	block:SetAttribute("MaxCoverHealth", Balance.CoverHealth)
	block:SetAttribute("CoverKind", pieceId)
	block:SetAttribute("PlayerBuilt", true)
	block.Parent = coverFolder()
	CollectionService:AddTag(block, Names.Tags.Cover)
	return nil
end

return BuildService
