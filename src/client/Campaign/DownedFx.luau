--!strict
--[[
	Downed feedback on this client (E12, cycle 3), campaign only:
	- the camera drops (Humanoid.CameraOffset 0 -> -2 studs, 0.4 s tween);
	- colours wash out (a local ColorCorrectionEffect, saturation -0.65);
	- the screen edges darken with a soft blue-grey gradient (four edge
	  frames, 10 % deep, in their own ScreenGui; the centre stays clear).
	Stronger while Out (sleeping). Everything goes back when the bear stands.
	Only this client sees it: the effect object is created locally.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local DownedFx = {}

local player = Players.LocalPlayer
local FADE = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local LEVELS = {
	Standing = { saturation = 0, edge = 1, drop = 0 },
	Downed = { saturation = -0.65, edge = 0.35, drop = -2 },
	Out = { saturation = -0.85, edge = 0.2, drop = -2 },
}

function DownedFx.mount()
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "CaidoCor"
	cc.Saturation = 0
	cc.Enabled = true
	cc.Parent = Lighting

	local gui = Instance.new("ScreenGui")
	gui.Name = "BordaCaido"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	-- Under every HUD gui, so buttons and labels stay bright on top.
	gui.DisplayOrder = -1
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local edges: { Frame } = {}
	-- side, position, size, gradient rotation (dark at the screen edge).
	for _, spec in
		{
			{ "Topo", UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.1), 90 },
			{ "Base", UDim2.fromScale(0, 0.9), UDim2.fromScale(1, 0.1), -90 },
			{ "Esquerda", UDim2.fromScale(0, 0), UDim2.fromScale(0.1, 1), 0 },
			{ "Direita", UDim2.fromScale(0.9, 0), UDim2.fromScale(0.1, 1), 180 },
		}
	do
		local f = Instance.new("Frame")
		f.Name = spec[1] :: string
		f.Position = spec[2] :: UDim2
		f.Size = spec[3] :: UDim2
		f.BackgroundColor3 = Color3.fromRGB(20, 28, 44)
		f.BackgroundTransparency = 0
		f.BorderSizePixel = 0
		f.Active = false
		f.Parent = gui
		local grad = Instance.new("UIGradient")
		grad.Rotation = spec[4] :: number
		grad.Transparency = NumberSequence.new(0.35, 1)
		grad.Parent = f
		table.insert(edges, f)
	end

	local current = "Standing"
	local function apply(level: string)
		if level == current then
			return
		end
		current = level
		local spec = LEVELS[level] or LEVELS.Standing
		TweenService:Create(cc, FADE, { Saturation = spec.saturation }):Play()
		gui.Enabled = level ~= "Standing"
		for _, f in edges do
			local grad = f:FindFirstChildOfClass("UIGradient")
			if grad then
				grad.Transparency = NumberSequence.new(spec.edge, 1)
			end
		end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			TweenService:Create(hum, FADE, { CameraOffset = Vector3.new(0, spec.drop, 0) }):Play()
		end
	end

	local function refresh()
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local campaign = state ~= nil and state:GetAttribute("Mode") == "campanha"
		local phase = state and state:GetAttribute("Phase")
		local camp = player:GetAttribute("CampState")
		if not campaign or phase == "lost" or phase == "clear" or typeof(camp) ~= "string" then
			apply("Standing")
		else
			apply(camp)
		end
	end

	player:GetAttributeChangedSignal("CampState"):Connect(refresh)
	player.CharacterAdded:Connect(function()
		current = "?"
		task.defer(refresh)
	end)
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if state then
			state:GetAttributeChangedSignal("Phase"):Connect(refresh)
			state:GetAttributeChangedSignal("Mode"):Connect(refresh)
		end
		refresh()
	end)
end

return DownedFx
