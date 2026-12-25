--!strict
--[[
	Interval-only path arrows. They walk from the nearest gates to the trophy
	and disappear when a wave starts. Local parts, so they never block placement.
]]

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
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
		local from = Vector3.new(
			arrow:GetAttribute("FromX") :: number,
			goal.Y,
			arrow:GetAttribute("FromZ") :: number
		)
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

-- Campaign: a short trail of small floor chevrons from ahead of the bear
-- toward the current objective (ObjectiveTarget on the state folder),
-- following a client-side path. Cycle 5 item 7 (ArrowRule): at most 4, the
-- first 7 studs ahead, never within 6 studs of the bear, soft, not Neon.
local ArrowRule = require(Shared:WaitForChild("Campaign"):WaitForChild("ArrowRule"))
local trail: { { BasePart } } = {}
local pathPoints: { Vector3 } = {}
local nextPath = 0
local computing = false
local lastTarget: Vector3? = nil
local behindShown = 0
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.RespectCanCollide = true

local function trailFolder(): Folder
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "PathArrows"
		created.Parent = Workspace
		folder = created
	end
	return folder :: Folder
end

local function setChevron(ch: { BasePart }, cf: CFrame?)
	for i, part in ch do
		if cf then
			local side = if i == 1 then -1 else 1
			part.CFrame = cf
				* CFrame.new(side * 0.42, 0, 0.3)
				* CFrame.Angles(0, math.rad(side * -38), 0)
			part.Transparency = ArrowRule.Transparency
		else
			part.Transparency = 1
		end
	end
end

local function hideTrail()
	for _, ch in trail do
		setChevron(ch, nil)
	end
end

local function ensureTrail()
	if #trail > 0 then
		return
	end
	for _ = 1, ArrowRule.Count do
		local ch = {}
		for _ = 1, 2 do
			local arm = Instance.new("Part")
			arm.Name = "ObjectiveChevron"
			arm.Size = Vector3.new(0.28, 0.05, 1.2)
			arm.Anchored = true
			arm.CanCollide = false
			arm.CanQuery = false
			arm.CanTouch = false
			arm.CastShadow = false
			arm.Material = Enum.Material.SmoothPlastic
			arm.Color = Color3.fromRGB(255, 205, 90)
			arm.Transparency = 1
			arm.Parent = trailFolder()
			table.insert(ch, arm)
		end
		table.insert(trail, ch)
	end
end

-- Edge cue when the target prompt is right behind the bear (DoorBehind).
local function cueBehind(state: Instance, root: BasePart, target: Vector3, now: number)
	local key = state:GetAttribute("ObjectiveKey")
	if key ~= "ObjFechar" and key ~= "ObjDescanso" and key ~= "ObjInicio" then
		return
	end
	local look = root.CFrame.LookVector
	local to = target - root.Position
	if ArrowRule.behind(look.X, look.Z, to.X, to.Z) and now - behindShown > 8 then
		behindShown = now
		Players.LocalPlayer:SetAttribute("DicaLocal", "DoorBehind")
		task.delay(0.1, function()
			Players.LocalPlayer:SetAttribute("DicaLocal", "")
		end)
	end
end

local function campaignStep(state: Instance, now: number)
	local player = Players.LocalPlayer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target = state:GetAttribute("ObjectiveTarget")
	local phase = state:GetAttribute("Phase")
	if
		typeof(target) ~= "Vector3"
		or not root
		or not root:IsA("BasePart")
		or phase == "lost"
		or phase == "clear"
		or player:GetAttribute("CampState") ~= "Standing"
	then
		hideTrail()
		return
	end
	cueBehind(state, root, target, now)
	if (target - root.Position).Magnitude < 8 then
		hideTrail()
		return
	end
	ensureTrail()
	if lastTarget ~= target then
		lastTarget = target
		nextPath = 0
	end
	if now >= nextPath and not computing then
		computing = true
		nextPath = now + 1.5
		local from = root.Position
		task.spawn(function()
			local path = PathfindingService:CreatePath({
				AgentRadius = 2,
				AgentHeight = 5,
				AgentCanJump = false,
			})
			local ok = pcall(function()
				path:ComputeAsync(from, target)
			end)
			local pts: { Vector3 } = {}
			if ok and path.Status == Enum.PathStatus.Success then
				for _, wp in path:GetWaypoints() do
					table.insert(pts, wp.Position)
				end
			else
				pts = { from, target }
			end
			pathPoints = pts
			computing = false
		end)
	end
	if #pathPoints < 2 then
		hideTrail()
		return
	end
	-- Path length from the bear's spot.
	local total = 0
	local prev0 = Vector3.new(root.Position.X, pathPoints[1].Y, root.Position.Z)
	for i = 2, #pathPoints do
		local seg = pathPoints[i] - prev0
		total += Vector3.new(seg.X, 0, seg.Z).Magnitude
		prev0 = pathPoints[i]
	end
	local slots = ArrowRule.slots(total, (now * 3) % ArrowRule.Spacing)
	for index, ch in trail do
		local want = slots[index]
		local placed = false
		if want then
			local walked = 0
			local prev = Vector3.new(root.Position.X, pathPoints[1].Y, root.Position.Z)
			for i = 2, #pathPoints do
				local nextPoint = pathPoints[i]
				local seg = nextPoint - prev
				local len = Vector3.new(seg.X, 0, seg.Z).Magnitude
				if len > 0.05 and walked + len >= want then
					local t = (want - walked) / len
					local pos = prev + seg * t
					local flat = Vector3.new(seg.X, 0, seg.Z).Unit
					local dx, dz = pos.X - root.Position.X, pos.Z - root.Position.Z
					if not ArrowRule.tooClose(dx, dz) then
						-- Lie flat just above the floor under the path point.
						floorParams.FilterDescendantsInstances =
							{ character :: Model, trailFolder() }
						local hit = Workspace:Raycast(
							pos + Vector3.new(0, 3, 0),
							Vector3.new(0, -10, 0),
							floorParams
						)
						local y = if hit then hit.Position.Y else pos.Y
						local base = Vector3.new(pos.X, y + 0.06, pos.Z)
						setChevron(ch, CFrame.lookAt(base, base + flat))
						placed = true
					end
					break
				end
				walked += len
				prev = nextPoint
			end
		end
		if not placed then
			setChevron(ch, nil)
		end
	end
end

function PathArrows.mount()
	local lastPhase = ""
	RunService.Heartbeat:Connect(function()
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		if state and state:GetAttribute("Mode") == "campanha" then
			if shown then
				clear()
			end
			campaignStep(state, os.clock())
			return
		end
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
