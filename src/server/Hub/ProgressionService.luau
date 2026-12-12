--!strict
--[[
	Simple progression hooks: missions completed → campus tier attribute.
	Cosmetics / unlocks can read these attributes later.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

local ProgressionService = {}

local function ensureLeaderstats(player: Player): Folder
	local stats = player:FindFirstChild("leaderstats")
	if stats and stats:IsA("Folder") then
		return stats
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = player
	return folder
end

local function ensureInt(parent: Instance, name: string, value: number): IntValue
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("IntValue") then
		return existing
	end
	local v = Instance.new("IntValue")
	v.Name = name
	v.Value = value
	v.Parent = parent
	return v
end

function ProgressionService.initPlayer(player: Player)
	local stats = ensureLeaderstats(player)
	local missions = ensureInt(stats, "Missions", 0)
	local tier = ensureInt(stats, "Tier", 0)
	player:SetAttribute("MissionsCompleted", missions.Value)
	player:SetAttribute("CampusTier", tier.Value)
end

function ProgressionService.init()
	Players.PlayerAdded:Connect(ProgressionService.initPlayer)
	for _, player in Players:GetPlayers() do
		ProgressionService.initPlayer(player)
	end
end

function ProgressionService.getMissionsCompleted(player: Player): number
	local attr = player:GetAttribute("MissionsCompleted")
	if typeof(attr) == "number" then
		return attr
	end
	return 0
end

function ProgressionService.getTier(player: Player): number
	local attr = player:GetAttribute("CampusTier")
	if typeof(attr) == "number" then
		return attr
	end
	return 0
end

function ProgressionService.awardMission(player: Player, _points: number)
	local missions = ProgressionService.getMissionsCompleted(player) + 1
	local tierBump = math.max(1, Config.Hub.TierEveryMissions)
	-- MVP: tier from missions completed; _points reserved for weighted unlocks later
	local tier = math.floor(missions / tierBump)

	player:SetAttribute("MissionsCompleted", missions)
	player:SetAttribute("CampusTier", tier)

	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local m = stats:FindFirstChild("Missions")
		if m and m:IsA("IntValue") then
			m.Value = missions
		end
		local t = stats:FindFirstChild("Tier")
		if t and t:IsA("IntValue") then
			t.Value = tier
		end
	end

	print(string.format(
		"[Progression] %s missions=%d tier=%d (+%d pts)",
		player.Name,
		missions,
		tier,
		_points
	))
end

function ProgressionService.snapshot(player: Player): { missionsCompleted: number, campusTier: number }
	return {
		missionsCompleted = ProgressionService.getMissionsCompleted(player),
		campusTier = ProgressionService.getTier(player),
	}
end

return ProgressionService
