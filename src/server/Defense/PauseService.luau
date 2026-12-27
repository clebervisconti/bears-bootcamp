--!strict
--[[
	Solo and group pause. The match clock, wave releases and zombie steps
	stop only while every player in the server has pause open. In solo
	that is the only player, so the break clock stops as soon as they pause.
]]

local Players = game:GetService("Players")

local PauseService = {}

local paused: { [Player]: boolean } = {}

function PauseService.set(player: Player, on: boolean)
	if on then
		paused[player] = true
	else
		paused[player] = nil
	end
	player:SetAttribute("Paused", on)
end

function PauseService.forget(player: Player)
	paused[player] = nil
end

function PauseService.frozen(): boolean
	local list = Players:GetPlayers()
	if #list == 0 then
		return false
	end
	for _, player in list do
		if paused[player] ~= true then
			return false
		end
	end
	return true
end

return PauseService
