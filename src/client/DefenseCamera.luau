--!strict
--[[
	School defense camera. Zoom and Game Over stay above the floor, and the
	end card looks at the school instead of sitting inside a teacher.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local CampaignText = require(Shared:WaitForChild("Campaign"):WaitForChild("CampaignText"))

local DefenseCamera = {}

local player = Players.LocalPlayer
local FLOOR_Y = 1.6
local ending = false

local function defesa(): boolean
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	return state ~= nil and not CampaignText.isCampaign(state)
end

local function clampFloor(cam: Camera)
	local pos = cam.CFrame.Position
	if pos.Y >= FLOOR_Y then
		return
	end
	local lift = FLOOR_Y - pos.Y
	cam.CFrame += Vector3.new(0, lift, 0)
	cam.Focus += Vector3.new(0, lift, 0)
end

local function showEnd(cam: Camera)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(Vector3.new(8, 22, 62), Vector3.new(4, 4, 12))
	cam.Focus = CFrame.new(4, 4, 12)
end

function DefenseCamera.mount()
	RunService:BindToRenderStep(
		"BearsDefenseCamera",
		Enum.RenderPriority.Camera.Value + 2,
		function()
			if not defesa() then
				if ending then
					ending = false
					local cam = Workspace.CurrentCamera
					if cam then
						cam.CameraType = Enum.CameraType.Custom
						local hum = player.Character
							and player.Character:FindFirstChildOfClass("Humanoid")
						if hum then
							cam.CameraSubject = hum
						end
					end
				end
				return
			end
			local cam = Workspace.CurrentCamera
			if not cam then
				return
			end
			local state = ReplicatedStorage:FindFirstChild(Names.State)
			local phase = if state then state:GetAttribute("Phase") else nil
			if phase == "lost" or phase == "clear" then
				ending = true
				showEnd(cam)
				return
			end
			if ending then
				ending = false
				cam.CameraType = Enum.CameraType.Custom
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					cam.CameraSubject = hum
				end
			end
			clampFloor(cam)
		end
	)
end

return DefenseCamera
