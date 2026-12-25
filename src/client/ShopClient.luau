--!strict
--[[
	Shop panel. The server decides price, order, and distance.
]]

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local AmmoRule = require(Shared:WaitForChild("Campaign"):WaitForChild("AmmoRule"))
local ChapterRule = require(Shared:WaitForChild("Campaign"):WaitForChild("ChapterRule"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DefenseHud = require(script.Parent.DefenseHud)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local HudTheme = require(script.Parent.Hud.HudTheme)
local MenuGate = require(script.Parent.MenuGate)

local ShopClient = {}

local player = Players.LocalPlayer
local panel: Frame
local list: ScrollingFrame
local explain: TextLabel? = nil
local open = false

local ROWS = {
	{ id = "Knife", price = 0 },
	{ id = "Hammer", price = Balance.Weapons.Hammer.price },
	{ id = "Bat", price = Balance.Weapons.Bat.price },
	{ id = "Pistol", price = Balance.Weapons.Pistol.price },
	{ id = "Pump", price = Balance.Weapons.Pump.price },
	{ id = "PistolAmmo", price = Balance.Ammo.PistolAmmo.price },
	{ id = "PumpAmmo", price = Balance.Ammo.PumpAmmo.price },
	{ id = "Trap", price = Balance.TrapPrice },
}

-- Campaign (E6): the rest-room shop also sells the items, prices from Balance.
local function rowsNow(): { { id: string, price: number } }
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	if not state or state:GetAttribute("Mode") ~= "campanha" then
		return ROWS
	end
	local list = table.clone(ROWS)
	-- B9: campaign weapon prices (Pump 600).
	for i, row in list do
		if (Balance.Weapons :: any)[row.id] then
			list[i] = { id = row.id, price = Balance.weaponPrice(row.id, true) }
		end
	end
	for _, id in Balance.CampaignItemOrder do
		local spec = (Balance.CampaignItems :: any)[id]
		if spec then
			table.insert(list, { id = id, price = spec.price })
		end
	end
	return list
end

local function owned(id: string): boolean
	if id == "Knife" then
		return true
	end
	if id == "Hammer" then
		return player:GetAttribute("OwnsHammer") == true
	end
	if id == "Bat" then
		return player:GetAttribute("OwnsBat") == true
	end
	if id == "Pistol" then
		return player:GetAttribute("OwnsPistol") == true
	end
	if id == "Pump" then
		return player:GetAttribute("OwnsPump") == true
	end
	return false
end

-- Cycle 7c item 4: campaign ammo rows say "Munição cheia" with a full
-- reserve (defense rows unchanged).
local AMMO_WEAPON = { PistolAmmo = "Pistol", PumpAmmo = "Pump" }
local function ammoFullRow(id: string): boolean
	local weapon = AMMO_WEAPON[id]
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	if not weapon or not state or state:GetAttribute("Mode") ~= "campanha" then
		return false
	end
	local reserve = player:GetAttribute(id)
	local max = (Balance.AmmoMax :: any)[weapon]
	return AmmoRule.shopRow(
		owned(weapon),
		if typeof(reserve) == "number" then reserve else 0,
		if typeof(max) == "number" then max else math.huge
	) == "full"
end

local function fire(action: string, a: any)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action, a)
	end
end

local function nearShop(): boolean
	-- Cycle 7b item 1: the campaign sells anywhere in FinalePrep and the
	-- finale pauses (the server decides; this only picks the hint text).
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	if
		state
		and state:GetAttribute("Mode") == "campanha"
		and ChapterRule.shopAnywhere(
			state:GetAttribute("ChapterState"),
			state:GetAttribute("Phase")
		)
	then
		return true
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	for _, inst in CollectionService:GetTagged(Names.Tags.Shop) do
		if inst:IsA("BasePart") and (inst.Position - root.Position).Magnitude <= 14 then
			return true
		end
	end
	return false
end

local function paintExplain()
	if not explain then
		return
	end
	local locale = DefenseHud.locale()
	explain.Text = if nearShop() then i18n.t("CoinsExplain", locale) else i18n.t("ShopFar", locale)
	explain.TextColor3 = if nearShop() then HudTheme.Muted else Color3.fromRGB(255, 220, 160)
end

local function fill()
	local locale = DefenseHud.locale()
	for _, child in list:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local coins = player:GetAttribute("Coins") or 0
	for _, row in rowsNow() do
		local btn = Instance.new("TextButton")
		-- 44 px rows: big enough to tap on a phone (QA UI review).
		btn.Size = UDim2.new(1, 0, 0, 56)
		btn.BackgroundColor3 = HudTheme.PanelSoft
		btn.TextColor3 = HudTheme.Text
		btn.Font = HudTheme.FontBody
		btn.TextSize = 14
		btn.TextWrapped = true
		btn.TextScaled = false
		btn.AutoLocalize = false
		btn.TextXAlignment = Enum.TextXAlignment.Left
		local name = i18n.t(row.id, locale)
		local spec = (Balance.Weapons :: any)[row.id]
		if spec then
			name ..= string.format("  %s %d", i18n.t("DamageWord", locale), spec.damage)
		end
		if
			row.id == "Knife"
			or (
				row.id ~= "Pieces"
				and row.id ~= "Trap"
				and row.id ~= "PistolAmmo"
				and row.id ~= "PumpAmmo"
				and owned(row.id)
			)
		then
			btn.Text = "  " .. name .. " — " .. i18n.t("Owned", locale)
			btn.AutoButtonColor = false
		elseif ammoFullRow(row.id) then
			btn.Text = "  " .. name .. " — " .. i18n.t("Full", locale)
			btn.AutoButtonColor = false
			btn.BackgroundColor3 = Color3.fromRGB(48, 48, 52)
		else
			btn.Text = "  " .. name .. " — " .. i18n.f("Price", locale, row.price)
			if typeof(coins) == "number" and coins < row.price then
				btn.BackgroundColor3 = Color3.fromRGB(48, 48, 52)
			end
		end
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = 20
		cap.MinTextSize = 11
		cap.Parent = btn
		HudHelpers.corner(btn, 6)
		btn.Parent = list
		btn.MouseButton1Click:Connect(function()
			if row.id == "Knife" or ammoFullRow(row.id) then
				return
			end
			if
				row.price > 0
				and owned(row.id)
				and row.id ~= "PistolAmmo"
				and row.id ~= "PumpAmmo"
				and row.id ~= "Pieces"
				and row.id ~= "Trap"
			then
				return
			end
			fire("buy", row.id)
			task.delay(0.2, fill)
		end)
	end
end

local function setOpen(value: boolean)
	open = value
	panel.Visible = value
	MenuGate.set(value)
	GuiService.SelectedObject = if value then list:FindFirstChildWhichIsA("TextButton") else nil
	UserInputService.MouseIconEnabled = true
	player:SetAttribute("ShopOpen", value)
	if value then
		fill()
		paintExplain()
		local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
		local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer("sawShop")
		end
	end
end

function ShopClient.mount()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SchoolShop"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0, 0)
	panel.Position = UDim2.fromOffset(8, 72)
	panel.Size = UDim2.fromOffset(260, 560)
	panel.BackgroundColor3 = HudTheme.Bg
	panel.Visible = false
	panel.Active = true
	panel.ClipsDescendants = true
	panel.Parent = gui
	HudHelpers.corner(panel, 10)
	HudHelpers.stroke(panel, HudTheme.Accent, 2)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -56, 0, 32)
	title.Position = UDim2.fromOffset(12, 8)
	title.Font = HudTheme.FontTitle
	title.TextSize = 18
	title.TextScaled = false
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = HudTheme.Text
	title.AutoLocalize = false
	title.Text = i18n.t("Shop", DefenseHud.locale())
	title.Parent = panel

	explain = Instance.new("TextLabel")
	explain.Name = "Explain"
	explain.BackgroundTransparency = 1
	explain.Size = UDim2.new(1, -24, 0, 40)
	explain.Position = UDim2.fromOffset(12, 40)
	explain.Font = HudTheme.FontBody
	explain.TextSize = 13
	explain.TextWrapped = true
	explain.TextScaled = false
	explain.TextXAlignment = Enum.TextXAlignment.Left
	explain.TextColor3 = HudTheme.Muted
	explain.AutoLocalize = false
	explain.Text = i18n.t("CoinsExplain", DefenseHud.locale())
	explain.Parent = panel

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 8)
	close.Size = UDim2.fromOffset(32, 32)
	close.BackgroundColor3 = HudTheme.Accent
	close.TextColor3 = HudTheme.Text
	close.Font = HudTheme.FontTitle
	close.TextSize = 18
	close.TextScaled = false
	close.AutoLocalize = false
	close.Text = "X"
	close.Modal = true
	close.Parent = panel
	HudHelpers.corner(close, 6)
	close.MouseButton1Click:Connect(function()
		setOpen(false)
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromOffset(8, 82)
	scroll.Size = UDim2.new(1, -16, 1, -94)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ClipsDescendants = true
	scroll.Parent = panel
	local listPad = Instance.new("UIPadding")
	listPad.PaddingBottom = UDim.new(0, 10)
	listPad.PaddingRight = UDim.new(0, 4)
	listPad.Parent = scroll
	list = scroll
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	DefenseHud.on("shop", function()
		setOpen(not open)
		title.Text = i18n.t("Shop", DefenseHud.locale())
		paintExplain()
		close.Text = "X"
	end)
	-- Cycle 7c item 4: repaint an open Loja when an ammo row turns full or
	-- stops being full (box pickup, reload), not on every shot.
	for id in AMMO_WEAPON do
		local was = ammoFullRow(id)
		player:GetAttributeChangedSignal(id):Connect(function()
			local now = ammoFullRow(id)
			if now ~= was then
				was = now
				if open then
					fill()
				end
			end
		end)
	end
	DefenseHud.on("locale", function()
		title.Text = i18n.t("Shop", DefenseHud.locale())
		paintExplain()
		close.Text = "X"
		if open then
			fill()
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "ShopPrompt" then
			setOpen(true)
			title.Text = i18n.t("Shop", DefenseHud.locale())
			paintExplain()
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not open or processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.Q then
			setOpen(false)
		end
	end)
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		if not open then
			return
		end
		since += dt
		if since < 0.2 then
			return
		end
		since = 0
		paintExplain()
	end)
end

function ShopClient.isOpen(): boolean
	return open
end

function ShopClient.open()
	if not open then
		setOpen(true)
	end
end

function ShopClient.close()
	if open then
		setOpen(false)
	end
end

return ShopClient
