--!strict
--[[
	Shared HUD chrome colors (school-inspired red / white / black).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HudTheme = {
	Bg = Color3.fromRGB(18, 18, 20),
	Panel = Color3.fromRGB(28, 28, 32),
	Text = Config.Colors.SchoolWhite,
	Accent = Config.Colors.SchoolRed,
	Muted = Color3.fromRGB(180, 180, 185),
	Blue = Config.Colors.TeamB,
	Stroke = Config.Colors.SchoolBlack,
}

return HudTheme
