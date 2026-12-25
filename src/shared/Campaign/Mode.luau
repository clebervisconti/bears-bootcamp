--!strict
--[[
	Resolves the game mode once on the server. Config.Mode is the committed
	default. Only inside Studio, a Workspace attribute GameMode overrides it.
	Clients read the server's choice from the state folder attribute "Mode".
]]

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Names = require(script.Parent.Names)

local Mode = {}

export type GameMode = Config.GameMode

function Mode.resolve(): GameMode
	local mode: GameMode = Config.Mode
	if RunService:IsStudio() then
		local override = Workspace:GetAttribute(Names.Studio.GameMode)
		if override == "defesa" or override == "campanha" then
			mode = override
		elseif override ~= nil then
			warn("[Bears Bootcamp] GameMode attribute ignored: use defesa or campanha")
		end
	end
	return mode
end

function Mode.studioFlag(name: string): boolean
	return RunService:IsStudio() and Workspace:GetAttribute(name) == true
end

return Mode
