--!strict
--[[
	Cycle 5 item 9: the chapter 3 courtyard was close to black away from the
	lamps. While this bear stands in the courtyard (Act1Layout "Patio"), the
	local Ambient / OutdoorAmbient rise a little (Lift), and go back when it
	leaves. Client only, campaign only; never touches defense.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Campaign"):WaitForChild("Act1Layout"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local CourtyardLight = {}

-- Cycle 6 item 3: a zombie at 60 studs must read (moonlight + lamps).
CourtyardLight.Lift = { 30, 30, 38 }
-- B11: rest rooms get a warm lift (bear, door, board and ammo box at a glance).
CourtyardLight.RestLift = { 34, 26, 14 }
CourtyardLight.Rooms = {
	Patio = CourtyardLight.Lift,
	Descanso0 = CourtyardLight.RestLift,
	Descanso1 = CourtyardLight.RestLift,
	Descanso2 = CourtyardLight.RestLift,
}

local function add(c: Color3, lift: { number }): Color3
	return Color3.fromRGB(
		math.min(255, math.floor(c.R * 255 + lift[1])),
		math.min(255, math.floor(c.G * 255 + lift[2])),
		math.min(255, math.floor(c.B * 255 + lift[3]))
	)
end

function CourtyardLight.mount()
	local rects = {}
	for id, lift in CourtyardLight.Rooms do
		local r = Layout.rect(id)
		if r then
			table.insert(rects, { r = r, lift = lift })
		end
	end
	local o = Layout.Origin
	local base: { Color3 }? = nil
	local inside: { number }? = nil
	local info = TweenInfo.new(1.2, Enum.EasingStyle.Sine)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local state = ReplicatedStorage:FindFirstChild(Names.State)
			if not state or state:GetAttribute("Mode") ~= "campanha" then
				continue
			end
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local now: { number }? = nil
			if root and root:IsA("BasePart") then
				local x, z = root.Position.X - o.x, root.Position.Z - o.z
				for _, e in rects do
					local r = e.r
					if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then
						now = e.lift
					end
				end
			end
			if now ~= inside then
				if inside == nil then
					base = { Lighting.Ambient, Lighting.OutdoorAmbient }
				end
				inside = now
				local b = base
				if b then
					TweenService:Create(Lighting, info, {
						Ambient = if now then add(b[1], now) else b[1],
						OutdoorAmbient = if now then add(b[2], now) else b[2],
					}):Play()
				end
			end
		end
	end)
end

return CourtyardLight
