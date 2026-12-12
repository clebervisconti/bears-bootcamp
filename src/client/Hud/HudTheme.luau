--!strict
--[[
	Shared HUD chrome — Leopoldina-inspired red / white / black,
	tuned for ~11-year-old readability (big type, clear contrast).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local HudTheme = {
	Bg = Color3.fromRGB(16, 16, 18),
	Panel = Color3.fromRGB(24, 24, 28),
	PanelSoft = Color3.fromRGB(34, 34, 40),
	Text = Config.Colors.SchoolWhite,
	Accent = Config.Colors.SchoolRed,
	Muted = Color3.fromRGB(168, 170, 178),
	Blue = Config.Colors.TeamB,
	Stroke = Config.Colors.SchoolBlack,
	Success = Color3.fromRGB(64, 180, 96),
	Warn = Config.Colors.MissionGlow,
	FontTitle = Enum.Font.GothamBold,
	FontBody = Enum.Font.Gotham,
	FontSmall = Enum.Font.Gotham,
	-- Kid-friendly sizes (Studio / console-ish distance)
	TitleSize = 20,
	BodySize = 15,
	SmallSize = 13,
	ButtonSize = 16,
	Corner = 10,
	ButtonCorner = 8,
	StrokeThick = 2,
}

return HudTheme
