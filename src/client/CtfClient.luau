--!strict
--[[
	CTF HUD stub — score / join prompts; real Gui comes with greybox playtests.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Config = require(Shared:WaitForChild("Config"))

local CtfClient = {}

function CtfClient.mount(locale: string)
	print(string.format(
		"[CtfClient] %s | %s — first to %d",
		i18n.t("CtfJoin", locale :: any),
		i18n.t("WaitingPlayers", locale :: any),
		Config.CTF.ScoreToWin
	))
end

return CtfClient
