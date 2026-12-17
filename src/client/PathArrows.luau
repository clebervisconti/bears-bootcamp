--!strict
--[[
	Interval-only path arrows. They walk from the nearest gates to the trophy
	and disappear when a wave starts. Local parts, so they never block placement.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local PathArrows = {}

local folder: Folder? = nil
local arrows: { BasePart } = {}
local shown = false

local function clear()
	for _, part in arrows do
		part:Destroy()
	end
	table.clear(arrows)
	shown = false
end

local function trophyPos(): Vector3?
	for _, inst in CollectionService:GetTagged(Names.Tags.Trophy) do
		if inst:IsA("BasePart") then
			return inst.Position
		end
	end
	return nil
end

local function rebuild()
	clear()
	local goal = trophyPos()
	if not goal then
		return
	end
	local gates: { BasePart } = {}
	for _, inst in CollectionService:GetTagged(Names.Tags.Entrance) do
		if inst:IsA("BasePart") and (inst.Position - goal).Magnitude < 220 then
			table.insert(gates, inst)
		end
	end
	table.sort(gates, function(a, b)
		return (a.Position - goal).Magnitude < (b.Position - goal).Magnitude
	end)
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "PathArrows"
		created.Parent = Workspace
		folder = created
	end
	local count = math.min(3, #gates)
	for index = 1, count do
		local from = gates[index].Position
		for step = 1, 5 do
			local arrow = Instance.new("WedgePart")
			arrow.Name = "PathArrow"
			arrow.Size = Vector3.new(1.4, 0.35, 2.4)
			arrow.Anchored = true
			arrow.CanCollide = false
			arrow.CanQuery = false
			arrow.CanTouch = false
			arrow.Material = Enum.Material.Neon
			arrow.Color = Color3.fromRGB(245, 245, 245)
			arrow.Transparency = 0.15
			arrow:SetAttribute("FromX", from.X)
			arrow:SetAttribute("FromZ", from.Z)
			arrow:SetAttribute("Step", step)
			arrow.Parent = folder
			table.insert(arrows, arrow)
		end
	end
	shown = #arrows > 0
end

local function place(now: number)
	local goal = trophyPos()
	if not goal then
		return
	end
	for _, arrow in arrows do
		local from = Vector3.new(arrow:GetAttribute("FromX") :: number, goal.Y, arrow:GetAttribute("FromZ") :: number)
		local step = arrow:GetAttribute("Step")
		if typeof(step) ~= "number" then
			step = 1
		end
		local travel = (now * 0.18 + step * 0.16) % 1
		local pos = from:Lerp(goal, travel)
		pos = Vector3.new(pos.X, 1.2, pos.Z)
		local flat = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
		if flat.Magnitude > 0.1 then
			arrow.CFrame = CFrame.lookAt(pos, pos + flat.Unit)
		end
	end
end

function PathArrows.mount()
	local lastPhase = ""
	RunService.Heartbeat:Connect(function()
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local phase = if state then state:GetAttribute("Phase") else "build"
		if phase ~= "build" and phase ~= "break" then
			if shown then
				clear()
			end
			lastPhase = if typeof(phase) == "string" then phase else ""
			return
		end
		if phase ~= lastPhase or not shown then
			rebuild()
			lastPhase = if typeof(phase) == "string" then phase else ""
		end
		place(os.clock())
	end)
end

return PathArrows
