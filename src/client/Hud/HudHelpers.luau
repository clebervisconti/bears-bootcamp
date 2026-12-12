--!strict
--[[
	Tiny HUD helpers for the school defense chrome.
]]

local HudTheme = require(script.Parent.HudTheme)

local HudHelpers = {}

function HudHelpers.corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or HudTheme.Corner)
	c.Parent = parent
	return c
end

function HudHelpers.stroke(parent: Instance, color: Color3?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or HudTheme.Accent
	s.Thickness = thickness or HudTheme.StrokeThick
	s.Parent = parent
	return s
end

return HudHelpers
