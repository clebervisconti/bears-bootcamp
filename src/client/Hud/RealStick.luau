--!strict
--[[
	Roblox's real touch thumbstick, measured (cycle 4 finding 3). On iPad 9
	the default ring sits about x 58-206, y 566-712 on a 1080 x 752 canvas,
	higher than the fixed 156 px zone the HUD assumed, so the item row sat on
	top of it.

	RealStick.box(gui) returns the ring in that gui's canvas pixels, or nil
	when there is no touch thumbstick:
	- dynamic thumbstick: the "ThumbstickStart" ring inside
	  TouchGui.TouchControlFrame.DynamicThumbstickFrame (its rest position,
	  shown while idle); if it is missing, the visible images in that frame;
	- classic thumbstick: TouchControlFrame.ThumbstickFrame itself.
	AbsolutePosition is one shared space for every ScreenGui, so the TouchGui
	inset is converted by subtracting this gui's own origin.
]]

local Players = game:GetService("Players")

local RealStick = {}

export type Box = { x: number, y: number, w: number, h: number }

local function union(a: Box?, b: Box): Box
	if not a then
		return b
	end
	local x = math.min(a.x, b.x)
	local y = math.min(a.y, b.y)
	return {
		x = x,
		y = y,
		w = math.max(a.x + a.w, b.x + b.w) - x,
		h = math.max(a.y + a.h, b.y + b.h) - y,
	}
end

local function rectOf(obj: GuiObject): Box
	return {
		x = obj.AbsolutePosition.X,
		y = obj.AbsolutePosition.Y,
		w = obj.AbsoluteSize.X,
		h = obj.AbsoluteSize.Y,
	}
end

local restKey = ""
local restBox: Box? = nil

-- Absolute (shared-space) box of the ring, or nil.
function RealStick.absolute(): Box?
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local tg = pg and pg:FindFirstChild("TouchGui")
	if not tg or not tg:IsA("ScreenGui") or not tg.Enabled then
		return nil
	end
	local dyn = tg:FindFirstChild("DynamicThumbstickFrame", true)
	if dyn and dyn:IsA("GuiObject") and dyn.Visible then
		-- The dynamic ring follows the finger while it is held; keep the
		-- first (rest) measurement for this frame size so the HUD does not
		-- jump during a touch.
		local key = string.format("%d,%d", dyn.AbsoluteSize.X, dyn.AbsoluteSize.Y)
		if restKey == key and restBox then
			return restBox
		end
		local start = dyn:FindFirstChild("ThumbstickStart", true)
		if start and start:IsA("GuiObject") and start.AbsoluteSize.X > 20 then
			restKey = key
			restBox = rectOf(start)
			return restBox
		end
		local found: Box? = nil
		for _, d in dyn:GetDescendants() do
			if d:IsA("ImageLabel") and d.Visible and d.AbsoluteSize.X > 20 then
				found = union(found, rectOf(d))
			end
		end
		if found then
			return found
		end
	end
	local classic = tg:FindFirstChild("ThumbstickFrame", true)
	if classic and classic:IsA("GuiObject") and classic.Visible and classic.AbsoluteSize.X > 20 then
		return rectOf(classic)
	end
	return nil
end

-- The ring in the canvas pixels of gui, or nil.
function RealStick.box(gui: GuiBase2d): Box?
	local abs = RealStick.absolute()
	if not abs then
		return nil
	end
	return {
		x = abs.x - gui.AbsolutePosition.X,
		y = abs.y - gui.AbsolutePosition.Y,
		w = abs.w,
		h = abs.h,
	}
end

-- Calls fn (deferred, coalesced) when the touch controls appear, change
-- size or move, so callers can re-run their layout.
function RealStick.watch(fn: () -> ())
	local queued = false
	local function bump()
		if queued then
			return
		end
		queued = true
		task.delay(0.2, function()
			queued = false
			fn()
		end)
	end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function hook(tg: Instance)
		if tg.Name ~= "TouchGui" then
			return
		end
		tg.DescendantAdded:Connect(function(d)
			if d.Name == "DynamicThumbstickFrame" or d.Name == "ThumbstickFrame" then
				if d:IsA("GuiObject") then
					d:GetPropertyChangedSignal("Visible"):Connect(bump)
					d:GetPropertyChangedSignal("AbsoluteSize"):Connect(bump)
				end
				bump()
			end
		end)
		for _, d in tg:GetDescendants() do
			if
				(d.Name == "DynamicThumbstickFrame" or d.Name == "ThumbstickFrame")
				and d:IsA("GuiObject")
			then
				d:GetPropertyChangedSignal("Visible"):Connect(bump)
				d:GetPropertyChangedSignal("AbsoluteSize"):Connect(bump)
			end
		end
		if tg:IsA("ScreenGui") then
			tg:GetPropertyChangedSignal("Enabled"):Connect(bump)
		end
		bump()
	end
	for _, child in pg:GetChildren() do
		hook(child)
	end
	pg.ChildAdded:Connect(hook)
end

return RealStick
