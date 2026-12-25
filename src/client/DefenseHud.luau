--!strict
--[[
	School HUD. Scale frames, DeviceSafeInsets, authored PT/EN, AutoLocalize off.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local CampaignText = require(Shared:WaitForChild("Campaign"):WaitForChild("CampaignText"))
local HudTheme = require(script.Parent.Hud.HudTheme)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local ToastFit = require(script.Parent.Hud.ToastFit)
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
local livesText: TextLabel
local toastLabel: TextLabel
local readyBtn: TextButton
local retryBtn: TextButton
local shopBtn: TextButton
local buildBtn: TextButton
local reloadBtn: TextButton
local fallen: TextLabel
local counts: { [string]: TextLabel } = {}
local watching: Player? = nil
local waveTitle: TextLabel
local waveLine: TextLabel
local hudGui: ScreenGui? = nil
local trophyFill: Frame
local trophyText: TextLabel
local trophyCluster: Frame
local coinChip: TextLabel
local holdBtn: TextButton
local holdFill: Frame
local meleeBtn: TextButton
local gunBtn: TextButton
local pieceBtn: TextButton
local signalRow: Frame
local worldFill: Frame? = nil
local worldRead: TextLabel? = nil
local pieceName = "WoodDoor"
local holdingSkip = false
local holdStarted = 0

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

function DefenseHud.setPiece(id: string)
	pieceName = id
	if pieceBtn then
		pieceBtn.Text = i18n.t("HandPiece", locale) .. "\n" .. i18n.t(id, locale)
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
		local hum = other ~= player
			and other.Character
			and other.Character:FindFirstChildOfClass("Humanoid")
		if hum and other:GetAttribute("Finished") ~= true then
			watching = other
			cam.CameraSubject = hum
			return
		end
	end
end

-- Spectate switch (E11): while out, move the camera to the next or previous
-- teammate still playing. Returns the name being watched (or nil).
function DefenseHud.watchNext(dir: number): string?
	local cam = Workspace.CurrentCamera
	local list = {}
	for _, other in Players:GetPlayers() do
		local hum = other ~= player
			and other.Character
			and other.Character:FindFirstChildOfClass("Humanoid")
		if hum and other:GetAttribute("Finished") ~= true then
			table.insert(list, other)
		end
	end
	if #list == 0 or not cam then
		return nil
	end
	table.sort(list, function(a, b)
		return a.UserId < b.UserId
	end)
	local index = 0
	for i, other in list do
		if other == watching then
			index = i
		end
	end
	index = ((index - 1 + dir) % #list) + 1
	local pick = list[index]
	local hum = pick.Character and pick.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		watching = pick
		cam.CameraSubject = hum
	end
	return pick.DisplayName
end

function DefenseHud.watchingName(): string?
	return if watching and watching.Parent then watching.DisplayName else nil
end

local function refresh()
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	local campaign = CampaignText.isCampaign(state)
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
	local trophyHp = if state then state:GetAttribute("TrophyHealth") else Balance.TrophyHealth
	local trophyMax = if state then state:GetAttribute("TrophyMax") else Balance.TrophyHealth
	if typeof(trophyHp) ~= "number" then
		trophyHp = Balance.TrophyHealth
	end
	if typeof(trophyMax) ~= "number" or trophyMax <= 0 then
		trophyMax = Balance.TrophyHealth
	end
	local trophyShare = math.clamp(trophyHp / trophyMax, 0, 1)
	if trophyFill then
		trophyFill.Size = UDim2.fromScale(trophyShare, 1)
		trophyFill.BackgroundColor3 = if trophyShare > 0.5
			then Color3.fromRGB(196, 30, 58)
			elseif trophyShare > 0.25 then Color3.fromRGB(240, 180, 40)
			else Color3.fromRGB(220, 40, 50)
		trophyText.Text = string.format("%s %d", i18n.t("TrophyWord", locale), math.ceil(trophyHp))
	end
	if worldFill then
		worldFill.Size = UDim2.fromScale(trophyShare, 1)
	end
	if worldRead then
		worldRead.Text = string.format("%s %d", i18n.t("TrophyWord", locale), math.ceil(trophyHp))
	end
	local readyGot = if state then state:GetAttribute("ReadyGot") else 0
	local readyNeed = if state then state:GetAttribute("ReadyNeed") else 1
	if typeof(readyGot) ~= "number" then
		readyGot = 0
	end
	if typeof(readyNeed) ~= "number" then
		readyNeed = 1
	end
	local countLine = if left == 1
		then i18n.f("ZombieCountOne", locale, quota)
		else i18n.f("ZombieCount", locale, left, quota)
	local cam = workspace.CurrentCamera
	local short = cam ~= nil and cam.ViewportSize.Y < 450
	local quietWave = phase == "wave" and wave == 3
	if waveTitle then
		waveTitle.Text = i18n.f("Wave", locale, wave)
		waveTitle.Visible = false
		trophyCluster.Visible = false
		local modal = hudGui ~= nil and hudGui:GetAttribute("HudModal") == true
		waveLine.Visible = not modal and phase ~= "lost" and phase ~= "clear"
		local hp = math.ceil(trophyHp)
		local maxHp = math.ceil(trophyMax)
		local rest = math.max(0, math.floor(left))
		if phase == "wave" then
			if quietWave or clock <= 0 then
				waveLine.Text = i18n.f("WaveLineRestDone", locale, wave, hp, maxHp, rest)
			else
				waveLine.Text = i18n.f("WaveLineRest", locale, wave, hp, maxHp, rest, clock)
			end
		elseif phase == "build" or phase == "break" then
			waveLine.Text = i18n.f("NextWaveLine", locale, clock, hp, maxHp)
		else
			waveLine.Text = i18n.f("WaveLineRestDone", locale, wave, hp, maxHp, rest)
		end
		local pillGui = player:FindFirstChild("PlayerGui")
		pillGui = pillGui and pillGui:FindFirstChild("WavePill")
		local pillFill = pillGui and pillGui:FindFirstChild("TrophyPillFill")
		if campaign and state then
			-- Campaign: one objective (or Seu Tobias on the radio) in the top pill.
			waveLine.Text = CampaignText.objective(state, locale)
			trophyShare = CampaignText.progress(state)
		end
		if pillFill and pillFill:IsA("GuiObject") then
			pillFill.Size = UDim2.fromScale(trophyShare, 1)
			pillFill.BackgroundColor3 = if trophyShare > 0.5
				then Color3.fromRGB(196, 30, 58)
				elseif trophyShare > 0.25 then Color3.fromRGB(240, 180, 40)
				else Color3.fromRGB(220, 40, 50)
		end
	end
	if phase == "wave" then
		if quietWave then
			detail.Text = if releasing then countLine else i18n.t("Finish", locale)
		elseif short then
			detail.Text = countLine
		elseif releasing then
			detail.Text = countLine .. "\n" .. i18n.f("Clock", locale, clock)
		else
			detail.Text = countLine .. "\n" .. i18n.t("Finish", locale)
		end
	elseif phase == "clear" then
		detail.Text = i18n.t("SafeDetail", locale)
	elseif phase == "lost" then
		local cause = if bannerKey == "TrophyLost"
			then "TrophyLostDetail"
			elseif bannerKey == "BearFell" then "BearFellDetail"
			else "LostDetail"
		detail.Text = i18n.t(cause, locale)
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
		lifeText.Text = string.format(
			"%s %d / %d",
			i18n.t(if campaign then "Energy" else "Health", locale),
			math.ceil(tonumber(health) or 0),
			max
		)
	end
	if livesText then
		local livesN = tonumber(player:GetAttribute("Lives"))
		if livesN == nil then
			livesN = Balance.Lives
		end
		livesText.Text = if campaign
			then CampaignText.bearState(player, locale)
			else i18n.f("LivesCount", locale, livesN)
	end
	-- Health has its own bar. Lives sit beside it. R$ sits in the corner chip.
	stats.Text = ""
	if coinChip then
		coinChip.Text = string.format("R$ %s", tostring(coins))
	end
	local equipped = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if equipped and equipped:GetAttribute("WeaponId") == "Pistol" then
		local mag = tonumber(player:GetAttribute("PistolMag")) or 0
		local reserve = tonumber(player:GetAttribute("PistolAmmo")) or 0
		stats.Text ..= string.format("%s %d / %d", i18n.t("Bullets", locale), mag, reserve)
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
	local interval = phase == "build" or phase == "break"
	local solo = #Players:GetPlayers() <= 1
	local modal = hudGui ~= nil and hudGui:GetAttribute("HudModal") == true
	-- Solo has nobody to wait for and nobody to ping.
	readyBtn.Visible = interval and not solo and not modal
	if holdBtn then
		holdBtn.Visible = interval and not modal
		-- Cycle 3 finding 5: say what the hold skips. It only shortens the
		-- rest-room wait, the prep countdown or the pause between waves; the
		-- climax bar and the waves themselves cannot be skipped.
		local chapterState = if campaign and state then state:GetAttribute("ChapterState") else nil
		local holdKey = if chapterState == "Resting"
			then "HoldStart"
			elseif chapterState == "ClimaxPrep" or chapterState == "FinalePrep" then "HoldPrep"
			elseif campaign and phase == "break" then "HoldPause"
			else "HoldSkip"
		local input = UserInputService.PreferredInput
		local keyHint = if not campaign
			then ""
			elseif input == Enum.PreferredInput.KeyboardAndMouse then " (H)"
			elseif input == Enum.PreferredInput.Gamepad then " (R3)"
			else ""
		holdBtn.Text = i18n.t(holdKey, locale) .. keyHint
	end
	if signalRow then
		signalRow.Visible = not solo and (phase == "build" or phase == "break" or phase == "wave")
	end
	if meleeBtn then
		local meleeId = player:GetAttribute("MeleeId")
		meleeBtn.Text = i18n.t("HandMelee", locale)
			.. "\n"
			.. i18n.t(if typeof(meleeId) == "string" then meleeId else "Knife", locale)
		local gunId = player:GetAttribute("GunId")
		gunBtn.Visible = typeof(gunId) == "string" and gunId ~= ""
		if gunBtn.Visible then
			gunBtn.Text = i18n.t("HandGun", locale) .. "\n" .. i18n.t(gunId :: string, locale)
		end
		pieceBtn.Text = i18n.t("HandPiece", locale) .. "\n" .. i18n.t(pieceName, locale)
	end
	-- After a win the same button starts a new match (QA A2).
	retryBtn.Visible = phase == "lost" or phase == "clear"
	readyBtn.Text = i18n.f("ReadyCount", locale, readyGot, readyNeed)
	retryBtn.Text = i18n.t(if phase == "clear" then "PlayAgain" else "Retry", locale)
	local out = player:GetAttribute("Finished") == true and phase ~= "lost" and phase ~= "clear"
	local campaignBanner = if campaign then CampaignText.banner(player, locale) else nil
	fallen.Visible = out or (campaignBanner ~= nil and phase ~= "lost" and phase ~= "clear")
	fallen.Text = if campaignBanner then campaignBanner else i18n.t("YouFell", locale)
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
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- Above TouchGui so phone taps reach the hotbar, drawers, and hold-to-skip.
	gui.DisplayOrder = 4
	gui.Parent = player:WaitForChild("PlayerGui")
	hudGui = gui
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
	panel.Visible = false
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
	lifeText.TextWrapped = true
	lifeText.AutoLocalize = false
	lifeText.ZIndex = 2
	lifeText.Parent = life
	local lifeCap = Instance.new("UITextSizeConstraint")
	lifeCap.MinTextSize = 10
	lifeCap.MaxTextSize = 22
	lifeCap.Parent = lifeText

	livesText = Instance.new("TextLabel")
	livesText.Name = "Lives"
	livesText.AnchorPoint = Vector2.new(0, 0)
	livesText.Position = UDim2.fromOffset(250, 56)
	livesText.Size = UDim2.fromOffset(116, 44)
	livesText.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	livesText.BackgroundTransparency = 0.2
	livesText.BorderSizePixel = 0
	livesText.TextColor3 = Color3.fromRGB(255, 255, 255)
	livesText.TextStrokeTransparency = 0.4
	livesText.Font = Enum.Font.GothamBold
	livesText.Text = i18n.f("LivesCount", locale, Balance.Lives)
	livesText.TextScaled = true
	livesText.TextWrapped = false
	livesText.AutoLocalize = false
	livesText.Parent = gui
	local livesCorner = Instance.new("UICorner")
	livesCorner.CornerRadius = UDim.new(0, 8)
	livesCorner.Parent = livesText
	local livesPad = Instance.new("UIPadding")
	livesPad.PaddingLeft = UDim.new(0, 6)
	livesPad.PaddingRight = UDim.new(0, 6)
	livesPad.Parent = livesText
	local livesCap = Instance.new("UITextSizeConstraint")
	livesCap.MinTextSize = 12
	livesCap.MaxTextSize = 20
	livesCap.Parent = livesText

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
	actions.Visible = false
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

	-- Center of the match: wave, then the shared trophy bar.
	trophyCluster = Instance.new("Frame")
	trophyCluster.Name = "Match"
	trophyCluster.AnchorPoint = Vector2.new(0.5, 0)
	trophyCluster.Position = UDim2.fromScale(0.5, 0.02)
	trophyCluster.Size = UDim2.fromScale(0.36, 0.12)
	trophyCluster.BackgroundTransparency = 1
	trophyCluster.Parent = gui
	waveTitle = label(trophyCluster, "Wave", UDim2.fromScale(1, 0.42), UDim2.fromScale(0.5, 0))
	waveTitle.BackgroundTransparency = 0.25
	waveTitle.Font = HudTheme.FontTitle
	local track = Instance.new("Frame")
	track.Name = "TrophyTrack"
	track.Position = UDim2.fromScale(0.08, 0.52)
	track.Size = UDim2.fromScale(0.84, 0.38)
	track.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	track.BorderSizePixel = 0
	track.Parent = trophyCluster
	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(0.4, 0)
	trackCorner.Parent = track
	trophyFill = Instance.new("Frame")
	trophyFill.Name = "Fill"
	trophyFill.Size = UDim2.fromScale(1, 1)
	trophyFill.BackgroundColor3 = Color3.fromRGB(196, 30, 58)
	trophyFill.BorderSizePixel = 0
	trophyFill.Parent = track
	local trophyCorner = Instance.new("UICorner")
	trophyCorner.CornerRadius = UDim.new(0.4, 0)
	trophyCorner.Parent = trophyFill
	trophyText = Instance.new("TextLabel")
	trophyText.Size = UDim2.fromScale(1, 1)
	trophyText.BackgroundTransparency = 1
	trophyText.TextColor3 = Color3.fromRGB(255, 255, 255)
	trophyText.TextStrokeTransparency = 0.35
	trophyText.Font = Enum.Font.GothamBold
	trophyText.TextScaled = true
	trophyText.AutoLocalize = false
	trophyText.ZIndex = 2
	trophyText.Parent = track
	local trophyCap = Instance.new("UITextSizeConstraint")
	trophyCap.MinTextSize = 12
	trophyCap.MaxTextSize = 22
	trophyCap.Parent = trophyText
	waveLine = label(gui, "WaveLine", UDim2.fromScale(0.7, 0.06), UDim2.fromScale(0.5, 0.02))
	waveLine.Visible = false
	waveLine.Font = HudTheme.FontTitle

	coinChip = label(gui, "Coins", UDim2.fromScale(0.16, 0.055), UDim2.fromScale(0.82, 0.1))
	coinChip.AnchorPoint = Vector2.new(1, 0)
	coinChip.TextXAlignment = Enum.TextXAlignment.Right
	coinChip.Font = HudTheme.FontTitle

	holdBtn = Instance.new("TextButton")
	holdBtn.Name = "HoldSkip"
	holdBtn.AnchorPoint = Vector2.new(0.5, 1)
	holdBtn.Position = UDim2.fromScale(0.5, 0.7)
	holdBtn.Size = UDim2.fromScale(0.32, 0.07)
	holdBtn.BackgroundColor3 = Color3.fromRGB(36, 120, 64)
	holdBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	holdBtn.Font = HudTheme.FontTitle
	holdBtn.TextScaled = true
	holdBtn.AutoLocalize = false
	holdBtn.Text = ""
	holdBtn.Visible = false
	holdBtn.Parent = gui
	HudHelpers.corner(holdBtn, 10)
	local holdMin = Instance.new("UISizeConstraint")
	holdMin.MinSize = Vector2.new(180, 44)
	holdMin.Parent = holdBtn
	holdFill = Instance.new("Frame")
	holdFill.Name = "Fill"
	holdFill.Size = UDim2.fromScale(0, 1)
	holdFill.BackgroundColor3 = Color3.fromRGB(90, 200, 110)
	holdFill.BorderSizePixel = 0
	holdFill.ZIndex = 0
	holdFill.Parent = holdBtn
	local holdCorner = Instance.new("UICorner")
	holdCorner.CornerRadius = UDim.new(0, 10)
	holdCorner.Parent = holdFill
	local holdCap = Instance.new("UITextSizeConstraint")
	holdCap.MinTextSize = 14
	holdCap.MaxTextSize = 22
	holdCap.Parent = holdBtn

	local hands = Instance.new("Frame")
	hands.Name = "Hands"
	hands.AnchorPoint = Vector2.new(0.5, 1)
	hands.Position = UDim2.fromScale(0.5, 0.9)
	hands.Size = UDim2.fromScale(0.48, 0.08)
	hands.BackgroundTransparency = 1
	hands.Parent = gui
	local handsLayout = Instance.new("UIListLayout")
	handsLayout.FillDirection = Enum.FillDirection.Horizontal
	handsLayout.Padding = UDim.new(0.02, 0)
	handsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	handsLayout.Parent = hands
	local function hand(name: string): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromScale(0.32, 1)
		btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		btn.TextColor3 = Color3.fromRGB(245, 245, 245)
		btn.Font = Enum.Font.GothamBold
		btn.TextScaled = true
		btn.AutoLocalize = false
		btn.Parent = hands
		HudHelpers.corner(btn, 8)
		local cap = Instance.new("UITextSizeConstraint")
		cap.MinTextSize = 11
		cap.MaxTextSize = 16
		cap.Parent = btn
		local min = Instance.new("UISizeConstraint")
		min.MinSize = Vector2.new(72, 40)
		min.Parent = btn
		return btn
	end
	meleeBtn = hand("Melee")
	gunBtn = hand("Gun")
	pieceBtn = hand("Piece")

	signalRow = Instance.new("Frame")
	signalRow.Name = "Signals"
	signalRow.AnchorPoint = Vector2.new(0.5, 1)
	signalRow.Position = UDim2.fromScale(0.5, 0.6)
	signalRow.Size = UDim2.fromScale(0.42, 0.055)
	signalRow.BackgroundTransparency = 1
	signalRow.Visible = false
	signalRow.Parent = gui
	local signalLayout = Instance.new("UIListLayout")
	signalLayout.FillDirection = Enum.FillDirection.Horizontal
	signalLayout.Padding = UDim.new(0.02, 0)
	signalLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	signalLayout.Parent = signalRow
	local function signal(name: string, key: string): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.fromScale(0.3, 1)
		btn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextScaled = true
		btn.AutoLocalize = false
		btn.Parent = signalRow
		HudHelpers.corner(btn, 8)
		local cap = Instance.new("UITextSizeConstraint")
		cap.MinTextSize = 12
		cap.MaxTextSize = 16
		cap.Parent = btn
		btn.Activated:Connect(function()
			local fn = handlers[key]
			if fn then
				fn()
			end
		end)
		return btn
	end
	local hereBtn = signal("Here", "here")
	local careBtn = signal("Care", "care")
	local nudgeBtn = signal("Nudge", "nudge")
	local function paintSignals()
		hereBtn.Text = i18n.t("Here", locale)
		careBtn.Text = i18n.t("Careful", locale)
		nudgeBtn.Text = i18n.t("Nudge", locale)
	end
	paintSignals()

	local function setHold(down: boolean)
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local phaseNow = if state then state:GetAttribute("Phase") else ""
		if down and phaseNow ~= "build" and phaseNow ~= "break" then
			return
		end
		if down and not holdingSkip then
			holdingSkip = true
			holdStarted = os.clock()
			local fn = handlers.skipDown
			if fn then
				fn()
			end
		elseif not down and holdingSkip then
			holdingSkip = false
			holdFill.Size = UDim2.fromScale(0, 1)
			local fn = handlers.skipUp
			if fn then
				fn()
			end
		end
	end
	holdBtn.MouseButton1Down:Connect(function()
		setHold(true)
	end)
	holdBtn.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			setHold(true)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.H
			or input.KeyCode == Enum.KeyCode.ButtonR3
		then
			setHold(false)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		-- H on desktop, R3 on gamepad (free: Jump is A, Fire is R2).
		if
			processed
			or (input.KeyCode ~= Enum.KeyCode.H and input.KeyCode ~= Enum.KeyCode.ButtonR3)
		then
			return
		end
		setHold(true)
	end)
	RunService.Heartbeat:Connect(function()
		if not holdingSkip then
			return
		end
		local alpha = math.clamp((os.clock() - holdStarted) / Balance.HoldSkip, 0, 1)
		holdFill.Size = UDim2.fromScale(alpha, 1)
	end)
	meleeBtn.Activated:Connect(function()
		local fn = handlers.equipMelee
		if fn then
			fn()
		end
	end)
	gunBtn.Activated:Connect(function()
		local fn = handlers.equipGun
		if fn then
			fn()
		end
	end)
	pieceBtn.Activated:Connect(function()
		local fn = handlers.piece
		if fn then
			fn()
		end
	end)

	task.spawn(function()
		local tagged = CollectionService:GetTagged(Names.Tags.Trophy)
		local host = tagged[1]
		if not host or not host:IsA("BasePart") then
			host = CollectionService:GetInstanceAddedSignal(Names.Tags.Trophy):Wait()
		end
		if not host or not host:IsA("BasePart") or host:FindFirstChild("TrophyLife") then
			return
		end
		local board = Instance.new("BillboardGui")
		board.Name = "TrophyLife"
		board.Size = UDim2.fromScale(5, 1.2)
		board.StudsOffset = Vector3.new(0, 3.4, 0)
		board.MaxDistance = 180
		board.AlwaysOnTop = false
		board.Parent = host
		worldRead = Instance.new("TextLabel")
		worldRead.Size = UDim2.fromScale(1, 0.45)
		worldRead.BackgroundTransparency = 1
		worldRead.TextColor3 = Color3.fromRGB(255, 230, 140)
		worldRead.Font = Enum.Font.GothamBold
		worldRead.TextScaled = true
		worldRead.AutoLocalize = false
		worldRead.Parent = board
		local back = Instance.new("Frame")
		back.Position = UDim2.fromScale(0, 0.5)
		back.Size = UDim2.fromScale(1, 0.4)
		back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
		back.BorderSizePixel = 0
		back.Parent = board
		worldFill = Instance.new("Frame")
		worldFill.Name = "Fill"
		worldFill.Size = UDim2.fromScale(1, 1)
		worldFill.BackgroundColor3 = Color3.fromRGB(196, 30, 58)
		worldFill.BorderSizePixel = 0
		worldFill.Parent = back
		refresh()
	end)

	local nudged = 0
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 30)
		if not state then
			return
		end
		state:GetAttributeChangedSignal("SkipNudge"):Connect(function()
			local stamp = state:GetAttribute("SkipNudge")
			if typeof(stamp) ~= "number" or stamp == nudged then
				return
			end
			nudged = stamp
			holdBtn.BackgroundColor3 = Color3.fromRGB(255, 214, 70)
			task.delay(0.35, function()
				if holdBtn.Parent then
					holdBtn.BackgroundColor3 = Color3.fromRGB(36, 120, 64)
				end
			end)
		end)
	end)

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
	LocaleController.onChanged(function()
		locale = "pt"
		paintSignals()
		refresh()
	end)

	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 30)
		if state then
			state.AttributeChanged:Connect(refresh)
		end
		player.AttributeChanged:Connect(refresh)
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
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

function DefenseHud.toast(text: string, seconds: number?)
	local screen = toastLabel.Parent
	if screen and screen:IsA("ScreenGui") and screen:GetAttribute("HudModal") == true then
		toastLabel.Visible = false
		return
	end
	local hold = if typeof(seconds) == "number" and seconds > 0 then seconds else 2.2
	toastLabel.Text = text
	toastLabel.TextWrapped = true
	toastLabel.TextScaled = false
	toastLabel.TextSize = 15
	toastLabel.Visible = true
	toastLabel.AutoLocalize = false
	ToastFit.refit(toastLabel)
	task.delay(hold, function()
		if toastLabel.Text == text then
			toastLabel.Visible = false
		end
	end)
end

function DefenseHud.locale(): string
	return "pt"
end

return DefenseHud
