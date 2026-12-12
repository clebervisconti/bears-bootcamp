--!strict
--[[
	Campus hub stub: lists solo-friendly school missions.
	Greybox map + real mission scripts come in later MVP tasks.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MissionTypes = require(Shared:WaitForChild("Hub"):WaitForChild("MissionTypes"))
local i18n = require(Shared:WaitForChild("i18n"))

local HubService = {}

local activeByUser: { [number]: string } = {}

function HubService.init()
	-- Bind later to Workspace.Campus.MissionHub (Hub_WelcomeBoard, Hub_MissionSlot_*,
	-- Hub_ProgressionPad + HubBind attachments). See docs/GREYBOX.md + Shared.Greybox.Names.
	print(string.format(
		"[Hub] %d mission stub(s) — e.g. %s",
		#MissionTypes.Catalog,
		i18n.t("HubWelcome")
	))
end

function HubService.startMission(player: Player, missionId: string): boolean
	local def = MissionTypes.get(missionId)
	if not def then
		return false
	end
	activeByUser[player.UserId] = missionId
	print(string.format("[Hub] %s started mission %s", player.Name, missionId))
	return true
end

function HubService.completeMission(player: Player): boolean
	local id = activeByUser[player.UserId]
	if not id then
		return false
	end
	activeByUser[player.UserId] = nil
	print(string.format("[Hub] %s completed mission %s — %s", player.Name, id, i18n.t("MissionComplete")))
	return true
end

function HubService.getActiveMissionId(player: Player): string?
	return activeByUser[player.UserId]
end

return HubService
