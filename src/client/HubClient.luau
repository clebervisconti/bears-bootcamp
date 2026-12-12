--!strict
--[[
	Hub UI stub — mission picker copy only until ScreenGui is greyboxed.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MissionTypes = require(Shared:WaitForChild("Hub"):WaitForChild("MissionTypes"))
local i18n = require(Shared:WaitForChild("i18n"))

local HubClient = {}

function HubClient.mount(locale: string)
	print(string.format("[HubClient] %s", i18n.t("HubWelcome", locale :: any)))
	for _, mission in MissionTypes.Catalog do
		print(string.format(
			"[HubClient] mission stub %s (%ds, solo=%s)",
			mission.id,
			mission.estimatedSeconds,
			tostring(mission.soloFriendly)
		))
	end
end

return HubClient
