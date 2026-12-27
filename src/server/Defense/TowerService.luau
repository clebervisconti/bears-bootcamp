--!strict
--[[
	Bear posts shoot on their own. The server picks the target and the damage.
	Three tiers. Upgrade spends the bear's own R$.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local PauseService = require(script.Parent.PauseService)
local PlayerState = require(script.Parent.PlayerState)
local ZombieService = require(script.Parent.ZombieService)

local TowerService = {}

local started = false

local function tierOf(post: BasePart): number
	local tier = post:GetAttribute("Tier")
	if typeof(tier) ~= "number" then
		return 1
	end
	return math.clamp(math.floor(tier), 1, #Balance.TowerTiers)
end

local function nearestZombie(from: Vector3, range: number): Model?
	local best: Model? = nil
	local bestDist = range
	for _, inst in CollectionService:GetTagged(Names.Tags.Zombie) do
		if inst:IsA("Model") and inst:GetAttribute("Alive") == true then
			local root = inst:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local flat = Vector3.new(root.Position.X - from.X, 0, root.Position.Z - from.Z)
				if flat.Magnitude <= bestDist then
					best = inst
					bestDist = flat.Magnitude
				end
			end
		end
	end
	return best
end

local function puff(from: Vector3, to: Vector3)
	local shot = Instance.new("Part")
	shot.Name = "PostPuff"
	shot.Anchored = true
	shot.CanCollide = false
	shot.CanQuery = false
	shot.CanTouch = false
	shot.Size = Vector3.new(0.6, 0.6, 0.6)
	shot.Shape = Enum.PartType.Ball
	shot.Color = Color3.fromRGB(245, 245, 245)
	shot.Material = Enum.Material.Neon
	shot.CFrame = CFrame.new(from:Lerp(to, 0.45))
	shot.Parent = Workspace
	task.delay(0.12, function()
		if shot.Parent then
			shot:Destroy()
		end
	end)
end

function TowerService.count(): number
	local n = 0
	for _, inst in CollectionService:GetTagged(Names.Tags.BearTower) do
		if inst:IsA("BasePart") and inst.Parent then
			n += 1
		end
	end
	return n
end

function TowerService.upgrade(player: Player): string?
	local rec = PlayerState.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not rec or rec.downed or rec.finished or not root or not root:IsA("BasePart") then
		return "CantNow"
	end
	local nearest: BasePart? = nil
	local nearestDist = 12
	for _, inst in CollectionService:GetTagged(Names.Tags.BearTower) do
		if inst:IsA("BasePart") then
			local flat =
				Vector3.new(inst.Position.X - root.Position.X, 0, inst.Position.Z - root.Position.Z)
			if flat.Magnitude < nearestDist then
				nearest = inst
				nearestDist = flat.Magnitude
			end
		end
	end
	if not nearest then
		return "TooFar"
	end
	local tier = tierOf(nearest)
	if tier >= #Balance.TowerTiers then
		return "TowerMax"
	end
	local price = Balance.TowerTiers[tier + 1].upgrade
	if not PlayerState.trySpend(player, price) then
		return "NeedCoins"
	end
	nearest:SetAttribute("Tier", tier + 1)
	return nil
end

function TowerService.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			task.wait(0.2)
			if PauseService.frozen() then
				continue
			end
			local now = os.clock()
			for _, inst in CollectionService:GetTagged(Names.Tags.BearTower) do
				if inst:IsA("BasePart") and inst.Parent then
					local health = inst:GetAttribute("CoverHealth")
					if typeof(health) == "number" and health <= 0 then
						continue
					end
					local spec = Balance.TowerTiers[tierOf(inst)]
					local nextFire = inst:GetAttribute("NextFire")
					if typeof(nextFire) ~= "number" or now >= nextFire then
						local zombie = nearestZombie(inst.Position, spec.range)
						if zombie then
							local root = zombie:FindFirstChild("HumanoidRootPart")
							if root and root:IsA("BasePart") then
								ZombieService.hurt(zombie, spec.damage, nil, false)
								puff(inst.Position + Vector3.new(0, 2, 0), root.Position)
								inst:SetAttribute("NextFire", now + spec.interval)
								inst:SetAttribute("LastShot", now)
							end
						end
					end
				end
			end
		end
	end)
end

return TowerService
