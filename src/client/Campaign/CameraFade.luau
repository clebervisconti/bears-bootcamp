--!strict
--[[
	Cycle 6 item 5 / B12. Campaign only, client only (LocalTransparencyModifier
	is local: other players see nothing change).
	- The local bear (body, costume, backpack, tool) fades by camera distance
	  (CameraRule.fade): 35 % opacity at 3 studs, hidden under 1.5. Works while
	  standing, downed, sleeping and behind the end card (Lost / Won).
	- While standing and playing, the view rises CameraRule.Lift studs (camera
	  and focus together), never into a ceiling, so the bear sits lower and the
	  middle of the screen stays free. Spectate (camera on a teammate) and the
	  downed drop are left alone.
	Runs after the default camera each frame.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local CameraRule = require(Shared:WaitForChild("Campaign"):WaitForChild("CameraRule"))

local CameraFade = {}

local player = Players.LocalPlayer
local parts: { Instance } = {}
local current = 0
local watched: Model? = nil
local conns: { RBXScriptConnection } = {}

local function fadeable(d: Instance): boolean
	return d:IsA("BasePart") or d:IsA("Decal")
end

local function watch(character: Model)
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	table.clear(parts)
	watched = character
	current = 0
	for _, d in character:GetDescendants() do
		if fadeable(d) then
			table.insert(parts, d)
		end
	end
	table.insert(
		conns,
		character.DescendantAdded:Connect(function(d)
			if fadeable(d) then
				table.insert(parts, d);
				(d :: any).LocalTransparencyModifier = current
			end
		end)
	)
	table.insert(
		conns,
		character.DescendantRemoving:Connect(function(d)
			local i = table.find(parts, d)
			if i then
				table.remove(parts, i)
			end
		end)
	)
end

local function setAll(alpha: number)
	for _, d in parts do
		(d :: any).LocalTransparencyModifier = alpha
	end
end

-- B6 / B15: the act's parts in a 2D grid (soft decor has CanQuery off, so
-- raycasts miss it). Built once the act exists; parts added later join.
local grid: { [string]: { BasePart } } = {}
local gridRoot: Instance? = nil
local faded: { [BasePart]: number } = {}

local function addToGrid(p: BasePart)
	if p.Transparency >= 0.95 then
		return
	end
	local c = CameraRule.Cell
	local pos, size = p.Position, p.Size
	local r = math.max(size.X, size.Z) / 2
	for i = math.floor((pos.X - r) / c), math.floor((pos.X + r) / c) do
		for j = math.floor((pos.Z - r) / c), math.floor((pos.Z + r) / c) do
			local key = i .. "," .. j
			local list = grid[key]
			if not list then
				list = {}
				grid[key] = list
			end
			table.insert(list, p)
		end
	end
end

local function ensureGrid(): boolean
	local root = Workspace:FindFirstChild("Campanha")
	if not root then
		return false
	end
	if gridRoot == root then
		return true
	end
	gridRoot = root
	table.clear(grid)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			addToGrid(d)
		end
	end
	root.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			addToGrid(d)
		end
	end)
	return true
end

local function hideOccluders(from: Vector3, cam: Vector3, now: number)
	local dir = cam - from
	if dir.Magnitude < 0.5 then
		return
	end
	local to = cam + dir.Unit * CameraRule.Behind
	local seen: { [BasePart]: boolean } = {}
	for _, key in CameraRule.cells(from.X, from.Z, to.X, to.Z) do
		for _, p in grid[key] or {} do
			if not seen[p] and p.Parent then
				seen[p] = true
				local cf, h = p.CFrame, p.Size / 2
				local a = cf:PointToObjectSpace(from)
				local b = cf:PointToObjectSpace(to)
				-- The bear's own floor or the box the bear stands in is not an occluder.
				local inside = math.abs(a.X) <= h.X
					and math.abs(a.Y) <= h.Y
					and math.abs(a.Z) <= h.Z
				if
					not inside
					and CameraRule.segmentHits(a.X, a.Y, a.Z, b.X, b.Y, b.Z, h.X, h.Y, h.Z)
				then
					faded[p] = now
					p.LocalTransparencyModifier = CameraRule.Hidden
				end
			end
		end
	end
	for p, at in faded do
		if now - at > 0.15 then
			faded[p] = nil
			if p.Parent then
				p.LocalTransparencyModifier = 0
			end
		end
	end
