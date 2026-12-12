--!strict
--[[
	Teams 2–4 per side stub. Soft-balances until public matchmaking exists.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TeamConfig = require(Shared:WaitForChild("Teams"):WaitForChild("TeamConfig"))

local TeamServiceStub = {}

local assignment: { [number]: string } = {}

local function countTeam(teamId: string): number
	local n = 0
	for _, id in assignment do
		if id == teamId then
			n += 1
		end
	end
	return n
end

function TeamServiceStub.init()
	Players.PlayerAdded:Connect(function(player)
		TeamServiceStub.assign(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		assignment[player.UserId] = nil
	end)
	print(string.format(
		"[Teams] Stub — %d–%d players per team",
		TeamConfig.getMinPerTeam(),
		TeamConfig.getMaxPerTeam()
	))
end

function TeamServiceStub.assign(player: Player): string
	local maxP = TeamConfig.getMaxPerTeam()
	local countA = countTeam("A")
	local countB = countTeam("B")
	local pick = "A"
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
	print(string.format("[Teams] %s → %s (A=%d B=%d)", player.Name, pick, countTeam("A"), countTeam("B")))
	return pick
end

function TeamServiceStub.getTeam(player: Player): string?
	return assignment[player.UserId]
end

function TeamServiceStub.rosterValid(): boolean
	return TeamConfig.isValidRoster(countTeam("A"), countTeam("B"))
end

return TeamServiceStub
