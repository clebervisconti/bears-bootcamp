--!strict
--[[
	Client input for paintball blaster — fires aim to server; never trusts HP locally.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local PaintballClient = {}

local player = Players.LocalPlayer
local equipped = false

local function getFireRemote(): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(Remotes.Folder)
	local ev = folder:WaitForChild(Remotes.PaintballFire)
	assert(ev:IsA("RemoteEvent"))
	return ev
end

local function toolEquipped(): boolean
	local character = player.Character
	if not character then
		return false
	end
	return character:FindFirstChild(Config.Paintball.ToolName) ~= nil
end

local function fire()
	if not toolEquipped() then
		return
	end
	if player:GetAttribute("InCtf") ~= true then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local direction = camera.CFrame.LookVector
	getFireRemote():FireServer(origin, direction)
end

function PaintballClient.mount()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.ButtonR2
		then
			fire()
		end
	end)

	-- Also support Tool.Activated if Tool is equipped
	local function hookCharacter(character: Model)
		character.ChildAdded:Connect(function(child)
			if child:IsA("Tool") and child.Name == Config.Paintball.ToolName then
				equipped = true
				child.Activated:Connect(fire)
			end
		end)
		character.ChildRemoved:Connect(function(child)
			if child.Name == Config.Paintball.ToolName then
				equipped = false
			end
		end)
	end

	if player.Character then
		hookCharacter(player.Character)
	end
	player.CharacterAdded:Connect(hookCharacter)

	local fx = ReplicatedStorage:WaitForChild(Remotes.Folder):WaitForChild(Remotes.PaintballFx)
	if fx:IsA("RemoteEvent") then
		fx.OnClientEvent:Connect(function(_payload)
			-- Server already spawns splat parts; reserved for local juice later.
		end)
	end

	print("[PaintballClient] Ready — click / tap to paint while CTF blaster equipped")
	local _ = equipped
end

return PaintballClient