end

local function clearOccluders()
	for p in faded do
		if p.Parent then
			p.LocalTransparencyModifier = 0
		end
	end
	table.clear(faded)
end

-- B12 Studio check: at the end card and while downed, a camera inside or
-- touching the head must see it (almost) hidden. Once per phase.
local checked: { [string]: boolean } = {}
local phaseSince: { [string]: number } = {}
local function studioCheck(tag: string, d: number, alpha: number)
	if
		checked[tag]
		or not RunService:IsStudio()
		or Workspace:GetAttribute("PlaytestAuto") ~= true
	then
		return
	end
	checked[tag] = true
	local want = CameraRule.fade(d)
	local ok = alpha >= want - 0.15
	print(
		string.format(
			"%s camera_fade_%s dist=%.1f fade=%.2f esperado=%.2f",
			if ok then "PASS" else "FAIL",
			tag,
			d,
			alpha,
			want
		)
	)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

function CameraFade.mount()
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
	RunService:BindToRenderStep(
		"BearsCameraFade",
		Enum.RenderPriority.Camera.Value + 1,
		function(dt)
			local state = ReplicatedStorage:FindFirstChild(Names.State)
			local character = player.Character
			local cam = Workspace.CurrentCamera
			if next(faded) and (not state or state:GetAttribute("Mode") ~= "campanha") then
				clearOccluders()
			end
			if
				not state
				or state:GetAttribute("Mode") ~= "campanha"
				or not character
				or not cam
			then
				return
			end
			if character ~= watched then
				watch(character)
			end
			local head = character:FindFirstChild("Head")
			local root = character:FindFirstChild("HumanoidRootPart")
			local hum = character:FindFirstChildOfClass("Humanoid")
			if not head or not head:IsA("BasePart") then
				return
			end
			-- The view rises only on our own standing bear, in play.
			local phase = state:GetAttribute("Phase")
			local standingNow = player:GetAttribute("CampState") == "Standing"
			local ownView = hum ~= nil and cam.CameraSubject == hum
			if ownView and standingNow and phase ~= "lost" and phase ~= "clear" and root then
				rayParams.FilterDescendantsInstances = { character }
				local hit = Workspace:Raycast(
					cam.CFrame.Position,
					Vector3.new(0, CameraRule.Lift + 0.5, 0),
					rayParams
				)
				local up = CameraRule.lift(if hit then hit.Distance else nil)
				if up > 0 then
					cam.CFrame += Vector3.new(0, up, 0)
					cam.Focus += Vector3.new(0, up, 0)
				end
			end
			-- B6 / B15: hide what stands between the camera and the bear (also
			-- downed and at the end card); spectate: the watched teammate.
			if ensureGrid() then
				local subject = cam.CameraSubject
				local target: Vector3 = head.Position
				if subject and subject:IsA("Humanoid") and subject ~= hum then
					local otherHead = subject.Parent and subject.Parent:FindFirstChild("Head")
					target = if otherHead and otherHead:IsA("BasePart")
						then otherHead.Position
						else cam.Focus.Position
				end
				hideOccluders(target, cam.CFrame.Position, os.clock())
			end
			local d = (cam.CFrame.Position - head.Position).Magnitude
			local ended = phase == "lost" or phase == "clear"
			local target = if ownView or ended then CameraRule.fade(d) else 0
			current = CameraRule.approach(current, target, dt)
			if current < 0.01 then
				current = 0
			end
			setAll(current)
			-- One sample a second after the phase starts (the fade settles).
			local tag = if ended then tostring(phase) elseif not standingNow then "downed" else nil
			if tag then
				local since = phaseSince[tag]
				if not since then
					phaseSince[tag] = os.clock()
				elseif os.clock() - since > 1 then
					studioCheck(tag, d, current)
				end
			else
				table.clear(phaseSince)
			end
		end
	)
end

return CameraFade
