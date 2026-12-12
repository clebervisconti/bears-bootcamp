--!strict
--[[
	Teams 2–4 players per side. Soft-balances until public matchmaking exists.
	Also mirrors assignment onto Roblox Team instances for spawn coloring.
]]

local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local TeamConfig = require(Shared:WaitForChild("Teams"):WaitForChild("TeamConfig"))

export type TeamId = "A" | "B"

local TeamService = {}

local assignment: { [number]: TeamId } = {}
local teamInstances: { [TeamId]: Team } = {} :: any

local function countTeam(teamId: TeamId): number
	local n = 0
	for _, id in assignment do
		if id == teamId then
			n += 1
		end
	end
	return n
end

local function ensureRobloxTeams()
	local function ensure(id: TeamId, name: string, color: BrickColor)
		local existing = Teams:FindFirstChild(name)
		local team: Team
		if existing and existing:IsA("Team") then
			team = existing
		else
			team = Instance.new("Team")
			team.Name = name
			team.AutoAssignable = false
			team.Parent = Teams
		end
		team.TeamColor = color
		teamInstances[id] = team
	end
	ensure("A", Config.Teams.Names.A, BrickColor.new("Bright red"))
	ensure("B", Config.Teams.Names.B, BrickColor.new("Bright blue"))
end

function TeamService.init()
	ensureRobloxTeams()
	Players.PlayerAdded:Connect(function(player)
		TeamService.assign(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		assignment[player.UserId] = nil
	end)
	for _, player in Players:GetPlayers() do
		TeamService.assign(player)
	end
	print(string.format(
		"[Teams] Ready — %d–%d players per team",
		TeamConfig.getMinPerTeam(),
		TeamConfig.getMaxPerTeam()
	))
end

function TeamService.assign(player: Player): TeamId
	local maxP = TeamConfig.getMaxPerTeam()
	local countA = countTeam("A")
	local countB = countTeam("B")
	local pick: TeamId = "A"
	if countA > countB and countB < maxP then
		pick = "B"
	elseif countB > countA and countA < maxP then
		pick = "A"
	elseif countA >= maxP and countB < maxP then
		pick = "B"
	elseif countB >= maxP and countA < maxP then
		pick = "A"
	elseif countA <= countB then
		pick = "A"
	else
		pick = "B"
	end
	assignment[player.UserId] = pick
	player:SetAttribute("TeamId", pick)
	local robloxTeam = teamInstances[pick]
	if robloxTeam then
		player.Team = robloxTeam
		player.Neutral = false
	end
	print(string.format("[Teams] %s → %s (A=%d B=%d)", player.Name, pick, countTeam("A"), countTeam("B")))
	return pick
end

function TeamService.getTeam(player: Player): TeamId?
	local id = assignment[player.UserId]
	if id == "A" or id == "B" then
		return id
	end
	local attr = player:GetAttribute("TeamId")
	if attr == "A" or attr == "B" then
		return attr
	end
	return nil
end

function TeamService.setTeam(player: Player, teamId: TeamId)
	assignment[player.UserId] = teamId
	player:SetAttribute("TeamId", teamId)
	local robloxTeam = teamInstances[teamId]
	if robloxTeam then
		player.Team = robloxTeam
		player.Neutral = false
	end
end

function TeamService.getCounts(): (number, number)
	return countTeam("A"), countTeam("B")
end

function TeamService.rosterValid(): boolean
	return TeamConfig.isValidRoster(countTeam("A"), countTeam("B"))
end

function TeamService.getPlayersOnTeam(teamId: TeamId): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if TeamService.getTeam(player) == teamId then
			table.insert(list, player)
		end
	end
	return list
end

return TeamService
