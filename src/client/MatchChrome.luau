--!strict
--[[
	Brazilian Portuguese match HUD.
	Health, lives, money, the wave and the tool stay on the edges.
	Help and building stay closed until their edge buttons open them.
	A game over, a victory, or pause leaves only that card on screen.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local HudSlots = require(Shared:WaitForChild("Defense"):WaitForChild("HudSlots"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))
local BuildClient = require(script.Parent.BuildClient)
local DefenseHud = require(script.Parent.DefenseHud)
local MenuGate = require(script.Parent.MenuGate)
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
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ScrollBarThickness = 6
	frame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	frame.CanvasSize = UDim2.fromOffset(0, 0)
	frame.ScrollingDirection = Enum.ScrollingDirection.Y
	frame.Active = true
	frame.Size = UDim2.new(1, 0, 0, 180)
	frame.Parent = parent
	local inset = Instance.new("UIPadding")
	inset.PaddingTop = UDim.new(0, 4)
	inset.PaddingBottom = UDim.new(0, 4)
	inset.PaddingLeft = UDim.new(0, 4)
	inset.PaddingRight = UDim.new(0, 4)
	inset.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	return frame
end

local HIDE_WHEN_MODAL = {
	"LifeBar",
	"Lives",
	"Coins",
	"Match",
	"Toast",
	"Fallen",
	"KingLine",
	"ToolNow",
	"HelpButton",
	"HelpPanel",
	"BuildBar",
	"BuildToggle",
	"PauseButton",
	"FireButton",
	"RotateButton",
	"MoveStick",
	"Status",
	"Tutorial",
	"WaveLine",
	"Actions",
	"NightChoices",
	"TeleportBar",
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

	local status = gui:FindFirstChild("Status")
	if status and status:IsA("GuiObject") then
		status.Visible = false
	end
	local tutorial = gui:FindFirstChild("Tutorial")
	if tutorial and tutorial:IsA("GuiObject") then
		tutorial.Visible = false
	end

	local helpPanel = Instance.new("Frame")
	helpPanel.Name = "HelpPanel"
	helpPanel.Visible = false
	helpPanel.BackgroundColor3 = HudTheme.Panel
	helpPanel.BackgroundTransparency = 0.08
	helpPanel.BorderSizePixel = 0
	helpPanel.AutomaticSize = Enum.AutomaticSize.Y
	helpPanel.Active = true
	helpPanel.ZIndex = 8
	helpPanel.Parent = gui
	HudHelpers.corner(helpPanel, 10)
	local helpPad = Instance.new("UIPadding")
	helpPad.PaddingTop = UDim.new(0, 8)
	helpPad.PaddingBottom = UDim.new(0, 8)
	helpPad.PaddingLeft = UDim.new(0, 8)
	helpPad.PaddingRight = UDim.new(0, 8)
	helpPad.Parent = helpPanel
	local helpLayout = Instance.new("UIListLayout")
	helpLayout.Padding = UDim.new(0, 8)
	helpLayout.SortOrder = Enum.SortOrder.LayoutOrder
	helpLayout.Parent = helpPanel

	local weekPanel = drawer(helpPanel, "WeekPanel")
	local rolePanel = drawer(helpPanel, "RolePanel")
	local verbPanel = drawer(helpPanel, "VerbPanel")
	weekPanel.LayoutOrder = 4
	rolePanel.LayoutOrder = 5
	verbPanel.LayoutOrder = 6
	local openName: string? = nil
	local helpOpen = false

	local function show(name: string?)
		openName = if openName == name then nil else name
		weekPanel.Visible = helpOpen and openName == "WeekPanel"
		rolePanel.Visible = helpOpen and openName == "RolePanel"
		verbPanel.Visible = helpOpen and openName == "VerbPanel"
	end

	local step = Instance.new("TextLabel")
	step.Name = "NextStep"
	step.LayoutOrder = 1
	step.BackgroundTransparency = 1
	step.Size = UDim2.new(1, 0, 0, 0)
	step.AutomaticSize = Enum.AutomaticSize.Y
	step.TextColor3 = HudTheme.Text
	step.Font = HudTheme.FontTitle
	step.TextSize = 15
	step.TextScaled = false
	step.TextWrapped = true
	step.TextXAlignment = Enum.TextXAlignment.Left
	step.TextYAlignment = Enum.TextYAlignment.Center
	step.AutoLocalize = false
	step.Parent = helpPanel

	local tip = Instance.new("TextLabel")
	tip.Name = "HelpTip"
	tip.LayoutOrder = 2
	tip.BackgroundTransparency = 1
	tip.Size = UDim2.new(1, 0, 0, 0)
	tip.AutomaticSize = Enum.AutomaticSize.Y
	tip.TextColor3 = HudTheme.Text
	tip.Font = HudTheme.FontBody
	tip.TextSize = 14
	tip.TextWrapped = true
	tip.TextXAlignment = Enum.TextXAlignment.Left
	tip.AutoLocalize = false
	tip.Parent = helpPanel

	local dock = Instance.new("Frame")
	dock.Name = "CalmDock"
	dock.LayoutOrder = 3
	dock.BackgroundTransparency = 1
	dock.Size = UDim2.new(1, 0, 0, 0)
	dock.AutomaticSize = Enum.AutomaticSize.Y
	dock.Parent = helpPanel
	local dockLayout = Instance.new("UIListLayout")
	dockLayout.FillDirection = Enum.FillDirection.Vertical
	dockLayout.Padding = UDim.new(0, 8)
	dockLayout.SortOrder = Enum.SortOrder.LayoutOrder
	dockLayout.Parent = dock

	local function dockButton(name: string, key: string, panelName: string): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.new(1, 0, 0, 44)
		btn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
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

	local tool = Instance.new("TextLabel")
	tool.Name = "ToolNow"
	tool.BackgroundColor3 = HudTheme.Panel
	tool.BackgroundTransparency = 0.12
	tool.TextColor3 = HudTheme.Text
	tool.Font = HudTheme.FontTitle
	tool.TextSize = 16
	tool.TextScaled = false
	tool.TextTruncate = Enum.TextTruncate.AtEnd
	tool.TextXAlignment = Enum.TextXAlignment.Center
	tool.AutoLocalize = false
	tool.ZIndex = 5
	tool.ClipsDescendants = true
	tool.Parent = gui
	HudHelpers.corner(tool, 8)
	pad(tool, 8)

	local helpBtn = Instance.new("TextButton")
	helpBtn.Name = "HelpButton"
	helpBtn.BackgroundColor3 = HudTheme.Panel
	helpBtn.TextColor3 = HudTheme.Text
	helpBtn.Font = HudTheme.FontTitle
	helpBtn.TextSize = 16
	helpBtn.TextScaled = false
	helpBtn.AutoLocalize = false
	helpBtn.Text = "?"
	helpBtn.ZIndex = 6
	helpBtn.Parent = gui
	HudHelpers.corner(helpBtn, 8)
	pad(helpBtn, 6)
	helpBtn.Activated:Connect(function()
		local stateNow = ReplicatedStorage:FindFirstChild(Names.State)
		local phaseNow = if stateNow then stateNow:GetAttribute("Phase") else nil
		if phaseNow == "wave" then
			helpOpen = false
			helpPanel.Visible = false
			openName = nil
			show(nil)
			BuildClient.close()
			return
		end
		helpOpen = not helpOpen
		helpPanel.Visible = helpOpen
		if not helpOpen then
			openName = nil
			show(nil)
		end
	end)

	local buildToggle = Instance.new("TextButton")
	buildToggle.Name = "BuildToggle"
	buildToggle.BackgroundColor3 = HudTheme.Panel
	buildToggle.TextColor3 = HudTheme.Text
	buildToggle.Font = HudTheme.FontTitle
	buildToggle.TextSize = 16
	buildToggle.TextScaled = false
	buildToggle.TextTruncate = Enum.TextTruncate.AtEnd
	buildToggle.AutoLocalize = false
	buildToggle.Text = "Construir"
	buildToggle.Visible = false
	buildToggle.ZIndex = 6
	buildToggle.Parent = gui
	HudHelpers.corner(buildToggle, 8)
	pad(buildToggle, 8)
	buildToggle.Activated:Connect(function()
		DefenseHud.press("build")
	end)

	local pauseBtn = Instance.new("TextButton")
	pauseBtn.Name = "PauseButton"
	pauseBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
	pauseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	pauseBtn.Font = Enum.Font.GothamBold
	pauseBtn.TextSize = 16
	pauseBtn.TextScaled = false
	pauseBtn.AutoLocalize = false
	pauseBtn.Text = "Pausa"
	pauseBtn.ZIndex = 7
	pauseBtn.Parent = gui
	HudHelpers.corner(pauseBtn, 8)
	pad(pauseBtn, 8)
	pauseBtn.Activated:Connect(function()
		MatchChrome.togglePause()
	end)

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
	adopt(gui:FindFirstChild("Sound"), 8, verbPanel)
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
			if not slot or not inst or not inst:IsA("GuiObject") then
				return
			end
			inst.AnchorPoint = Vector2.new(0, 0)
			inst.Position = UDim2.fromOffset(slot.x, slot.y)
			inst.Size = UDim2.fromOffset(slot.w, slot.h)
		end
		apply("life", gui:FindFirstChild("LifeBar"))
		apply("lives", gui:FindFirstChild("Lives"))
		apply("coins", gui:FindFirstChild("Coins"))
		apply("trophy", gui:FindFirstChild("Match"))
		apply("pause", pauseBtn)
		apply("help", helpBtn)
		apply("build", buildToggle)
		apply("tool", gui:FindFirstChild("ToolNow"))
		local toast = gui:FindFirstChild("Toast")
		apply("toast", toast)
		if toast and toast:IsA("TextLabel") then
			toast.TextScaled = false
			toast.TextWrapped = true
			toast.TextSize = 15
			toast.TextTruncate = Enum.TextTruncate.AtEnd
			toast.ZIndex = 12
		end
		for _, name in { "Fallen", "KingLine" } do
			local banner = gui:FindFirstChild(name)
			if banner and banner:IsA("GuiObject") then
				apply("toast", banner)
				banner.TextScaled = false
				banner.TextSize = 15
				banner.TextWrapped = true
				banner.ZIndex = 12
			end
		end
		local coins = gui:FindFirstChild("Coins")
		if coins and coins:IsA("TextLabel") then
			coins.TextScaled = false
			coins.TextSize = if w < 520 then 15 else 18
			coins.TextXAlignment = Enum.TextXAlignment.Right
			coins.TextTruncate = Enum.TextTruncate.AtEnd
			coins.ClipsDescendants = true
			pad(coins, 8)
		end
		local life = gui:FindFirstChild("LifeBar")
		if life then
			local lifeText = life:FindFirstChildWhichIsA("TextLabel")
			if lifeText then
				lifeText.TextScaled = true
				pad(lifeText, 6)
			end
		end
		local lives = gui:FindFirstChild("Lives")
		if lives and lives:IsA("TextLabel") then
			lives.TextScaled = true
			lives.TextTruncate = Enum.TextTruncate.AtEnd
			pad(lives, 6)
		end
		local panelW = math.min(280, math.floor(w * 0.42))
		helpPanel.Position = UDim2.fromOffset(slots.help.x, slots.help.y + slots.help.h + 8)
		helpPanel.Size = UDim2.fromOffset(panelW, 0)
		local bar = gui:FindFirstChild("BuildBar")
		if bar and bar:IsA("GuiObject") then
			local railW = math.min(176, math.max(120, math.floor(w * 0.32)))
			local top = slots.build.y + slots.build.h + 8
			local bottom = math.max(top + 48, slots.tool.y - 8)
			bar.AnchorPoint = Vector2.new(0, 0)
			bar.Position = UDim2.fromOffset(w - 12 - railW, top)
			bar.Size = UDim2.fromOffset(railW, bottom - top)
		end
		local cardW = math.min(360, w - 24)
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
	end

	local function applyPaint()
		local locale = "pt"
		weekBtn.Text = i18n.t("Week", locale)
		roleBtn.Text = i18n.t("RolesButton", locale)
		verbBtn.Text = i18n.t("ActionsButton", locale)
		helpBtn.Text = "?"
		pauseBtn.Text = i18n.t("Pause", locale)
		continueBtn.Text = i18n.t("Continue", locale)
		tip.Text = i18n.t("TipCard", locale)
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local phase = phaseOf()
		if phase == "lost" or phase == "clear" then
			if paused then
				paused = false
				MenuGate.set(false)
			end
		end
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
		local toolName = if typeof(id) == "string" then i18n.t(id, locale) else i18n.t("Knife", locale)
		if typeof(id) ~= "string" and equipped and equipped.Name ~= "" then
			toolName = equipped.Name
		end
		if id == "Pistol" then
			local mag = tonumber(player:GetAttribute("PistolMag")) or 0
			local reserve = tonumber(player:GetAttribute("PistolAmmo")) or 0
			toolName = string.format("%s  %d / %d", toolName, mag, reserve)
		end
		local tool = gui:FindFirstChild("ToolNow")
		if tool and tool:IsA("TextLabel") then
			tool.Text = toolName
			tool.TextTruncate = Enum.TextTruncate.AtEnd
			tool.TextScaled = false
			tool.TextSize = 16
		end
		local friendHint = gui:FindFirstChild("FriendJoin", true)
		if friendHint and friendHint:IsA("GuiObject") then
			friendHint.Visible = #Players:GetPlayers() > 1
		end

		local mode = modalKind()
		local fighting = phase == "wave"
		gui:SetAttribute("HudModal", mode ~= nil)
		local playing = mode == nil
		-- Funções, Ações and Construção shut the moment a wave is fighting.
		if fighting or not playing then
			helpOpen = false
			openName = nil
			show(nil)
			BuildClient.close()
		end
		helpPanel.Visible = playing and helpOpen and not fighting
		helpBtn.Visible = playing
		buildToggle.Visible = false
		pauseBtn.Visible = playing
		for _, name in HIDE_WHEN_MODAL do
			local inst = gui:FindFirstChild(name)
			if inst and inst:IsA("GuiObject") then
				if playing then
					if name == "Status" or name == "Tutorial" or name == "Actions" or name == "NightChoices" or name == "TeleportBar" or name == "WaveLine" then
						inst.Visible = false
					elseif name == "HelpPanel" then
						inst.Visible = helpOpen and phaseOf() ~= "wave"
					elseif name == "BuildBar" or name == "BuildToggle" then
						inst.Visible = name == "BuildBar" and phaseOf() ~= "wave" and BuildClient.isBuilding()
					elseif name == "Toast" or name == "Fallen" or name == "KingLine" or name == "FireButton" or name == "RotateButton" or name == "MoveStick" then
						-- Owners of these decide when they show.
					else
						inst.Visible = true
					end
				else
					inst.Visible = false
				end
			end
		end
		local summary = gui:FindFirstChild("Summary")
		if summary and summary:IsA("GuiObject") then
			summary.Visible = mode == "lost" or mode == "clear"
		end
		pauseCard.Visible = mode == "pause"
		if retry and retry:IsA("GuiObject") then
			retry.Visible = mode == "lost" or mode == "clear"
		end
		if not playing then
			local toast = gui:FindFirstChild("Toast")
			if toast and toast:IsA("GuiObject") then
				toast.Visible = false
			end
		end
	end

	paint = function()
		applyPaint()
		place()
	end

	paint()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	if state then
		state.AttributeChanged:Connect(function(attr)
			if attr == "Phase" and state:GetAttribute("Phase") == "wave" then
				helpOpen = false
				helpPanel.Visible = false
				openName = nil
				show(nil)
				BuildClient.close()
				local bar = gui:FindFirstChild("BuildBar")
				if bar and bar:IsA("GuiObject") then
					bar.Visible = false
				end
			end
			task.defer(paint)
		end)
	else
		task.spawn(function()
			local found = ReplicatedStorage:WaitForChild(Names.State, 30)
			if found then
				found.AttributeChanged:Connect(function(attr)
					if attr == "Phase" and found:GetAttribute("Phase") == "wave" then
						helpOpen = false
						helpPanel.Visible = false
						openName = nil
						show(nil)
						BuildClient.close()
						local bar = gui:FindFirstChild("BuildBar")
						if bar and bar:IsA("GuiObject") then
							bar.Visible = false
						end
					end
					task.defer(paint)
				end)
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
	BuildClient.onChanged(function()
		paint()
	end)
	task.defer(paint)
end

return MatchChrome
