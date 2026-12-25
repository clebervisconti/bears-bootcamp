--!strict
--[[
	Studio-only client check for the campaign item row (cycle 3, finding 1).
	Runs only when RunService:IsStudio() and Workspace.PlaytestAuto = true.

	Cause it guards: MatchChrome.paint() hid every SchoolHud child it did not
	know about on each state attribute change, so ItemBar flashed on and was
	hidden again by the next StatTempo tick (~1 s).

	When the player gets an item (ItemKit / ItemSuco / ItemThrowN go up) or
	the mode/phase changes, it waits until at least 3 StatTempo ticks have
	passed (max 8 s) and then compares SchoolHud.ItemBar.Visible with what it
	should be:
	  campanha, phase not lost/clear, CampState Standing, no drawer, no pause,
	  no HudModal  -> must be visible (any input, including Touch);
	  defesa       -> must be hidden.
	Prints, once per (mode, phase, input) key:
	  PASS item_bar_visible_<phase>_<input>
	  PASS item_bar_hidden_defesa_<input>
	  FAIL item_bar_...: <reason>
	  PASS item_bar_layout_<input> / FAIL item_bar_layout_<input>: <list>
	    (captions set, key badges shown except on touch and not under the
	    caption, slots >= 44 px, clear of the drawers, the bear line and the
	    thumbstick zone)
	plus "ITEM BAR skip <reason>" when the row is legitimately hidden.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local RealStick = require(script.Parent.Parent.Hud.RealStick)

local ItemBarCheck = {}

local player = Players.LocalPlayer

local function enabled(): boolean
	return RunService:IsStudio() and Workspace:GetAttribute("PlaytestAuto") == true
end

local function visibleChild(gui: Instance, name: string): boolean
	local child = gui:FindFirstChild(name)
	return child ~= nil and child:IsA("GuiObject") and child.Visible
end

-- Why the row may be hidden on purpose, or nil when it must be visible.
local function hiddenReason(state: Instance, gui: Instance): string?
	local phase = state:GetAttribute("Phase")
	if phase == "lost" or phase == "clear" then
		return "fase " .. tostring(phase)
	end
	if player:GetAttribute("CampState") ~= "Standing" then
		return "urso " .. tostring(player:GetAttribute("CampState"))
	end
	if visibleChild(gui, "EdgeDrawer") or visibleChild(gui, "ShopDrawer") then
		return "gaveta aberta"
	end
	if visibleChild(gui, "PauseCard") then
		return "pausa"
	end
	if gui:GetAttribute("HudModal") == true then
		return "HudModal"
	end
	return nil
end

local function rectOf(obj: GuiObject): { x: number, y: number, w: number, h: number }
	return {
		x = obj.AbsolutePosition.X,
		y = obj.AbsolutePosition.Y,
		w = obj.AbsoluteSize.X,
		h = obj.AbsoluteSize.Y,
	}
end

local function hits(
	a: { x: number, y: number, w: number, h: number },
	b: { x: number, y: number, w: number, h: number }
): boolean
	return a.w > 0
		and b.w > 0
		and a.x < b.x + b.w
		and b.x < a.x + a.w
		and a.y < b.y + b.h
		and b.y < a.y + a.h
end

-- Finding 2: captions and key badges readable; the row clear of the drawers,
-- the bear line and the thumbstick zone (bottom-left 156 px of the canvas,
-- plus Roblox's own TouchGui thumbstick frame when present).
local function layoutProblems(gui: ScreenGui, bar: GuiObject): { string }
	local problems = {}
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	for _, slot in bar:GetChildren() do
		if slot:IsA("GuiButton") then
			local caption = slot:FindFirstChild("Caption")
			local badge = slot:FindFirstChild("Badge")
			if
				not caption
				or not caption:IsA("TextLabel")
				or caption.Text == ""
				or not caption.Visible
			then
				table.insert(problems, slot.Name .. " sem legenda")
			end
			if badge and badge:IsA("TextLabel") then
				if badge.Visible == touch then
					table.insert(
						problems,
						slot.Name .. " tecla visivel=" .. tostring(badge.Visible)
					)
				end
				if
					caption
					and caption:IsA("GuiObject")
					and badge.Visible
					and hits(rectOf(caption), rectOf(badge))
				then
					table.insert(problems, slot.Name .. " legenda sob a tecla")
				end
			end
			if slot.AbsoluteSize.X < 44 or slot.AbsoluteSize.Y < 44 then
				table.insert(
					problems,
					string.format(
						"%s %dx%d < 44",
						slot.Name,
						slot.AbsoluteSize.X,
						slot.AbsoluteSize.Y
					)
				)
			end
		end
	end
	local barRect = rectOf(bar)
	for _, name in { "EdgeDrawer", "ShopDrawer" } do
		local d = gui:FindFirstChild(name)
		if d and d:IsA("GuiObject") and d.Visible and hits(barRect, rectOf(d)) then
			table.insert(problems, "sobre " .. name)
		end
	end
	local pg = player:FindFirstChild("PlayerGui")
	local camp = pg and pg:FindFirstChild("CampanhaHud")
	local fala = camp and camp:FindFirstChild("FalaUrso")
	if fala and fala:IsA("GuiObject") and fala.Visible and hits(barRect, rectOf(fala)) then
		table.insert(problems, "sobre FalaUrso")
	end
	local canvas = gui.AbsolutePosition
	local size = gui.AbsoluteSize
	local stick = { x = canvas.X, y = canvas.Y + size.Y - 156, w = 156, h = 156 }
	if hits(barRect, stick) then
		table.insert(problems, "na zona do analogico")
	end
	-- Cycle 4 finding 3: the REAL ring (dynamic or classic), measured. On
	-- iPad 9 it reaches higher than the 156 px zone; touching it fails.
	local ring = RealStick.absolute()
	if ring then
		local gap = math.max(
			ring.x - (barRect.x + barRect.w),
			barRect.x - (ring.x + ring.w),
			ring.y - (barRect.y + barRect.h),
			barRect.y - (ring.y + ring.h)
		)
		if gap < 4 then
			table.insert(
				problems,
				string.format(
					"sobre o analogico real (anel x=%d y=%d w=%d h=%d, folga %d)",
					ring.x,
					ring.y,
					ring.w,
					ring.h,
					gap
				)
			)
		end
	elseif touch then
		print("ITEM BAR stick n/a (sem TouchGui/analogico)")
	end
	return problems
end

local done: { [string]: boolean } = {}
local ticks = 0
local pending = false

local function report(state: Instance)
	local pg = player:FindFirstChild("PlayerGui")
	local gui = pg and pg:FindFirstChild("SchoolHud")
	if not gui then
		print("FAIL item_bar: SchoolHud ausente")
		return
	end
	local bar = gui:FindFirstChild("ItemBar")
	if not bar or not bar:IsA("GuiObject") then
		print("FAIL item_bar: ItemBar ausente")
		return
	end
	local mode = tostring(state:GetAttribute("Mode"))
	local phase = tostring(state:GetAttribute("Phase"))
	local input = UserInputService.PreferredInput.Name
	if mode ~= "campanha" then
		local key = "item_bar_hidden_defesa_" .. input
		if done[key] then
			return
		end
		done[key] = true
		if bar.Visible then
			print(string.format("FAIL %s: ItemBar visivel no modo %s", key, mode))
		else
			print("PASS " .. key)
		end
		return
	end
	local why = hiddenReason(state, gui)
	if why then
		print("ITEM BAR skip " .. why)
		return
	end
	local key = string.format("item_bar_visible_%s_%s", phase, input)
	if done[key] then
		return
	end
	done[key] = true
	local size = bar.AbsoluteSize
	if bar.Visible and size.X >= 44 and size.Y >= 44 then
		local problems = layoutProblems(gui :: ScreenGui, bar)
		if #problems == 0 then
			print("PASS item_bar_layout_" .. input)
		else
			print(string.format("FAIL item_bar_layout_%s: %s", input, table.concat(problems, "; ")))
		end
		print(
			string.format(
				"PASS %s pos=%d,%d size=%dx%d ticks=%d",
				key,
				bar.AbsolutePosition.X,
				bar.AbsolutePosition.Y,
				size.X,
				size.Y,
				ticks
			)
		)
	else
		print(
			string.format(
				"FAIL %s: Visible=%s size=%dx%d apos %d ticks de StatTempo",
				key,
				tostring(bar.Visible),
				size.X,
				size.Y,
				ticks
			)
		)
	end
end

local function schedule(state: Instance)
	if not enabled() or pending then
		return
	end
	pending = true
	local startTicks = ticks
	task.spawn(function()
		local deadline = os.clock() + 8
		-- Wait past several server republishes; the defect showed ~0.27 s after one.
		while os.clock() < deadline and ticks - startTicks < 3 do
			task.wait(0.25)
		end
		task.wait(0.5)
		pending = false
		report(state)
	end)
end

function ItemBarCheck.start()
	if not RunService:IsStudio() then
		return
	end
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if not state then
			return
		end
		state.AttributeChanged:Connect(function(name)
			if name == "StatTempo" then
				ticks += 1
			elseif name == "Phase" or name == "Mode" then
				schedule(state)
			end
		end)
		local last = 0
		player.AttributeChanged:Connect(function(name)
			if name == "ItemKit" or name == "ItemSuco" or name == "ItemThrowN" then
				local total = (tonumber(player:GetAttribute("ItemKit")) or 0)
					+ (tonumber(player:GetAttribute("ItemSuco")) or 0)
					+ (tonumber(player:GetAttribute("ItemThrowN")) or 0)
				if total > last then
					schedule(state)
				end
				last = total
			end
		end)
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			schedule(state)
		end)
		task.delay(10, function()
			schedule(state)
		end)
	end)
end

return ItemBarCheck
