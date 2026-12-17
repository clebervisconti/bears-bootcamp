--!strict
--[[
	One calm match HUD. Wave, trophy, R$, health, the tool, and one next step
	stay on screen. Week, roles, and the other verbs sit behind a button each.
	Every button is at least 48 px so a thumb can press it.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))
local DefenseHud = require(script.Parent.DefenseHud)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local HudTheme = require(script.Parent.Hud.HudTheme)

local MatchChrome = {}

local function pad(parent: Instance, px: number)
	local existing = parent:FindFirstChildOfClass("UIPadding")
	if existing then
		return
	end
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.PaddingTop = UDim.new(0, 6)
	p.PaddingBottom = UDim.new(0, 6)
	p.Parent = parent
end

local function fitButton(btn: GuiObject, order: number)
	btn.LayoutOrder = order
	btn.AnchorPoint = Vector2.new(0, 0)
	btn.Position = UDim2.fromOffset(0, 0)
	btn.Size = UDim2.new(1, -8, 0, 48)
	btn.AutomaticSize = Enum.AutomaticSize.None
	if btn:IsA("TextButton") or btn:IsA("TextLabel") then
		btn.TextScaled = false
		btn.TextSize = 16
		btn.TextWrapped = false
		btn.TextTruncate = Enum.TextTruncate.AtEnd
	end
	pad(btn, 10)
end

local function drawer(parent: Instance, name: string): ScrollingFrame
	local frame = Instance.new("ScrollingFrame")
	frame.Name = name
	frame.Visible = false
	frame.BackgroundColor3 = HudTheme.Panel
	frame.BackgroundTransparency = 0.05
	frame.BorderSizePixel = 0
	frame.ScrollBarThickness = 6
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.CanvasSize = UDim2.fromOffset(0, 0)
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.Active = true
	frame.ZIndex = 8
	frame.Parent = parent
	HudHelpers.corner(frame, 10)
	local inset = Instance.new("UIPadding")
	inset.PaddingTop = UDim.new(0, 8)
	inset.PaddingBottom = UDim.new(0, 8)
	inset.PaddingLeft = UDim.new(0, 8)
	inset.PaddingRight = UDim.new(0, 8)
	inset.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	return frame
end

