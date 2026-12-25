--!strict
--[[
	Studio only (cycle 5 item 2): sends every client harness line (PASS/FAIL,
	UI AUDIT RESULT / FAIL, see PlaytestLine) to the server, so PLAYTEST END
	counts client checks too (costume, item bar, hud, end card, audit).
	Nothing runs outside Studio or without PlaytestAuto.
]]

local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PlaytestLine = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Campaign"):WaitForChild("PlaytestLine")
)

local PlaytestRelay = {}

function PlaytestRelay.start()
	if not RunService:IsStudio() then
		return
	end
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("PlaytestReport", 15)
		if not remote or not remote:IsA("RemoteEvent") then
			return
		end
		LogService.MessageOut:Connect(function(msg, kind)
			if kind ~= Enum.MessageType.MessageOutput then
				return
			end
			if Workspace:GetAttribute("PlaytestAuto") ~= true then
				return
			end
			if PlaytestLine.classify(msg) or PlaytestLine.auditDetail(msg) then
				remote:FireServer(string.sub(msg, 1, 400))
			end
		end)
	end)
end

return PlaytestRelay
