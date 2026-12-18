--!strict
--[[
	Brazilian Portuguese match HUD.

	A fight shows only the vitals, a thin wave pill, and a slim right rail.
	Construção, Funções, Ações, Loja and Semana each open one left-edge
	drawer and close the others. Game over, victory and pause are the
	only center cards, and they hide every drawer.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudSlots = require(Shared:WaitForChild("Defense"):WaitForChild("HudSlots"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))
local BuildClient = require(script.Parent.BuildClient)
local MenuGate = require(script.Parent.MenuGate)
local ShopClient = require(script.Parent.ShopClient)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local HudTheme = require(script.Parent.Hud.HudTheme)

local MatchChrome = {}

local paused = false
local paint: () -> () = function() end

function MatchChrome.isPaused(): boolean
	return paused
end

function MatchChrome.togglePause()
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	local phase = if state then state:GetAttribute("Phase") else nil
	if phase == "lost" or phase == "clear" then
		return
	end
	paused = not paused
	MenuGate.set(paused)
	if paused then
		BuildClient.close()
		ShopClient.close()
	end
	paint()
end

local function pad(parent: Instance, px: number)
	local existing = parent:FindFirstChildOfClass("UIPadding")
	if existing then
		return
	end
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, px)
	p.PaddingRight = UDim.new(0, px)
	p.PaddingTop = UDim.new(0, 4)
	p.PaddingBottom = UDim.new(0, 4)
	p.Parent = parent
end

local function dropConstraint(inst: Instance)
	local cap = inst:FindFirstChildOfClass("UISizeConstraint")
	if cap then
		cap:Destroy()
	end
end

local function fitButton(btn: GuiObject, order: number)
	btn.LayoutOrder = order
	btn.AnchorPoint = Vector2.new(0, 0)
	btn.Position = UDim2.fromOffset(0, 0)
	btn.Size = UDim2.new(1, -8, 0, 48)
	btn.AutomaticSize = Enum.AutomaticSize.None
	if btn:IsA("TextButton") or btn:IsA("TextLabel") then
		btn.TextScaled = false
		btn.TextSize = 15
		btn.TextWrapped = true
		btn.TextTruncate = Enum.TextTruncate.None
	end
	pad(btn, 8)
end

local function body(parent: Instance, name: string): ScrollingFrame
	local frame = Instance.new("ScrollingFrame")
	frame.Name = name
	frame.Visible = false
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ScrollBarThickness = 6
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.CanvasSize = UDim2.fromOffset(0, 0)
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.Active = true
	frame.Position = UDim2.fromOffset(0, 40)
	frame.Size = UDim2.new(1, 0, 1, -40)
	frame.Parent = parent
	local inset = Instance.new("UIPadding")
	inset.PaddingTop = UDim.new(0, 4)
	inset.PaddingBottom = UDim.new(0, 8)
	inset.PaddingLeft = UDim.new(0, 8)
	inset.PaddingRight = UDim.new(0, 8)
	inset.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	return frame
end

local SHOW_WHILE_PLAYING = {
	LifeBar = true,
	Lives = true,
	Coins = true,
	ToolNow = true,
	WaveLine = true,
	PauseButton = true,
	RailBuild = true,
	RailActions = true,
	RailRoles = true,
	RailShop = true,
	RailWeek = true,
	FireButton = true,
	RotateButton = true,
	MoveStick = true,
	TrophyPulse = true,
}

function MatchChrome.mount(gui: ScreenGui)
	local player = Players.LocalPlayer
	local fit = gui:FindFirstChild("Fit")
	if fit then
		fit:Destroy()
	end
	local localeBtn = gui:FindFirstChild("Locale")
	if localeBtn then
		localeBtn:Destroy()
	end

	local openName: string? = nil
	local seenPhase = ""

	local edge = Instance.new("Frame")
	edge.Name = "EdgeDrawer"
	edge.Visible = false
	edge.BackgroundColor3 = HudTheme.Panel
	edge.BackgroundTransparency = 0.06
	edge.BorderSizePixel = 0
	edge.Active = true
	edge.ZIndex = 8
	edge.Parent = gui
	HudHelpers.corner(edge, 10)

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(12, 4)
	title.Size = UDim2.new(1, -52, 0, 32)
	title.Font = HudTheme.FontTitle
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = HudTheme.Text
	title.Text = "Construção"
	title.AutoLocalize = false
	title.ZIndex = 9
	title.Parent = edge

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "Close"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -6, 0, 4)
	closeBtn.Size = UDim2.fromOffset(32, 32)
	closeBtn.BackgroundColor3 = HudTheme.Accent
	closeBtn.TextColor3 = HudTheme.Text
	closeBtn.Font = HudTheme.FontTitle
	closeBtn.TextSize = 18
	closeBtn.Text = "X"
	closeBtn.AutoLocalize = false
	closeBtn.ZIndex = 9
	closeBtn.Parent = edge
	HudHelpers.corner(closeBtn, 8)

	local buildBody = body(edge, "BuildBody")
	local roleBody = body(edge, "RoleBody")
	local verbBody = body(edge, "VerbBody")
	local weekBody = body(edge, "WeekBody")

	local function shutDrawer()
		openName = nil
		edge.Visible = false
		buildBody.Visible = false
		roleBody.Visible = false
		verbBody.Visible = false
		weekBody.Visible = false
		if BuildClient.isBuilding() then
			BuildClient.close()
		end
		if ShopClient.isOpen() then
			ShopClient.close()
		end
	end

	closeBtn.Activated:Connect(function()
		shutDrawer()
		paint()
	end)

	local function railButton(name: string, label: string): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = HudTheme.FontTitle
		btn.TextSize = 12
		btn.TextScaled = false
		btn.TextWrapped = false
		btn.TextTruncate = Enum.TextTruncate.None
		btn.AutoLocalize = false
		btn.Text = label
		btn.ZIndex = 6
		btn.Parent = gui
		HudHelpers.corner(btn, 8)
		return btn
	end

	local pauseBtn = railButton("PauseButton", "Pausa")
	local railBuild = railButton("RailBuild", "Construir")
	local railActions = railButton("RailActions", "Ações")
	local railRoles = railButton("RailRoles", "Funções")
	local railShop = railButton("RailShop", "Loja")
	local railWeek = railButton("RailWeek", "Semana")

	local tool = Instance.new("TextLabel")
	tool.Name = "ToolNow"
	tool.BackgroundColor3 = HudTheme.Panel
	tool.BackgroundTransparency = 0.12
	tool.TextColor3 = HudTheme.Text
	tool.Font = HudTheme.FontTitle
	tool.TextSize = 15
	tool.TextScaled = false
	tool.TextWrapped = false
	tool.TextTruncate = Enum.TextTruncate.None
	tool.TextXAlignment = Enum.TextXAlignment.Left
	tool.AutoLocalize = false
	tool.ZIndex = 5
	tool.ClipsDescendants = true
	tool.Parent = gui
	HudHelpers.corner(tool, 8)
	pad(tool, 8)

	local pauseCard = Instance.new("Frame")
	pauseCard.Name = "PauseCard"
	pauseCard.AnchorPoint = Vector2.new(0.5, 0.5)
	pauseCard.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	pauseCard.Visible = false
	pauseCard.Active = true
	pauseCard.ZIndex = 20
	pauseCard.Parent = gui
	HudHelpers.corner(pauseCard, 12)
	local pauseTitle = Instance.new("TextLabel")
	pauseTitle.Name = "Title"
	pauseTitle.BackgroundTransparency = 1
	pauseTitle.Size = UDim2.new(1, -24, 0, 48)
	pauseTitle.Position = UDim2.fromOffset(12, 16)
	pauseTitle.Font = HudTheme.FontTitle
	pauseTitle.TextSize = 22
	pauseTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	pauseTitle.Text = "Pausa"
	pauseTitle.AutoLocalize = false
	pauseTitle.ZIndex = 21
	pauseTitle.Parent = pauseCard
	local continueBtn = Instance.new("TextButton")
	continueBtn.Name = "Continue"
	continueBtn.AnchorPoint = Vector2.new(0.5, 1)
	continueBtn.Position = UDim2.new(0.5, 0, 1, -16)
	continueBtn.Size = UDim2.fromOffset(220, 48)
	continueBtn.BackgroundColor3 = Color3.fromRGB(196, 30, 58)
	continueBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	continueBtn.Font = HudTheme.FontTitle
	continueBtn.TextSize = 18
	continueBtn.Text = "Continuar"
	continueBtn.AutoLocalize = false
	continueBtn.ZIndex = 21
	continueBtn.Parent = pauseCard
	HudHelpers.corner(continueBtn, 8)
	continueBtn.Activated:Connect(function()
		if paused then
			MatchChrome.togglePause()
		end
	end)

	pauseBtn.Activated:Connect(function()
		MatchChrome.togglePause()
	end)

	local function showDrawer(name: string)
		if name == openName then
			shutDrawer()
			paint()
			return
		end
		if name ~= "build" and BuildClient.isBuilding() then
			BuildClient.close()
		end
		if name ~= "shop" and ShopClient.isOpen() then
			ShopClient.close()
		end
		openName = name
		if name == "build" and not BuildClient.isBuilding() then
			BuildClient.toggle()
		elseif name == "shop" then
			ShopClient.open()
		end
		paint()
	end

	railBuild.Activated:Connect(function()
		showDrawer("build")
	end)
	railActions.Activated:Connect(function()
		showDrawer("verbs")
	end)
	railRoles.Activated:Connect(function()
		showDrawer("roles")
	end)
	railShop.Activated:Connect(function()
		showDrawer("shop")
	end)
	railWeek.Activated:Connect(function()
		showDrawer("week")
	end)

	local function adopt(inst: Instance?, order: number, host: Instance)
		if not inst or not inst:IsA("GuiObject") then
			return
		end
		inst.Parent = host
		fitButton(inst, order)
	end

	local week = gui:FindFirstChild("WeekDock")
	if week and week:IsA("GuiObject") then
		week.Parent = weekBody
		week.Visible = true
		week.Position = UDim2.fromOffset(0, 0)
		week.Size = UDim2.new(1, -8, 0, 0)
		week.AutomaticSize = Enum.AutomaticSize.Y
	end

	local nights = gui:FindFirstChild("NightChoices")
	if nights then
		local order = 1
		for _, child in nights:GetChildren() do
			if child:IsA("GuiButton") then
				adopt(child, order, roleBody)
				order += 1
			end
		end
		if nights:IsA("GuiObject") then
			nights.Visible = false
		end
	end
	local hint = gui:FindFirstChild("FriendJoin")
	if hint and hint:IsA("TextLabel") then
		hint.Parent = roleBody
		hint.LayoutOrder = 20
		hint.Size = UDim2.new(1, -8, 0, 64)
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
			adopt(actions:FindFirstChild(name), index, verbBody)
		end
		actions.Visible = false
	end
	adopt(gui:FindFirstChild("HoldSkip"), 5, verbBody)
	local signals = gui:FindFirstChild("Signals")
	if signals and signals:IsA("GuiObject") then
		signals.Parent = verbBody
		signals.LayoutOrder = 6
		signals.Size = UDim2.new(1, -8, 0, 48)
		signals.Position = UDim2.fromOffset(0, 0)
		signals.AnchorPoint = Vector2.new(0, 0)
	end
	local hands = gui:FindFirstChild("Hands")
	if hands and hands:IsA("GuiObject") then
		hands.Parent = verbBody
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
				child.TextSize = 15
				child.TextWrapped = true
				pad(child, 8)
			end
		end
	end
	adopt(gui:FindFirstChild("Sound"), 8, verbBody)
	local teleport = gui:FindFirstChild("TeleportBar")
	if teleport then
		local order = 30
		for _, child in teleport:GetChildren() do
			if child:IsA("GuiButton") then
				adopt(child, order, verbBody)
				order += 1
			end
		end
		if teleport:IsA("GuiObject") then
			teleport.Visible = false
		end
	end

	local bar = gui:FindFirstChild("BuildBar")
	if bar and bar:IsA("ScrollingFrame") then
		-- Fill the drawer. A fixed 360px frame clips the sixth piece
		-- (six 58px rows plus padding need about 400px).
		bar.Parent = buildBody
		bar.AnchorPoint = Vector2.new(0, 0)
		bar.Position = UDim2.fromOffset(0, 0)
		bar.AutomaticSize = Enum.AutomaticSize.None
		bar.AutomaticCanvasSize = Enum.AutomaticSize.Y
		bar.CanvasSize = UDim2.fromOffset(0, 0)
		bar.ScrollBarThickness = 6
		bar.ScrollingDirection = Enum.ScrollingDirection.Y
		bar.BackgroundTransparency = 1
		local inset = bar:FindFirstChildOfClass("UIPadding")
		if inset then
			inset.PaddingTop = UDim.new(0, 4)
			inset.PaddingBottom = UDim.new(0, 16)
			inset.PaddingLeft = UDim.new(0, 4)
			inset.PaddingRight = UDim.new(0, 10)
		end
	end

	local shopGui = player:WaitForChild("PlayerGui"):FindFirstChild("SchoolShop")
	local shopPanel = if shopGui then shopGui:FindFirstChild("Panel") else nil
	if shopPanel and shopPanel:IsA("GuiObject") then
		shopPanel.Name = "ShopDrawer"
		shopPanel.Parent = gui
		shopPanel.ZIndex = 8
	end

	local retry = gui:FindFirstChild("Retry", true)
	if retry and retry:IsA("TextButton") then
		retry.Parent = gui
		retry.TextScaled = false
		retry.TextSize = 18
		retry.Size = UDim2.fromOffset(220, 48)
		retry.ZIndex = 21
		pad(retry, 10)
	end

	local function phaseOf(): string
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local phase = if state then state:GetAttribute("Phase") else "build"
		return if typeof(phase) == "string" then phase else "build"
	end

	local function modalKind(): string?
		local phase = phaseOf()
		if phase == "lost" or phase == "clear" then
			return phase
		end
		if paused then
			return "pause"
		end
		return nil
	end

	local function place()
		local w = gui.AbsoluteSize.X
		local h = gui.AbsoluteSize.Y
		if w < 50 or h < 50 then
			return
		end
		local slots = HudSlots.place(w, h)
		local function apply(slotName: string, inst: Instance?)
			local slot = slots[slotName]
			if not slot or slot.w <= 0 or slot.h <= 0 or not inst or not inst:IsA("GuiObject") then
				return
			end
			inst.AnchorPoint = Vector2.new(0, 0)
			inst.Position = UDim2.fromOffset(slot.x, slot.y)
			inst.Size = UDim2.fromOffset(slot.w, slot.h)
		end
		for _, name in { "LifeBar", "Lives", "Coins", "WaveLine" } do
			local inst = gui:FindFirstChild(name)
			if inst then
				dropConstraint(inst)
			end
		end
		apply("life", gui:FindFirstChild("LifeBar"))
		apply("lives", gui:FindFirstChild("Lives"))
		apply("coins", gui:FindFirstChild("Coins"))
		apply("trophy", gui:FindFirstChild("WaveLine"))
		apply("tool", gui:FindFirstChild("ToolNow"))
		apply("toast", gui:FindFirstChild("Toast"))
		apply("pause", pauseBtn)
		apply("build", railBuild)
		apply("actions", railActions)
		apply("roles", railRoles)
		apply("shop", railShop)
		apply("week", railWeek)
		local toast = gui:FindFirstChild("Toast")
		if toast and toast:IsA("TextLabel") then
			toast.TextScaled = false
			toast.TextWrapped = false
			toast.TextSize = 15
			toast.TextTruncate = Enum.TextTruncate.None
			toast.ZIndex = 12
		end
		for _, name in { "Fallen", "KingLine" } do
			local banner = gui:FindFirstChild(name)
			if banner and banner:IsA("GuiObject") then
				if slots.toast.h > 0 then
					apply("toast", banner)
				else
					apply("trophy", banner)
				end
				if banner:IsA("TextLabel") then
					banner.TextScaled = false
					banner.TextSize = 15
					banner.TextWrapped = false
				end
				banner.ZIndex = 12
			end
		end
		local waveLine = gui:FindFirstChild("WaveLine")
		if waveLine and waveLine:IsA("TextLabel") then
			waveLine.TextScaled = false
			waveLine.TextSize = 14
			waveLine.TextWrapped = false
			waveLine.TextTruncate = Enum.TextTruncate.None
			waveLine.BackgroundTransparency = 0.15
			waveLine.ZIndex = 6
		end
		local coins = gui:FindFirstChild("Coins")
		if coins and coins:IsA("TextLabel") then
			coins.TextScaled = false
			coins.TextSize = 16
			coins.TextXAlignment = Enum.TextXAlignment.Center
			coins.TextTruncate = Enum.TextTruncate.None
			coins.ClipsDescendants = true
			pad(coins, 6)
		end
		local life = gui:FindFirstChild("LifeBar")
		if life then
			local lifeText = life:FindFirstChildWhichIsA("TextLabel")
			if lifeText then
				lifeText.TextScaled = false
				lifeText.TextSize = 15
				lifeText.TextWrapped = false
				pad(lifeText, 4)
			end
		end
		local lives = gui:FindFirstChild("Lives")
		if lives and lives:IsA("TextLabel") then
			lives.TextScaled = false
			lives.TextSize = 15
			lives.TextTruncate = Enum.TextTruncate.None
			pad(lives, 4)
		end
		local drawer = slots.drawer
		edge.Position = UDim2.fromOffset(drawer.x, drawer.y)
		edge.Size = UDim2.fromOffset(drawer.w, drawer.h)
		local buildBar = buildBody:FindFirstChild("BuildBar")
		if buildBar and buildBar:IsA("ScrollingFrame") then
			local rows = 0
			for _, child in buildBar:GetChildren() do
				if child:IsA("GuiButton") then
					rows += 1
				end
			end
			local contentH = 4 + 16 + rows * 58 + math.max(0, rows - 1) * 6
			-- Stay inside BuildBody's window (title plus its own padding)
			-- so the outer frame does not clip the last row.
			local bodyH = math.max(48, drawer.h - 56)
			local bodyW = math.max(40, drawer.w - 16)
			buildBar.Position = UDim2.fromOffset(0, 0)
			buildBar.Size = UDim2.fromOffset(bodyW, bodyH)
			buildBar.CanvasSize = UDim2.fromOffset(0, math.max(contentH, bodyH))
		end
		local shop = gui:FindFirstChild("ShopDrawer")
		if shop and shop:IsA("GuiObject") then
			shop.AnchorPoint = Vector2.new(0, 0)
			shop.Position = UDim2.fromOffset(drawer.x, drawer.y)
			shop.Size = UDim2.fromOffset(math.min(260, drawer.w), drawer.h)
		end
		local cardW = math.min(360, w - 48)
		local summary = gui:FindFirstChild("Summary")
		if summary and summary:IsA("GuiObject") then
			summary.AnchorPoint = Vector2.new(0.5, 0.5)
			summary.Position = UDim2.fromScale(0.5, 0.42)
			summary.Size = UDim2.fromOffset(cardW, 120)
			summary.ZIndex = 20
		end
		pauseCard.Position = UDim2.fromScale(0.5, 0.46)
		pauseCard.Size = UDim2.fromOffset(cardW, 140)
		if retry and retry:IsA("GuiObject") then
			retry.AnchorPoint = Vector2.new(0.5, 0)
			retry.Position = UDim2.new(0.5, 0, 0.42, 72)
		end
		local fire = gui:FindFirstChild("FireButton")
		if fire and fire:IsA("GuiObject") then
			fire.AnchorPoint = Vector2.new(1, 1)
			fire.Position = UDim2.new(1, -12, 1, -12)
			fire.Size = UDim2.fromOffset(112, 44)
		end
		local match = gui:FindFirstChild("Match")
		if match and match:IsA("GuiObject") then
			match.Visible = false
		end
	end

	local function applyPaint()
		local locale = "pt"
		pauseBtn.Text = i18n.t("Pause", locale)
		railBuild.Text = i18n.t("Build", locale)
		railActions.Text = i18n.t("ActionsButton", locale)
		railRoles.Text = i18n.t("RolesButton", locale)
		railShop.Text = i18n.t("Shop", locale)
		railWeek.Text = i18n.t("Week", locale)
		continueBtn.Text = i18n.t("Continue", locale)
		local phase = phaseOf()
		if phase == "lost" or phase == "clear" then
			if paused then
				paused = false
				MenuGate.set(false)
			end
		end
		if phase == "wave" and seenPhase ~= "wave" then
			seenPhase = phase
			openName = nil
			if BuildClient.isBuilding() then
				BuildClient.close()
			end
			if ShopClient.isOpen() then
				ShopClient.close()
			end
		end
		seenPhase = phase

		local mode = modalKind()
		if mode ~= nil then
			openName = nil
			if BuildClient.isBuilding() then
				BuildClient.close()
			end
			if ShopClient.isOpen() then
				ShopClient.close()
			end
		end
		gui:SetAttribute("HudModal", mode ~= nil)
		local playing = mode == nil

		local equipped = player.Character and player.Character:FindFirstChildOfClass("Tool")
		local id = equipped and equipped:GetAttribute("WeaponId")
		local toolName = if typeof(id) == "string" then i18n.t(id, locale) else ""
		if toolName == "" and equipped and equipped.Name ~= "" then
			toolName = equipped.Name
		end
		if id == "Pistol" then
			local mag = tonumber(player:GetAttribute("PistolMag")) or 0
			local reserve = tonumber(player:GetAttribute("PistolAmmo")) or 0
			toolName = string.format("%s  %d / %d", toolName, mag, reserve)
		end
		local toolLabel = gui:FindFirstChild("ToolNow")
		if toolLabel and toolLabel:IsA("TextLabel") then
			toolLabel.Text = toolName
			toolLabel.Visible = playing and toolName ~= ""
		end

		local drawerTitle = "Construção"
		if openName == "roles" then
			drawerTitle = "Funções"
		elseif openName == "verbs" then
			drawerTitle = "Ações"
		elseif openName == "week" then
			drawerTitle = "Semana"
		end
		title.Text = drawerTitle
		local drawerOn = playing and openName ~= nil and openName ~= "shop"
		edge.Visible = drawerOn
		buildBody.Visible = drawerOn and openName == "build"
		roleBody.Visible = drawerOn and openName == "roles"
		verbBody.Visible = drawerOn and openName == "verbs"
		weekBody.Visible = drawerOn and openName == "week"
		local buildBar = buildBody:FindFirstChild("BuildBar")
		if buildBar and buildBar:IsA("GuiObject") then
			buildBar.Visible = buildBody.Visible
		end

		for _, child in gui:GetChildren() do
			if child:IsA("GuiObject") and not SHOW_WHILE_PLAYING[child.Name] then
				if child ~= edge and child.Name ~= "ShopDrawer" and child.Name ~= "Summary" and child.Name ~= "Retry" and child.Name ~= "PauseCard" and child.Name ~= "Toast" and child.Name ~= "Fallen" and child.Name ~= "KingLine" then
					child.Visible = false
				end
			end
		end
		for name in SHOW_WHILE_PLAYING do
			local inst = gui:FindFirstChild(name)
			if inst and inst:IsA("GuiObject") and name ~= "TrophyPulse" and name ~= "FireButton" and name ~= "RotateButton" and name ~= "MoveStick" and name ~= "ToolNow" then
				inst.Visible = playing
			end
		end
		local shop = gui:FindFirstChild("ShopDrawer")
		if shop and shop:IsA("GuiObject") then
			shop.Visible = playing and openName == "shop"
		end
		edge.Visible = drawerOn

		local summary = gui:FindFirstChild("Summary")
		if summary and summary:IsA("GuiObject") then
			summary.Visible = mode == "lost" or mode == "clear"
		end
		pauseCard.Visible = mode == "pause"
		if retry and retry:IsA("GuiObject") then
			retry.Visible = mode == "lost" or mode == "clear"
		end
		if not playing then
			local toastLabel = gui:FindFirstChild("Toast")
			if toastLabel and toastLabel:IsA("GuiObject") then
				toastLabel.Visible = false
			end
			local fallen = gui:FindFirstChild("Fallen")
			if fallen and fallen:IsA("GuiObject") then
				fallen.Visible = false
			end
		end
		local friendHint = gui:FindFirstChild("FriendJoin", true)
		if friendHint and friendHint:IsA("GuiObject") then
			friendHint.Visible = #Players:GetPlayers() > 1
		end
	end

	paint = function()
		applyPaint()
		place()
	end

	player:GetAttributeChangedSignal("ShopOpen"):Connect(function()
		local shopOn = player:GetAttribute("ShopOpen") == true
		if shopOn then
			if openName ~= "shop" then
				openName = "shop"
				if BuildClient.isBuilding() then
					BuildClient.close()
				end
			end
		elseif openName == "shop" then
			openName = nil
		end
		paint()
	end)

	paint()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	local function watch(node: Instance)
		node.AttributeChanged:Connect(function(attr)
			if attr == "Phase" and node:GetAttribute("Phase") == "wave" then
				seenPhase = ""
			end
			task.defer(paint)
		end)
	end
	if state then
		watch(state)
	else
		task.spawn(function()
			local found = ReplicatedStorage:WaitForChild(Names.State, 30)
			if found then
				watch(found)
				paint()
			end
		end)
	end
	player.AttributeChanged:Connect(function()
		task.defer(paint)
	end)
	player.CharacterAdded:Connect(function(character)
		character.ChildAdded:Connect(paint)
		character.ChildRemoved:Connect(paint)
	end)
	if player.Character then
		player.Character.ChildAdded:Connect(paint)
		player.Character.ChildRemoved:Connect(paint)
	end
	BuildClient.onChanged(function(on: boolean)
		if on then
			if ShopClient.isOpen() then
				ShopClient.close()
			end
			openName = "build"
		elseif openName == "build" then
			openName = nil
		end
		paint()
	end)
	task.defer(paint)
end

return MatchChrome
