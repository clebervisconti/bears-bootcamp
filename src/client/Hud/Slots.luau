--!strict
--[[
	One place where client modules get the HUD boxes, so every widget sees
	the same layout: HudSlots.place with the real touch thumbstick
	(RealStick, cycle 4 finding 3) and, in the campaign, the rail that shows
	only what can be used now (RailRule, cycle 4 finding 5; compact 96 px
	entries on canvases under 430 px). In defense the rail is unchanged.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudSlots = require(Shared:WaitForChild("Defense"):WaitForChild("HudSlots"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local RailRule = require(Shared:WaitForChild("Campaign"):WaitForChild("RailRule"))
local RealStick = require(script.Parent.RealStick)

local Slots = {}

function Slots.rail(canvasH: number): HudSlots.RailOpts?
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	if not state or state:GetAttribute("Mode") ~= "campanha" then
		return nil
	end
	local chapterState = state:GetAttribute("ChapterState")
	local phase = state:GetAttribute("Phase")
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local hud = pg and pg:FindFirstChild("SchoolHud")
	local open = hud and hud:GetAttribute("OpenDrawer")
	local show = RailRule.visible(
		if typeof(chapterState) == "string" then chapterState else nil,
		if typeof(phase) == "string" then phase else nil,
		if typeof(open) == "string" and open ~= "" then open else nil
	)
	return {
		show = { build = show.build, shop = show.shop, roles = show.roles, pause = show.pause },
		compactW = if canvasH < 430 then RailRule.CompactWidth else nil,
	}
end

-- Campaign big-screen scale (cycle 4 finding 6): TV / gamepad about 1.5x
-- at 1080p with a TV safe margin, large desktop canvases 1.2x. Defense: 1.
function Slots.scale(gui: GuiBase2d): HudSlots.Scale
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	if not state or state:GetAttribute("Mode") ~= "campanha" then
		return { k = 1, padX = 0, padY = 0 }
	end
	local size = gui.AbsoluteSize
	return HudSlots.scaleFor(
		size.X,
		size.Y,
		GuiService:IsTenFootInterface(),
		UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	)
end

function Slots.place(gui: GuiBase2d): { [string]: HudSlots.Box }
	local size = gui.AbsoluteSize
	local scale = Slots.scale(gui)
	-- Rail compactness is decided on the virtual (scaled) canvas height.
	local rail = Slots.rail((size.Y - 2 * scale.padY) / scale.k)
	return HudSlots.place(size.X, size.Y, RealStick.box(gui), rail, scale)
end

return Slots