function MatchChrome.mount(gui: ScreenGui)
	local player = Players.LocalPlayer
	local fit = gui:FindFirstChild("Fit")
	if fit then
		fit:Destroy()
	end

	local weekPanel = drawer(gui, "WeekPanel")
	local rolePanel = drawer(gui, "RolePanel")
	local verbPanel = drawer(gui, "VerbPanel")
	local openName: string? = nil

	local function show(name: string?)
		openName = if openName == name then nil else name
		weekPanel.Visible = openName == "WeekPanel"
		rolePanel.Visible = openName == "RolePanel"
		verbPanel.Visible = openName == "VerbPanel"
	end

	local status = gui:FindFirstChild("Status")
	if status and status:IsA("GuiObject") then
		status.Visible = false
	end

	local step = Instance.new("TextLabel")
	step.Name = "NextStep"
	step.BackgroundColor3 = HudTheme.Panel
	step.BackgroundTransparency = 0.12
	step.TextColor3 = HudTheme.Text
	step.Font = HudTheme.FontTitle
	step.TextSize = 16
	step.TextScaled = false
	step.TextWrapped = true
	step.TextYAlignment = Enum.TextYAlignment.Center
	step.AutoLocalize = false
	step.ZIndex = 5
	step.Parent = gui
	HudHelpers.corner(step, 8)
	pad(step, 12)

	local tool = Instance.new("TextLabel")
	tool.Name = "ToolNow"
	tool.BackgroundColor3 = HudTheme.Panel
	tool.BackgroundTransparency = 0.12
	tool.TextColor3 = HudTheme.Text
	tool.Font = HudTheme.FontTitle
	tool.TextSize = 16
	tool.TextScaled = false
	tool.TextTruncate = Enum.TextTruncate.AtEnd
	tool.AutoLocalize = false
	tool.ZIndex = 5
	tool.Parent = gui
	HudHelpers.corner(tool, 8)
	pad(tool, 10)

	local dock = Instance.new("Frame")
	dock.Name = "CalmDock"
	dock.BackgroundTransparency = 1
	dock.ZIndex = 6
	dock.Parent = gui
	local dockLayout = Instance.new("UIListLayout")
	dockLayout.FillDirection = Enum.FillDirection.Horizontal
	dockLayout.Padding = UDim.new(0, 8)
	dockLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dockLayout.Parent = dock

	local function dockButton(name: string, key: string, panelName: string): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromOffset(112, 48)
		btn.BackgroundColor3 = HudTheme.Panel
		btn.TextColor3 = HudTheme.Text
		btn.Font = HudTheme.FontTitle
		btn.TextSize = 16
		btn.TextScaled = false
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.AutoLocalize = false
		btn.Parent = dock
		HudHelpers.corner(btn, 8)
		pad(btn, 8)
		btn.Activated:Connect(function()
			show(panelName)
		end)
		btn:SetAttribute("Key", key)
		return btn
	end

	local weekBtn = dockButton("WeekDockButton", "Week", "WeekPanel")
	local roleBtn = dockButton("RoleDockButton", "RolesButton", "RolePanel")
	local verbBtn = dockButton("VerbDockButton", "ActionsButton", "VerbPanel")

	local function adopt(inst: Instance?, order: number, host: Instance)
		if not inst or not inst:IsA("GuiObject") then
			return
		end
		inst.Parent = host
		fitButton(inst, order)
	end

	local week = gui:FindFirstChild("WeekDock")
	if week then
		week.Parent = weekPanel
		week.Position = UDim2.fromOffset(0, 0)
		week.Size = UDim2.new(1, -8, 0, 0)
		week.AutomaticSize = Enum.AutomaticSize.Y
	end

	local nights = gui:FindFirstChild("NightChoices")
	if nights then
		local order = 1
		for _, child in nights:GetChildren() do
			if child:IsA("GuiButton") then
				adopt(child, order, rolePanel)
				order += 1
			end
		end
		nights.Visible = false
	end
	local hint = gui:FindFirstChild("FriendJoin")
	if hint and hint:IsA("TextLabel") then
		hint.Parent = rolePanel
		hint.LayoutOrder = 20
		hint.Size = UDim2.new(1, -8, 0, 72)
		hint.AutomaticSize = Enum.AutomaticSize.None
		hint.Position = UDim2.fromOffset(0, 0)
		hint.AnchorPoint = Vector2.new(0, 0)
		hint.TextSize = 14
		hint.TextWrapped = true
		hint.TextScaled = false
		pad(hint, 8)
	end

	local verbs = { "Ready", "Build", "Reload", "Shop", "HoldSkip" }
	local actions = gui:FindFirstChild("Actions")
	if actions and actions:IsA("GuiObject") then
		for index, name in verbs do
			adopt(actions:FindFirstChild(name), index, verbPanel)
		end
		actions.Visible = false
	end
	adopt(gui:FindFirstChild("HoldSkip"), 5, verbPanel)
	local signals = gui:FindFirstChild("Signals")
	if signals and signals:IsA("GuiObject") then
		signals.Parent = verbPanel
		signals.LayoutOrder = 6
		signals.Size = UDim2.new(1, -8, 0, 48)
		signals.Position = UDim2.fromOffset(0, 0)
		signals.AnchorPoint = Vector2.new(0, 0)
	end
	local hands = gui:FindFirstChild("Hands")
	if hands and hands:IsA("GuiObject") then
		hands.Parent = verbPanel
		hands.LayoutOrder = 7
		hands.Size = UDim2.new(1, -8, 0, 156)
		hands.Position = UDim2.fromOffset(0, 0)
		hands.AnchorPoint = Vector2.new(0, 0)
		local list = hands:FindFirstChildOfClass("UIListLayout")
		if list then
			list.FillDirection = Enum.FillDirection.Vertical
		end
		for _, child in hands:GetChildren() do
			if child:IsA("TextButton") then
				child.Size = UDim2.new(1, 0, 0, 48)
				child.TextScaled = false
				child.TextSize = 16
				child.TextTruncate = Enum.TextTruncate.AtEnd
				pad(child, 8)
			end
		end
	end
	local sound = gui:FindFirstChild("Sound")
	adopt(sound, 8, verbPanel)
	local teleport = gui:FindFirstChild("TeleportBar")
	if teleport then
		local order = 30
		for _, child in teleport:GetChildren() do
			if child:IsA("GuiButton") then
				adopt(child, order, verbPanel)
				order += 1
			end
		end
		teleport.Visible = false
	end
	local retry = gui:FindFirstChild("Retry", true)
	if retry and retry:IsA("TextButton") then
		retry.Parent = gui
		retry.TextScaled = false
		retry.TextSize = 16
		retry.Size = UDim2.fromOffset(260, 48)
		pad(retry, 10)
	end

	local localeBtn = gui:FindFirstChild("Locale")
	if localeBtn and localeBtn:IsA("TextButton") then
		localeBtn.TextScaled = false
		localeBtn.TextSize = 16
		localeBtn.Size = UDim2.fromOffset(128, 44)
		pad(localeBtn, 8)
	end

	local function paint()
		local locale = DefenseHud.locale()
		weekBtn.Text = i18n.t("Week", locale)
		roleBtn.Text = i18n.t("RolesButton", locale)
		verbBtn.Text = i18n.t("ActionsButton", locale)
		if localeBtn and localeBtn:IsA("TextButton") then
			localeBtn.Text = if locale == "pt" then "Português" else "English"
		end
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local phase = if state then state:GetAttribute("Phase") else "build"
		local clock = if state then state:GetAttribute("Clock") else 0
		local left = if state then state:GetAttribute("Left") else 0
		local lesson = if state then state:GetAttribute("LessonUntil") else 0
		if typeof(clock) ~= "number" then
			clock = 0
		end
		if typeof(left) ~= "number" then
			left = 0
		end
		local teaching = typeof(lesson) == "number" and lesson > Workspace:GetServerTimeNow()
		local banner = if state then state:GetAttribute("Banner") else ""
		local text: string
		if phase == "lost" then
			text = if banner == "TrophyLost"
				then i18n.t("TrophyLost", locale)
				else i18n.t("BearFellNext", locale)
		elseif phase == "clear" then
			text = i18n.t("SafeDetail", locale)
		elseif teaching or (phase == "wave" and left <= 0) then
			text = if teaching then i18n.t("NextShoot", locale) else i18n.t("NextFinish", locale)
		elseif phase == "wave" then
			text = if left == 1
				then i18n.t("NextZombieOne", locale)
				else i18n.f("NextZombies", locale, left)
		else
			local coins = tonumber(player:GetAttribute("Coins")) or 0
			local wood = tonumber(player:GetAttribute("Wood")) or 0
			local built = player:GetAttribute("BuiltOnce") == true
			if wood >= 3 and not built then
				text = i18n.t("NextPlace", locale)
			elseif coins >= Balance.Ammo.PistolAmmo.price then
				text = i18n.t("NextBuy", locale)
			else
				text = i18n.f("NextWait", locale, clock)
			end
		end
		step.Text = text
		local equipped = player.Character and player.Character:FindFirstChildOfClass("Tool")
		local id = equipped and equipped:GetAttribute("WeaponId")
		local name = if typeof(id) == "string" then i18n.t(id, locale) else i18n.t("Knife", locale)
		if id == "Pistol" then
			local mag = tonumber(player:GetAttribute("PistolMag")) or 0
			local reserve = tonumber(player:GetAttribute("PistolAmmo")) or 0
			name = string.format("%s  %d / %d", name, mag, reserve)
		end
		tool.Text = name
		local friendHint = gui:FindFirstChild("FriendJoin", true)
		if friendHint and friendHint:IsA("GuiObject") then
			friendHint.Visible = #Players:GetPlayers() > 1
		end
	end

	local function place()
		local w = gui.AbsoluteSize.X
		local h = gui.AbsoluteSize.Y
		if w < 50 or h < 50 then
			return
		end
		local life = gui:FindFirstChild("LifeBar")
		local match = gui:FindFirstChild("Match")
		local coins = gui:FindFirstChild("Coins")
		if life and life:IsA("GuiObject") then
			life.Position = UDim2.fromOffset(12, 56)
			life.Size = UDim2.fromOffset(math.min(220, math.floor(w * 0.34)), 44)
		end
		if match and match:IsA("GuiObject") then
			match.AnchorPoint = Vector2.new(0.5, 0)
			match.Position = UDim2.fromOffset(math.floor(w / 2), 8)
			match.Size = UDim2.fromOffset(math.min(300, w - 280), 84)
		end
		if coins and coins:IsA("GuiObject") then
			coins.AnchorPoint = Vector2.new(1, 0)
			coins.Position = UDim2.fromOffset(w - 12, 56)
			coins.Size = UDim2.fromOffset(120, 44)
			coins.TextScaled = false
			coins.TextSize = 18
		end
		if localeBtn and localeBtn:IsA("GuiObject") then
			localeBtn.AnchorPoint = Vector2.new(1, 0)
			localeBtn.Position = UDim2.fromOffset(w - 12, 108)
		end
		step.Position = UDim2.fromOffset(12, 160)
		step.Size = UDim2.fromOffset(w - 24, 64)
		dock.Position = UDim2.fromOffset(math.floor((w - 352) / 2), 232)
		dock.Size = UDim2.fromOffset(352, 48)
		local panelW = math.min(320, w - 24)
		local panelTop = 288
		local panelH = math.clamp(h - panelTop - 180, 120, 320)
		for _, panel in { weekPanel, rolePanel, verbPanel } do
			panel.Position = UDim2.fromOffset(math.floor((w - panelW) / 2), panelTop)
			panel.Size = UDim2.fromOffset(panelW, panelH)
		end
		tool.AnchorPoint = Vector2.new(0.5, 1)
		tool.Position = UDim2.fromOffset(math.floor(w / 2), h - 24)
		tool.Size = UDim2.fromOffset(math.min(240, math.floor(w * 0.4)), 48)
		if retry and retry:IsA("GuiObject") then
			retry.AnchorPoint = Vector2.new(0.5, 0)
			retry.Position = UDim2.fromOffset(math.floor(w / 2), 232)
		end
		local toast = gui:FindFirstChild("Toast")
		if toast and toast:IsA("GuiObject") then
			toast.AnchorPoint = Vector2.new(0.5, 0)
			toast.Position = UDim2.fromOffset(math.floor(w / 2), 108)
			toast.Size = UDim2.fromOffset(math.min(280, w - 280), 44)
			toast.TextScaled = false
			toast.TextSize = 16
		end
	end

	paint()
	place()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	if state then
		state.AttributeChanged:Connect(paint)
	else
		task.spawn(function()
			local found = ReplicatedStorage:WaitForChild(Names.State, 30)
			if found then
				found.AttributeChanged:Connect(paint)
				paint()
			end
		end)
	end
	player.AttributeChanged:Connect(paint)
	player.CharacterAdded:Connect(function(character)
		character.ChildAdded:Connect(paint)
		character.ChildRemoved:Connect(paint)
	end)
	if player.Character then
		player.Character.ChildAdded:Connect(paint)
		player.Character.ChildRemoved:Connect(paint)
	end
	task.defer(function()
		place()
		paint()
	end)
end

return MatchChrome
