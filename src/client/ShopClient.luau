--!strict
--[[
	Shop panel. The server decides price, order, and distance.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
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

local function fire(action: string, a: any)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action, a)
	end
end

local function fill()
	local locale = DefenseHud.locale()
	for _, child in list:GetChildren() do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local coins = player:GetAttribute("Coins") or 0
	for _, row in ROWS do
		local btn = Instance.new("TextButton")
		-- 44 px rows: big enough to tap on a phone (QA UI review).
		btn.Size = UDim2.new(1, 0, 0, 48)
		btn.BackgroundColor3 = HudTheme.PanelSoft
		btn.TextColor3 = HudTheme.Text
		btn.Font = HudTheme.FontBody
		btn.TextScaled = true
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
			if row.id == "Knife" then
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
	if value then
		fill()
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
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5
	gui.Parent = player:WaitForChild("PlayerGui")

	panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.52)
	panel.Size = UDim2.fromScale(0.48, 0.78)
	local minSize = Instance.new("UISizeConstraint")
	minSize.MinSize = Vector2.new(300, 0)
	minSize.Parent = panel
	panel.BackgroundColor3 = HudTheme.Bg
	panel.Visible = false
	panel.Active = true
	panel.Parent = gui
	HudHelpers.corner(panel, 10)
	HudHelpers.stroke(panel, HudTheme.Accent, 2)

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.fromScale(0.7, 0.08)
	title.Position = UDim2.fromScale(0.04, 0.02)
	title.Font = HudTheme.FontTitle
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = HudTheme.Text
	title.AutoLocalize = false
	title.Text = i18n.t("Shop", DefenseHud.locale())
	title.Parent = panel

	local explain = Instance.new("TextLabel")
	explain.Name = "Explain"
	explain.BackgroundTransparency = 1
	explain.Size = UDim2.fromScale(0.92, 0.08)
	explain.Position = UDim2.fromScale(0.04, 0.1)
	explain.Font = HudTheme.FontBody
	explain.TextScaled = true
	explain.TextXAlignment = Enum.TextXAlignment.Left
	explain.TextColor3 = HudTheme.Muted
	explain.AutoLocalize = false
	explain.Text = i18n.t("CoinsExplain", DefenseHud.locale())
	explain.Parent = panel

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.fromScale(0.98, 0.02)
	close.Size = UDim2.fromScale(0.22, 0.1)
	local closeMin = Instance.new("UISizeConstraint")
	closeMin.MinSize = Vector2.new(72, 40)
	closeMin.Parent = close
	close.BackgroundColor3 = HudTheme.Accent
	close.TextColor3 = HudTheme.Text
	close.Font = HudTheme.FontTitle
	close.TextScaled = true
	close.AutoLocalize = false
	close.Text = i18n.t("Close", DefenseHud.locale())
	close.Modal = true
	close.Parent = panel
	HudHelpers.corner(close, 6)
	close.MouseButton1Click:Connect(function()
		setOpen(false)
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromScale(0.04, 0.2)
	scroll.Size = UDim2.fromScale(0.92, 0.76)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.Parent = panel
	list = scroll
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	DefenseHud.on("shop", function()
		setOpen(not open)
		title.Text = i18n.t("Shop", DefenseHud.locale())
		explain.Text = i18n.t("CoinsExplain", DefenseHud.locale())
		close.Text = i18n.t("Close", DefenseHud.locale())
	end)
	DefenseHud.on("locale", function()
		title.Text = i18n.t("Shop", DefenseHud.locale())
		explain.Text = i18n.t("CoinsExplain", DefenseHud.locale())
		close.Text = i18n.t("Close", DefenseHud.locale())
		if open then
			fill()
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "ShopPrompt" then
			setOpen(true)
			title.Text = i18n.t("Shop", DefenseHud.locale())
			explain.Text = i18n.t("CoinsExplain", DefenseHud.locale())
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
end

return ShopClient
