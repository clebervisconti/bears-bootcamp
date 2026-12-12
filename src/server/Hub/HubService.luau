--!strict
--[[
	Campus hub: solo-friendly school missions with progression hooks.
	Mission pads resolved via BindToGreybox (named parts or test pads).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local MissionTypes = require(Shared:WaitForChild("Hub"):WaitForChild("MissionTypes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local RemoteBootstrap = require(script.Parent.Parent.Remotes.RemoteBootstrap)
local BindToGreybox = require(script.Parent.Parent.Greybox.BindToGreybox)
local ProgressionService = require(script.Parent.ProgressionService)

type ActiveMission = {
	missionId: string,
	objectiveIndex: number,
	carrying: boolean,
	-- Earliest clock time the next pad touch may advance (anti soft-skip / overlap)
	readyAt: number,
	-- Pad that must be left before CarryToPad can complete (delivery softlock fix)
	mustLeavePad: string?,
}

local HubService = {}

local activeByUser: { [number]: ActiveMission } = {}
local waypoints: { [number]: BasePart } = {}
local TOUCH_RADIUS = 10
local PACKAGE_NAME = "HubPackageProp"

local function clearWaypoint(userId: number)
	local part = waypoints[userId]
	if part then
		part:Destroy()
		waypoints[userId] = nil
	end
end

local function setWaypoint(player: Player, padName: string?, titleKey: string?)
	clearWaypoint(player.UserId)
	if not padName then
		return
	end
	local cf = BindToGreybox.getCFrame(padName)
	if not cf then
		return
	end
	local marker = Instance.new("Part")
	marker.Name = "MissionWaypoint_" .. player.UserId
	marker.Shape = Enum.PartType.Ball
	marker.Size = Vector3.new(3.2, 3.2, 3.2)
	marker.Anchored = true
	marker.CanCollide = false
	marker.Material = Enum.Material.Neon
	marker.Color = Config.Colors.SchoolRed
	marker.Transparency = 0.15
	marker.CFrame = cf + Vector3.new(0, 4, 0)
	marker.Parent = Workspace

	local bb = Instance.new("BillboardGui")
	bb.Name = "WaypointLabel"
	bb.Size = UDim2.fromOffset(180, 40)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.AlwaysOnTop = true
	bb.Parent = marker
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.3
	label.BackgroundColor3 = Config.Colors.SchoolBlack
	label.TextColor3 = Config.Colors.SchoolWhite
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = "▼ " .. i18n.t(titleKey or "MissionStep")
	label.Parent = bb

	waypoints[player.UserId] = marker
end

local function clearPackageProp(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local existing = character:FindFirstChild(PACKAGE_NAME)
	if existing then
		existing:Destroy()
	end
end

local function attachPackageProp(player: Player)
	clearPackageProp(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local box = Instance.new("Part")
	box.Name = PACKAGE_NAME
	box.Size = Vector3.new(1.4, 1.1, 1.4)
	box.Color = Config.Colors.SchoolRed
	box.Material = Enum.Material.SmoothPlastic
	box.CanCollide = false
	box.Massless = true
	box.CFrame = root.CFrame * CFrame.new(0, 1.6, -1.1)
	box.Parent = character
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = box
	weld.Parent = box
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 24)
	bb.StudsOffset = Vector3.new(0, 1.2, 0)
	bb.AlwaysOnTop = true
	bb.Parent = box
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.4
	label.BackgroundColor3 = Config.Colors.SchoolBlack
	label.TextColor3 = Config.Colors.SchoolWhite
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = "PKG"
	label.Parent = bb
end

local function pushState(player: Player)
	local active = activeByUser[player.UserId]
	local def = if active then MissionTypes.get(active.missionId) else nil
	local obj = if def and active then def.objectives[active.objectiveIndex] else nil
	RemoteBootstrap.get(Remotes.HubState):FireClient(player, {
		catalog = MissionTypes.Catalog,
		activeMissionId = if active then active.missionId else nil,
		activeTitleKey = if def then def.titleKey else nil,
		activeDescKey = if def then def.descriptionKey else nil,
		objectiveIndex = if active then active.objectiveIndex else nil,
		objectiveCount = if def then #def.objectives else nil,
		objectiveId = if obj then obj.id else nil,
		objectiveKey = if obj then obj.titleKey else nil,
		objectivePadName = if obj then obj.padName else nil,
		carrying = if active then active.carrying else false,
		progression = ProgressionService.snapshot(player),
	})
end

local function pushMissionEvent(player: Player, kind: string, payload: { [string]: any }?)
	RemoteBootstrap.get(Remotes.HubMissionEvent):FireClient(player, kind, payload or {})
end

function HubService.getActiveMissionId(player: Player): string?
	local active = activeByUser[player.UserId]
	return if active then active.missionId else nil
end

function HubService.startMission(player: Player, missionId: string): boolean
	local def = MissionTypes.get(missionId)
	if not def then
		return false
	end
	if activeByUser[player.UserId] then
		return false
	end
	-- Block hub missions while queued/in CTF (attribute set by CtfService)
	if player:GetAttribute("InCtf") == true then
		return false
	end

	local cooldown = Config.Hub.ObjectiveCooldownSeconds
	activeByUser[player.UserId] = {
		missionId = missionId,
		objectiveIndex = 1,
		carrying = false,
		-- Give the player a beat to read the objective after teleport
		readyAt = os.clock() + cooldown,
		mustLeavePad = nil,
	}
	print(string.format("[Hub] %s started mission %s", player.Name, missionId))
	pushMissionEvent(player, "Started", {
		missionId = missionId,
		titleKey = def.titleKey,
	})
	pushState(player)

	-- Soft teleport near the first objective pad so the next step is obvious
	local character = player.Character
	local firstObj = def.objectives[1]
	local pad = if firstObj then BindToGreybox.getCFrame(firstObj.padName) else nil
	pad = pad or BindToGreybox.getHubSpawnCFrame()
	if character and pad then
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			-- Offset slightly so the player stands on / beside the pad, not inside geometry
			hrp.CFrame = pad * CFrame.new(0, 0, 6)
		end
	end
	local firstKey = if firstObj then firstObj.titleKey else nil
	if firstObj then
		setWaypoint(player, firstObj.padName, firstKey)
	end
	if firstKey then
		pushMissionEvent(player, "Objective", {
			missionId = missionId,
			objectiveIndex = 1,
			objectiveCount = #def.objectives,
			objectiveKey = firstKey,
			padName = firstObj.padName,
		})
	end
	return true
end

function HubService.cancelMission(player: Player)
	if activeByUser[player.UserId] then
		activeByUser[player.UserId] = nil
		clearWaypoint(player.UserId)
		clearPackageProp(player)
		pushMissionEvent(player, "Cancelled", {})
		pushState(player)
	end
end

function HubService.completeMission(player: Player): boolean
	local active = activeByUser[player.UserId]
	if not active then
		return false
	end
	local def = MissionTypes.get(active.missionId)
	activeByUser[player.UserId] = nil
	clearWaypoint(player.UserId)
	clearPackageProp(player)
	if def then
		ProgressionService.awardMission(player, def.progressionPoints)
	end
	print(string.format(
		"[Hub] %s completed mission %s — %s",
		player.Name,
		active.missionId,
		i18n.t("MissionComplete")
	))
	pushMissionEvent(player, "Completed", { missionId = active.missionId })
	pushState(player)
	return true
end

local function advanceObjective(player: Player, active: ActiveMission, completedObj: MissionTypes.MissionObjective)
	local def = MissionTypes.get(active.missionId)
	if not def then
		return
	end
	local completedObjId = completedObj.id
	local nextIndex = active.objectiveIndex + 1
	local upcoming = def.objectives[nextIndex]
	-- Keep package after pickup. WelcomeBoard sits inside Courtyard_Pad extents, so
	-- require leaving the *dropoff* pad before CarryToPad can complete (walk out, then in).
	if completedObjId == "pickup" then
		active.carrying = true
		attachPackageProp(player)
		if upcoming and upcoming.kind == "CarryToPad" then
			active.mustLeavePad = upcoming.padName
		else
			active.mustLeavePad = completedObj.padName
		end
		pushMissionEvent(player, "Carrying", { missionId = active.missionId })
	else
		active.mustLeavePad = nil
	end
	active.readyAt = os.clock() + Config.Hub.ObjectiveCooldownSeconds
	active.objectiveIndex = nextIndex
	pushMissionEvent(player, "ObjectiveDone", {
		missionId = active.missionId,
		objectiveId = completedObjId,
		objectiveKey = completedObj.titleKey,
	})
	if active.objectiveIndex > #def.objectives then
		HubService.completeMission(player)
		return
	end
	local nextObj = def.objectives[active.objectiveIndex]
	if nextObj and nextObj.kind ~= "CarryToPad" then
		active.carrying = false
		active.mustLeavePad = nil
		clearPackageProp(player)
	end
	setWaypoint(player, nextObj.padName, nextObj.titleKey)
	pushMissionEvent(player, "Objective", {
		missionId = active.missionId,
		objectiveIndex = active.objectiveIndex,
		objectiveCount = #def.objectives,
		objectiveKey = nextObj.titleKey,
		padName = nextObj.padName,
	})
	pushState(player)
end

local function tickPlayer(player: Player)
	local active = activeByUser[player.UserId]
	if not active then
		return
	end
	if player:GetAttribute("InCtf") == true then
		return
	end
	local def = MissionTypes.get(active.missionId)
	if not def then
		return
	end
	local obj = def.objectives[active.objectiveIndex]
	if not obj then
		return
	end
	local character = player.Character
	if not character then
		return
	end

	-- Softlock fix: after pickup, wait until the player leaves the pickup volume
	-- (welcome board sits inside Courtyard_Pad extents).
	if active.mustLeavePad then
		if BindToGreybox.isNear(character, active.mustLeavePad, TOUCH_RADIUS) then
			return
		end
		active.mustLeavePad = nil
	end

	if os.clock() < active.readyAt then
		return
	end
	if not BindToGreybox.isNear(character, obj.padName, TOUCH_RADIUS) then
		return
	end

	if obj.kind == "TouchPad" then
		advanceObjective(player, active, obj)
	elseif obj.kind == "CarryToPad" then
		if active.carrying then
			advanceObjective(player, active, obj)
		end
	end
end

function HubService.init()
	ProgressionService.init()

	RemoteBootstrap.get(Remotes.HubStartMission).OnServerEvent:Connect(function(player, missionId)
		if typeof(missionId) ~= "string" then
			return
		end
		HubService.startMission(player, missionId)
	end)
	RemoteBootstrap.get(Remotes.HubCancelMission).OnServerEvent:Connect(function(player)
		HubService.cancelMission(player)
	end)

	Players.PlayerAdded:Connect(function(player)
		task.defer(function()
			pushState(player)
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		activeByUser[player.UserId] = nil
		clearWaypoint(player.UserId)
		clearPackageProp(player)
	end)

	-- Touch polling (simple + reliable with BindToGreybox pads)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.25 then
			return
		end
		acc = 0
		for _, player in Players:GetPlayers() do
			tickPlayer(player)
		end
	end)

	for _, player in Players:GetPlayers() do
		pushState(player)
	end

	print(string.format(
		"[Hub] %d mission(s) ready — %s",
		#MissionTypes.Catalog,
		i18n.t("HubWelcome")
	))
end

return HubService
