--!strict
--[[
	Campus hub: solo-friendly school missions with progression hooks.
	Mission pads resolved via BindToGreybox (named parts or test pads).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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
}

local HubService = {}

local activeByUser: { [number]: ActiveMission } = {}
local TOUCH_RADIUS = 10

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

	activeByUser[player.UserId] = {
		missionId = missionId,
		objectiveIndex = 1,
		carrying = false,
	}
	print(string.format("[Hub] %s started mission %s", player.Name, missionId))
	pushMissionEvent(player, "Started", { missionId = missionId })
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
	if firstKey then
		pushMissionEvent(player, "Objective", {
			missionId = missionId,
			objectiveIndex = 1,
			objectiveKey = firstKey,
		})
	end
	return true
end

function HubService.cancelMission(player: Player)
	if activeByUser[player.UserId] then
		activeByUser[player.UserId] = nil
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

local function advanceObjective(player: Player, active: ActiveMission, completedObjId: string?)
	local def = MissionTypes.get(active.missionId)
	if not def then
		return
	end
	-- Keep package after pickup objective
	if completedObjId == "pickup" then
		active.carrying = true
		pushMissionEvent(player, "Carrying", { missionId = active.missionId })
	end
	active.objectiveIndex += 1
	if active.objectiveIndex > #def.objectives then
		HubService.completeMission(player)
		return
	end
	local nextObj = def.objectives[active.objectiveIndex]
	if nextObj and nextObj.kind ~= "CarryToPad" then
		active.carrying = false
	end
	pushMissionEvent(player, "Objective", {
		missionId = active.missionId,
		objectiveIndex = active.objectiveIndex,
		objectiveCount = #def.objectives,
		objectiveKey = nextObj.titleKey,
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
	if not BindToGreybox.isNear(character, obj.padName, TOUCH_RADIUS) then
		return
	end

	if obj.kind == "TouchPad" then
		advanceObjective(player, active, obj.id)
	elseif obj.kind == "CarryToPad" then
		if active.carrying then
			advanceObjective(player, active, obj.id)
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
