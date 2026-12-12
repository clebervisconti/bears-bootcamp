--!strict
--[[
	Capture the Flag stub — longer rounds, score-to-win, server authority later.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local i18n = require(Shared:WaitForChild("i18n"))

local CtfService = {}

local scoreA = 0
local scoreB = 0
local phase = "Waiting"

function CtfService.init()
	-- Bind later to Workspace.Campus.CTF (FlagStand_A/B + FlagAnchor, Spawn_*_*, Cover_*).
	-- Scoring / flag authority stays in this service — map names only. See docs/GREYBOX.md.
	print(string.format(
		"[CTF] Stub ready — win at %d, round %ds — %s",
		Config.CTF.ScoreToWin,
		Config.CTF.RoundSeconds,
		i18n.t("CtfJoin")
	))
end

function CtfService.getPhase(): string
	return phase
end

function CtfService.getScore(): (number, number)
	return scoreA, scoreB
end

function CtfService.recordCapture(teamId: string)
	if teamId == "A" then
		scoreA += 1
	elseif teamId == "B" then
		scoreB += 1
	end
	print(string.format("[CTF] %s — A:%d B:%d", i18n.t("CtfCapture"), scoreA, scoreB))
	if scoreA >= Config.CTF.ScoreToWin or scoreB >= Config.CTF.ScoreToWin then
		phase = "RoundEnd"
	end
end

function CtfService.resetRound()
	scoreA = 0
	scoreB = 0
	phase = "Waiting"
end

return CtfService
