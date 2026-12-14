--!strict
--[[
	Player traps. Every zombie on one loses Balance.TrapDamage health
	(10, Cleber 2026-12-14), then the trap is used up. Checked a few times a second with a box query,
	since traps do not collide with anything.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local ZombieService = require(script.Parent.ZombieService)

local TrapService = {}

local CHECK_EVERY = 0.15

local function spring(trap: BasePart)
	local params = OverlapParams.new()
	local folder = Workspace:FindFirstChild(Names.Zombies)
	if not folder then
		return
	end
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local reach = trap.Size + Vector3.new(0.5, 5, 0.5)
	local box = CFrame.new(trap.Position + Vector3.new(0, 2.5, 0))
	local caught: { [Model]: boolean } = {}
	for _, hit in Workspace:GetPartBoundsInBox(box, reach, params) do
		local model = ZombieService.modelFromHit(hit)
		if model and not caught[model] then
			caught[model] = true
		end
	end
	if next(caught) == nil then
		return
	end
	local ownerId = trap:GetAttribute("OwnerId")
	local owner = if typeof(ownerId) == "number" then Players:GetPlayerByUserId(ownerId) else nil
	for model in caught do
		ZombieService.hurt(model, Balance.TrapDamage, owner)
	end
	CollectionService:RemoveTag(trap, Names.Tags.Trap)
	trap:Destroy()
end

function TrapService.init()
	task.spawn(function()
		while true do
			task.wait(CHECK_EVERY)
			for _, inst in CollectionService:GetTagged(Names.Tags.Trap) do
				if inst:IsA("BasePart") and inst.Parent then
					spring(inst)
				end
			end
		end
	end)
end

return TrapService
