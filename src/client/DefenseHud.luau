--!strict
--[[
	School HUD. Scale frames, DeviceSafeInsets, authored PT/EN, AutoLocalize off.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local HudTheme = require(script.Parent.Hud.HudTheme)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local LocaleController = require(script.Parent.LocaleController)
local MaterialIcons = require(script.Parent.MaterialIcons)
local Workspace = game:GetService("Workspace")

local DefenseHud = {}

local player = Players.LocalPlayer
local locale = LocaleController.get()
local handlers: { [string]: () -> () } = {}
local building = false

local banner: TextLabel
local detail: TextLabel
local stats: TextLabel
local lifeFill: Frame
local lifeText: TextLabel
local toastLabel: TextLabel
local readyBtn: TextButton
local retryBtn: TextButton
local shopBtn: TextButton
local buildBtn: TextButton
local reloadBtn: TextButton
local fallen: TextLabel
local counts: { [string]: TextLabel } = {}
local watching: Player? = nil

local function label(parent: Instance, name: string, size: UDim2, pos: UDim2): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundColor3 = HudTheme.Panel
	text.BackgroundTransparency = 0.15
	text.TextColor3 = HudTheme.Text
	text.Font = HudTheme.FontBody
	text.TextScaled = true
	text.TextWrapped = true
	text.AutoLocalize = false
	text.Size = size
	text.Position = pos
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Parent = parent
	HudHelpers.corner(text, 8)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = text
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 12
	cap.MaxTextSize = 28
	cap.Parent = text
	return text
end

local function button(parent: Instance, name: string, pos: UDim2): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.Position = pos
	btn.Size = UDim2.fromScale(0.2, 0.07)
	btn.BackgroundColor3 = HudTheme.Panel
	btn.TextColor3 = HudTheme.Text
	btn.Font = HudTheme.FontTitle
	btn.TextScaled = true
	btn.AutoLocalize = false
	btn.Parent = parent
	HudHelpers.corner(btn, 8)
	HudHelpers.stroke(btn, HudTheme.Accent, 2)
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 22
	cap.MinTextSize = 12
	cap.Parent = btn
	return btn
end

function DefenseHud.on(name: string, fn: () -> ())
	handlers[name] = fn
end

-- Run a HUD action as if its button was pressed (keyboard and gamepad use this).
function DefenseHud.press(name: string)
	if name == "ready" and retryBtn and retryBtn.Visible then
		name = "retry"
	end
	local fn = handlers[name]
	if fn then
		fn()
	end
end

function DefenseHud.setBuildLabel(value: boolean)
	building = value
	buildBtn.Text = i18n.t(if building then "BuildOff" else "Build", locale)
end

-- While out of the round, the camera follows a friend who is still playing.
local function spectate(out: boolean)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	if not out then
		if watching then
			watching = nil
			local own = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if own then
				cam.CameraSubject = own
			end
		end
		return
	end
	if watching and watching.Parent and watching:GetAttribute("Finished") ~= true then
		return
	end
	watching = nil
	for _, other in Players:GetPlayers() do
		local hum = other ~= player and other.Character and other.Character:FindFirstChildOfClass("Humanoid")
		if hum and other:GetAttribute("Finished") ~= true then
			watching = other
			cam.CameraSubject = hum
			return
		end
	end
end

local function refresh()
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	local phase = if state then state:GetAttribute("Phase") else "build"
	local wave = if state then state:GetAttribute("Wave") else 1
	local clock = if state then state:GetAttribute("Clock") else 0
	local remaining = if state then state:GetAttribute("Remaining") else 0
	local quota = if state then state:GetAttribute("Quota") else 0
	local left = if state then state:GetAttribute("Left") else 0
	if typeof(left) ~= "number" then
		left = 0
	end
	local releasing = if state then state:GetAttribute("Releasing") else false
	local bannerKey = if state then state:GetAttribute("Banner") else "Hold"
	if typeof(wave) ~= "number" then
		wave = 1
	end
	if typeof(clock) ~= "number" then
		clock = 0
	end
	if typeof(remaining) ~= "number" then
		remaining = 0
	end
	if typeof(quota) ~= "number" then
		quota = 0
	end
	if typeof(bannerKey) ~= "string" then
		bannerKey = "Hold"
	end
	banner.Text = i18n.t(bannerKey, locale)
	local countLine = if left == 1
		then i18n.f("ZombieCountOne", locale, quota)
		else i18n.f("ZombieCount", locale, left, quota)
	local cam = workspace.CurrentCamera
	local short = cam ~= nil and cam.ViewportSize.Y < 450
	if phase == "wave" then
		if short then
			detail.Text = i18n.f("Wave", locale, wave) .. " · " .. countLine .. " · " .. i18n.f("Clock", locale, clock)
		elseif releasing then
			detail.Text = countLine .. "\n" .. i18n.f("Clock", locale, clock)
		else
			detail.Text = countLine .. "\n" .. i18n.t("FinishDetail", locale)
		end
	elseif phase == "clear" then
		detail.Text = i18n.t("SafeDetail", locale)
	elseif phase == "lost" then
		local cause = if bannerKey == "TrophyLost" then "TrophyLostDetail" else "LostDetail"
		detail.Text = i18n.t(cause, locale)
	elseif phase == "break" then
		detail.Text = i18n.f("BreakDetail", locale, clock)
	else
		detail.Text = i18n.f("BreakDetail", locale, clock)
	end
	local health = player:GetAttribute("Health") or 100
	local coins = player:GetAttribute("Coins") or 0
	if lifeFill then
		local max = Balance.Health
		local share = math.clamp((tonumber(health) or 0) / max, 0, 1)
		lifeFill.Size = UDim2.fromScale(share, 1)
		lifeFill.BackgroundColor3 = if share > 0.5
			then Color3.fromRGB(60, 200, 90)
			elseif share > 0.25 then Color3.fromRGB(240, 180, 40)
			else Color3.fromRGB(220, 40, 50)
		lifeText.Text = string.format("%s %d / %d", i18n.t("Health", locale), math.ceil(tonumber(health) or 0), max)
	end
	-- Health has its own bar in the top-left corner.
	stats.Text = string.format("%s %s", i18n.t("CoinsWord", locale), tostring(coins))
	local equipped = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if equipped and equipped:GetAttribute("WeaponId") == "Pistol" then
		local mag = tonumber(player:GetAttribute("PistolMag")) or 0
		local reserve = tonumber(player:GetAttribute("PistolAmmo")) or 0
		stats.Text ..= string.format("\n%s %d / %d", i18n.t("Bullets", locale), mag, reserve)
		if mag + reserve <= 12 then
			stats.Text ..= "\n" .. i18n.t("LowAmmo", locale)
		end
		if mag <= 0 and reserve <= 0 then
			stats.Text ..= "\n" .. i18n.t("EmptyMelee", locale)
		end
	end
	if player:GetAttribute("Downed") == true then
		stats.Text ..= "\n" .. i18n.t("Downed", locale)
	end
	for id, count in counts do
		count.Text = tostring(player:GetAttribute(id) or 0)
	end
	readyBtn.Visible = phase == "build" or phase == "break"
	-- After a win the same button starts a new match (QA A2).
	retryBtn.Visible = phase == "lost" or phase == "clear"
	readyBtn.Text = i18n.t("Ready", locale)
	retryBtn.Text = i18n.t(if phase == "clear" then "PlayAgain" else "Retry", locale)
	local out = player:GetAttribute("Finished") == true and phase ~= "lost" and phase ~= "clear"
	fallen.Visible = out
	fallen.Text = i18n.t("YouFell", locale)
	spectate(out)
	shopBtn.Text = i18n.t("Shop", locale)
	buildBtn.Text = i18n.t(if building then "BuildOff" else "Build", locale)
	reloadBtn.Text = i18n.t("Reload", locale)
end

function DefenseHud.mount()
	locale = LocaleController.get()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SchoolHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local fit = Instance.new("UIScale")
	fit.Name = "Fit"
	fit.Parent = gui
	local function fitScale()
		local camera = workspace.CurrentCamera
		local y = if camera then camera.ViewportSize.Y else 800
		fit.Scale = math.clamp(y / 800, 0.7, 1)
	end
	fitScale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)
	end

	-- Right side: one status panel (phase, wave, money, materials) and, under it,
	-- the action buttons in a grid of 44 px cells, so they stay tappable on a
	-- phone and close up when one hides (QA UI review).
	local panel = Instance.new("Frame")
	panel.Name = "Status"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.fromScale(0.99, 0.17)
	panel.Size = UDim2.fromScale(0.26, 0.34)
	panel.BackgroundColor3 = HudTheme.Panel
	panel.BackgroundTransparency = 0.2
	panel.Parent = gui
	HudHelpers.corner(panel, 10)
	HudHelpers.stroke(panel, HudTheme.Accent, 1)
	local panelMin = Instance.new("UISizeConstraint")
	panelMin.MinSize = Vector2.new(190, 120)
	panelMin.Parent = panel
	local panelPad = Instance.new("UIPadding")
	panelPad.PaddingTop = UDim.new(0, 4)
	panelPad.PaddingBottom = UDim.new(0, 4)
	panelPad.PaddingLeft = UDim.new(0, 4)
	panelPad.PaddingRight = UDim.new(0, 4)
	panelPad.Parent = panel
	local stack = Instance.new("UIListLayout")
	stack.SortOrder = Enum.SortOrder.LayoutOrder
	stack.Padding = UDim.new(0, 3)
	stack.Parent = panel
	banner = label(panel, "Banner", UDim2.fromScale(1, 0.2), UDim2.new())
	banner.LayoutOrder = 1
	banner.Font = HudTheme.FontTitle
	banner.BackgroundTransparency = 1
	detail = label(panel, "Detail", UDim2.fromScale(1, 0.36), UDim2.new())
	detail.LayoutOrder = 2
	detail.BackgroundTransparency = 1
	stats = label(panel, "Stats", UDim2.fromScale(1, 0.2), UDim2.new())
	stats.LayoutOrder = 3
	stats.BackgroundTransparency = 1
	stats.TextXAlignment = Enum.TextXAlignment.Left
	-- Materials are always on show, under the money (QA).
	local stock = Instance.new("Frame")
	stock.Name = "Materials"
	stock.LayoutOrder = 4
	stock.Size = UDim2.fromScale(1, 0.18)
	stock.BackgroundTransparency = 1
	stock.Parent = panel
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0.02, 0)
	row.Parent = stock
	for index, id in { "Wood", "Stone", "Metal", "Trap" } do
		local cell = Instance.new("Frame")
		cell.Name = id
		cell.LayoutOrder = index
		cell.BackgroundTransparency = 1
		cell.Size = UDim2.fromScale(0.23, 1)
		cell.Parent = stock
		local icon = MaterialIcons.make(id)
		icon.Size = UDim2.fromScale(1, 1)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.Parent = cell
		local count = Instance.new("TextLabel")
		count.Name = "Count"
		count.AnchorPoint = Vector2.new(1, 0.5)
		count.Position = UDim2.fromScale(1, 0.5)
		count.Size = UDim2.fromScale(0.55, 0.9)
		count.BackgroundTransparency = 1
		count.TextColor3 = Color3.fromRGB(255, 230, 160)
		count.Font = HudTheme.FontTitle
		count.TextScaled = true
		count.TextXAlignment = Enum.TextXAlignment.Left
		count.AutoLocalize = false
		count.Parent = cell
		counts[id] = count
	end

	-- The player's own health bar, top-left (Cleber, 2026-12-14).
	local life = Instance.new("Frame")
	life.Name = "LifeBar"
	-- Below the Roblox menu buttons in the top corners (DeviceSafeInsets ignores them).
	life.Position = UDim2.fromScale(0.01, 0.1)
	life.Size = UDim2.fromScale(0.28, 0.07)
	life.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	life.BackgroundTransparency = 0.2
	life.BorderSizePixel = 0
	life.Parent = gui
	local lifeMin = Instance.new("UISizeConstraint")
	lifeMin.MinSize = Vector2.new(150, 28)
	lifeMin.Parent = life
	local lifeCorner = Instance.new("UICorner")
	lifeCorner.CornerRadius = UDim.new(0.3, 0)
	lifeCorner.Parent = life
	lifeFill = Instance.new("Frame")
	lifeFill.Name = "Fill"
	lifeFill.Size = UDim2.fromScale(1, 1)
	lifeFill.BackgroundColor3 = Color3.fromRGB(60, 200, 90)
	lifeFill.BorderSizePixel = 0
	lifeFill.Parent = life
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0.3, 0)
	fillCorner.Parent = lifeFill
	lifeText = Instance.new("TextLabel")
	lifeText.Size = UDim2.fromScale(1, 1)
	lifeText.BackgroundTransparency = 1
	lifeText.TextColor3 = Color3.fromRGB(255, 255, 255)
	lifeText.TextStrokeTransparency = 0.4
	lifeText.Font = Enum.Font.GothamBold
	lifeText.TextScaled = true
	lifeText.AutoLocalize = false
	lifeText.ZIndex = 2
	lifeText.Parent = life
	local lifeCap = Instance.new("UITextSizeConstraint")
	lifeCap.MinTextSize = 12
	lifeCap.MaxTextSize = 22
	lifeCap.Parent = lifeText

	-- Toasts sit under the teleport buttons and above everything else (QA A4).
	toastLabel = label(gui, "Toast", UDim2.fromScale(0.4, 0.06), UDim2.fromScale(0.5, 0.14))
	toastLabel.ZIndex = 5
	toastLabel.Visible = false

	-- "You fell" banner while out of the round (QA M3).
	fallen = label(gui, "Fallen", UDim2.fromScale(0.44, 0.08), UDim2.fromScale(0.5, 0.24))
	fallen.Font = HudTheme.FontTitle
	fallen.BackgroundColor3 = Color3.fromRGB(120, 20, 30)
	fallen.ZIndex = 4
	fallen.Visible = false

	local actions = Instance.new("Frame")
	actions.Name = "Actions"
	actions.AnchorPoint = Vector2.new(1, 0)
	actions.Position = UDim2.fromScale(0.99, 0.53)
	actions.Size = UDim2.fromScale(0.2, 0)
	actions.AutomaticSize = Enum.AutomaticSize.Y
	actions.BackgroundTransparency = 1
	actions.Parent = gui
	local actionsMin = Instance.new("UISizeConstraint")
	actionsMin.MinSize = Vector2.new(200, 0)
	actionsMin.Parent = actions
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -3, 0, 44)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Right
	grid.Parent = actions
	readyBtn = button(actions, "Ready", UDim2.new())
	readyBtn.LayoutOrder = 1
	retryBtn = button(actions, "Retry", UDim2.new())
	retryBtn.LayoutOrder = 2
	buildBtn = button(actions, "Build", UDim2.new())
	buildBtn.LayoutOrder = 3
	reloadBtn = button(actions, "Reload", UDim2.new())
	reloadBtn.LayoutOrder = 4
	shopBtn = button(actions, "Shop", UDim2.new())
	shopBtn.LayoutOrder = 5
	retryBtn.Visible = false

	local localeBtn = button(gui, "Locale", UDim2.fromScale(0.99, 0.1))
	localeBtn.Size = UDim2.fromScale(0.1, 0.06)
	local localeMin = Instance.new("UISizeConstraint")
	localeMin.MinSize = Vector2.new(72, 36)
	localeMin.Parent = localeBtn
	local function localeText()
		localeBtn.Text = if locale == "pt" then "PT · en" else "pt · EN"
	end
	localeText()

	shopBtn.MouseButton1Click:Connect(function()
		local fn = handlers.shop
		if fn then
			fn()
		end
	end)
	buildBtn.MouseButton1Click:Connect(function()
		local fn = handlers.build
		if fn then
			fn()
		end
	end)
	readyBtn.MouseButton1Click:Connect(function()
		local fn = handlers.ready
		if fn then
			fn()
		end
	end)
	retryBtn.MouseButton1Click:Connect(function()
		local fn = handlers.retry
		if fn then
			fn()
		end
	end)
	reloadBtn.MouseButton1Click:Connect(function()
		local fn = handlers.reload
		if fn then
			fn()
		end
	end)
	localeBtn.MouseButton1Click:Connect(function()
		locale = LocaleController.toggle(player)
		localeText()
		refresh()
		local fn = handlers.locale
		if fn then
			fn()
		end
	end)

	LocaleController.onChanged(function(nextLocale)
		locale = nextLocale
		localeText()
		refresh()
	end)

	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 30)
		if state then
			state.AttributeChanged:Connect(refresh)
		end
		player.AttributeChanged:Connect(refresh)
		-- Show the bullet count as soon as the pistol is in hand.
		local function watchTools(character: Model)
			character.ChildAdded:Connect(refresh)
			character.ChildRemoved:Connect(refresh)
		end
		player.CharacterAdded:Connect(watchTools)
		if player.Character then
			watchTools(player.Character)
		end
		refresh()
	end)

	refresh()
	return gui
end

function DefenseHud.toast(text: string)
	toastLabel.Text = text
	toastLabel.Visible = true
	toastLabel.AutoLocalize = false
	task.delay(2.2, function()
		if toastLabel.Text == text then
			toastLabel.Visible = false
		end
	end)
end

function DefenseHud.locale(): string
	return locale
end

return DefenseHud
