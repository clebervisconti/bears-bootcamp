--!strict
--[[
	Campaign item row (E6). Three slots on the left edge, above the
	thumbstick zone (HudSlots.items): Kit, Suco, Arremesso. Only in
	"campanha", only while playing, hidden while the left drawer is open.

	The client only asks: "item", slot, target. The server owns the
	inventory, checks every request and applies the effect (ItemService).
	  Kit      target = nearest standing teammate within 6 studs who needs
	           energy, else self (the server re-checks and may pick self).
	  Throw    target = where the camera centre points (mouse on desktop),
	           at most 40 studs away (the server clamps it again).
	A thin fill bar inside the slot shows a hold in progress (edge, never
	the centre). Keys: 3 / 4 / 5; gamepad D-pad right / L3 / L2. The key
	badge sits in a top strip and the caption below it (hidden on touch).
	Hidden while the left drawer, the shop drawer, pause or a modal is open.
	MatchChrome.paint never touches its visibility (HudOwnership).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local RealStick = require(script.Parent.Parent.Hud.RealStick)
local Slots = require(script.Parent.Parent.Hud.Slots)
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local HudHelpers = require(script.Parent.Parent.Hud.HudHelpers)
local HudTheme = require(script.Parent.Parent.Hud.HudTheme)

local ItemClient = {}

local player = Players.LocalPlayer
local THROW_RANGE = Balance.ThrowRange
local KIT_RANGE = (Balance.CampaignItems :: any).Kit.range

type Slot = { name: string, button: TextButton, caption: TextLabel, fill: Frame, badge: TextLabel }

local slots: { Slot } = {}
local bar: Frame? = nil
local hostGui: ScreenGui? = nil

local function fire(action: string, a: any?, b: any?)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action, a, b)
	end
end

local function campaign(): boolean
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	return state ~= nil and state:GetAttribute("Mode") == "campanha"
end

local function rootOf(p: Player): BasePart?
	local character = p.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function kitTarget(): Player?
	local mine = rootOf(player)
	if not mine then
		return nil
	end
	local best: Player? = nil
	local bestD = KIT_RANGE
	for _, other in Players:GetPlayers() do
		if other ~= player and other:GetAttribute("CampState") == "Standing" then
			local root = rootOf(other)
			local energy = other:GetAttribute("Health")
			if root and typeof(energy) == "number" and energy < 100 then
				local d = (root.Position - mine.Position).Magnitude
				if d <= bestD then
					best = other
					bestD = d
				end
			end
		end
	end
	return best
end

local function throwTarget(): Vector3?
	local cam = Workspace.CurrentCamera
	local mine = rootOf(player)
	if not cam or not mine then
		return nil
	end
	local screen: Vector2
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		screen = UserInputService:GetMouseLocation()
	else
		screen = cam.ViewportSize / 2
	end
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if player.Character then { player.Character } else {}
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	local point = if hit then hit.Position else ray.Origin + ray.Direction * THROW_RANGE
	local delta = point - mine.Position
	if delta.Magnitude > THROW_RANGE then
		point = mine.Position + delta.Unit * THROW_RANGE
	end
	return point
end

function ItemClient.use(slot: string)
	if not campaign() then
		return
	end
	if player:GetAttribute("ItemUse") == slot then
		fire("itemCancel")
		return
	end
	if slot == "kit" then
		fire("item", "kit", kitTarget())
	elseif slot == "suco" then
		fire("item", "suco")
	elseif slot == "throw" then
		fire("item", "throw", throwTarget())
	end
end

local function makeSlot(parent: Frame, name: string, key: string): Slot
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	btn.BackgroundTransparency = 0.05
	btn.AutoLocalize = false
	btn.Text = ""
	btn.ClipsDescendants = true
	btn.ZIndex = 6
	btn.Parent = parent
	HudHelpers.corner(btn, 8)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = HudTheme.Accent
	stroke.Thickness = 1
	stroke.Parent = btn
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.new(0, 0, 0, 5)
	fill.BackgroundColor3 = Color3.fromRGB(90, 200, 110)
	fill.BorderSizePixel = 0
	fill.ZIndex = 7
	fill.Parent = btn
	local caption = Instance.new("TextLabel")
	caption.Name = "Caption"
	caption.BackgroundTransparency = 1
	caption.Position = UDim2.fromOffset(2, 2)
	caption.Size = UDim2.new(1, -4, 1, -8)
	caption.Font = HudTheme.FontTitle
	caption.TextScaled = true
	caption.TextWrapped = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 9
	cap.MaxTextSize = 13
	cap.Parent = caption
	caption.TextColor3 = Color3.fromRGB(255, 255, 255)
	caption.AutoLocalize = false
	caption.ZIndex = 7
	caption.Parent = btn
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.Position = UDim2.new(1, -3, 0, 3)
	badge.Size = UDim2.fromOffset(14, 14)
	badge.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
	badge.Font = HudTheme.FontTitle
	badge.TextSize = 10
	badge.TextColor3 = Color3.fromRGB(255, 220, 160)
	badge.AutoLocalize = false
	badge.Text = key
	badge.ZIndex = 8
	badge.Parent = btn
	HudHelpers.corner(badge, 4)
	return { name = name, button = btn, caption = caption, fill = fill, badge = badge }
end

local function captionFor(slot: string): (string, boolean)
	local loc = "pt" :: any
	if slot == "kit" then
		local n = tonumber(player:GetAttribute("ItemKit")) or 0
		return i18n.f("SlotKit", loc, n), n > 0
	elseif slot == "suco" then
		local n = tonumber(player:GetAttribute("ItemSuco")) or 0
		return i18n.f("SlotSuco", loc, n), n > 0
	end
	local id = player:GetAttribute("ItemThrow")
	local n = tonumber(player:GetAttribute("ItemThrowN")) or 0
	if typeof(id) == "string" and id ~= "" and n > 0 then
		return i18n.f("Slot" .. id, loc, n), true
	end
	return i18n.t("SlotThrow", loc), false
end

local SLOT_KEYS = { "kit", "suco", "throw" }
local PAD_TEXT = { "D→", "L3", "L2" }
local KEY_TEXT = { "3", "4", "5" }

local function paint()
	local input = UserInputService.PreferredInput
	for index, s in slots do
		local text, has = captionFor(SLOT_KEYS[index])
		s.caption.Text = text
		s.button.BackgroundColor3 = if has
			then Color3.fromRGB(24, 24, 28)
			else Color3.fromRGB(44, 44, 48)
		s.caption.TextTransparency = if has then 0 else 0.45
		s.badge.Visible = input ~= Enum.PreferredInput.Touch
		s.badge.Text = if input == Enum.PreferredInput.Gamepad
			then PAD_TEXT[index]
			else KEY_TEXT[index]
		s.badge.Size = UDim2.fromOffset(if (utf8.len(s.badge.Text) or 1) > 1 then 20 else 14, 14)
		-- Caption under the key badge strip so the two never cover each other.
		local top = if s.badge.Visible then 17 else 2
		s.caption.Position = UDim2.fromOffset(2, top)
		s.caption.Size = UDim2.new(1, -4, 1, -(top + 7))
	end
end

local function playing(gui: ScreenGui): boolean
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	local phase = state and state:GetAttribute("Phase")
	if phase == "lost" or phase == "clear" then
		return false
	end
	if player:GetAttribute("CampState") ~= "Standing" then
		return false
	end
	-- The left drawer and the shop drawer share the item row's left box.
	for _, name in { "EdgeDrawer", "ShopDrawer" } do
		local drawer = gui:FindFirstChild(name)
		if drawer and drawer:IsA("GuiObject") and drawer.Visible then
			return false
		end
	end
	local pause = gui:FindFirstChild("PauseCard")
	if pause and pause:IsA("GuiObject") and pause.Visible then
		return false
	end
	return gui:GetAttribute("HudModal") ~= true
end

local function layout()
	local gui = hostGui
	local frame = bar
	if not gui or not frame then
		return
	end
	-- Cycle 4 finding 3: keep clear of the real touch thumbstick ring.
	local boxes = Slots.place(gui)
	local items = boxes.items
	local on = campaign() and items.w > 0 and playing(gui)
	frame.Visible = on
	if not on then
		return
	end
	frame.Position = UDim2.fromOffset(items.x, items.y)
	frame.Size = UDim2.fromOffset(items.w, items.h)
	local w, h = boxes.itemSize.w, boxes.itemSize.h
	local column = boxes.itemColumn.x == 1
	-- Gap from the box itself, so a scaled layout (cycle 4, TV) lines up.
	local gap = if column
		then math.max(0, math.floor((items.h - 3 * h) / 2))
		else math.max(0, math.floor((items.w - 3 * w) / 2))
	for index, s in slots do
		local offset = (index - 1) * ((if column then h else w) + gap)
		s.button.Position = if column
			then UDim2.fromOffset(0, offset)
			else UDim2.fromOffset(offset, 0)
		s.button.Size = UDim2.fromOffset(w, h)
	end
	paint()
end

function ItemClient.mount(gui: ScreenGui)
	hostGui = gui
	local frame = Instance.new("Frame")
	frame.Name = "ItemBar"
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.ZIndex = 6
	frame.Parent = gui
	bar = frame
	for index, name in { "ItemKit", "ItemSuco", "ItemThrow" } do
		local s = makeSlot(frame, name, KEY_TEXT[index])
		local key = SLOT_KEYS[index]
		s.button.Activated:Connect(function()
			ItemClient.use(key)
		end)
		table.insert(slots, s)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	task.spawn(RealStick.watch, layout)
	gui:GetAttributeChangedSignal("HudModal"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	player.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 4) == "Item" or name == "CampState" then
			layout()
		end
	end)
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if state then
			state.AttributeChanged:Connect(function(name)
				if name == "Mode" or name == "Phase" then
					layout()
				end
			end)
		end
		layout()
	end)
	local watched: { [Instance]: boolean } = {}
	local function watchChild(child: Instance)
		if watched[child] or not child:IsA("GuiObject") then
			return
		end
		if
			child.Name == "EdgeDrawer"
			or child.Name == "ShopDrawer"
			or child.Name == "PauseCard"
		then
			watched[child] = true
			child:GetPropertyChangedSignal("Visible"):Connect(layout)
		end
	end
	for _, child in gui:GetChildren() do
		watchChild(child)
	end
	gui.ChildAdded:Connect(watchChild)
	-- Hold progress: a fill bar inside the slot being used.
	RunService.RenderStepped:Connect(function()
		if not frame.Visible then
			return
		end
		local using = player:GetAttribute("ItemUse")
		local endAt = tonumber(player:GetAttribute("ItemUseEnd")) or 0
		for index, s in slots do
			if using == SLOT_KEYS[index] and endAt > 0 then
				local spec = (Balance.CampaignItems :: any)[if using == "kit" then "Kit" else "Suco"]
				local hold = spec.hold
				local left = endAt - Workspace:GetServerTimeNow()
				local alpha = math.clamp(1 - left / hold, 0, 1)
				s.fill.Size = UDim2.new(alpha, 0, 0, 5)
			elseif s.fill.Size.X.Scale ~= 0 then
				s.fill.Size = UDim2.new(0, 0, 0, 5)
			end
		end
	end)
	layout()
end

return ItemClient
