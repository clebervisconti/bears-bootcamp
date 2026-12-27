--!strict
--[[
	Brazilian Portuguese match HUD.

	A fight shows only the vitals, a thin wave pill, and a slim right rail.
	Construção, Funções, Ações, Loja and Semana each open one left-edge
	drawer and close the others. Game over, victory and pause are the
	only center cards, and they hide every drawer.
]]

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HudOwnership = require(Shared:WaitForChild("Defense"):WaitForChild("HudOwnership"))
local HudSlots = require(Shared:WaitForChild("Defense"):WaitForChild("HudSlots"))
local TouchFit = require(Shared:WaitForChild("Defense"):WaitForChild("TouchFit"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))
local BuildClient = require(script.Parent.BuildClient)
local DefenseHud = require(script.Parent.DefenseHud)
local MenuGate = require(script.Parent.MenuGate)
local ShopClient = require(script.Parent.ShopClient)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local HudTheme = require(script.Parent.Hud.HudTheme)
local LabelFit = require(script.Parent.Hud.LabelFit)
local Slots = require(script.Parent.Hud.Slots)
local TextScale = require(script.Parent.Hud.TextScale)
local ToastFit = require(script.Parent.Hud.ToastFit)

local MatchChrome = {}

local paused = false
local paint: () -> () = function() end

function MatchChrome.isPaused(): boolean
	return paused
end

-- Re-run paint + place (PromptChip changes what the top slot holds).
function MatchChrome.relayout()
	paint()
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
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer("pause", paused)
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
	frame.ClipsDescendants = true
	frame.Position = UDim2.fromOffset(0, 50)
	frame.Size = UDim2.new(1, 0, 1, -50)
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

local SHOW_WHILE_PLAYING = HudOwnership.ShowWhilePlaying
-- Children whose visibility another module owns (see HudOwnership).
local OWN_VISIBILITY = HudOwnership.OwnVisibility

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
	local lastOpen: string? = nil
	local seenPhase = ""

	local edge = Instance.new("Frame")
	edge.Name = "EdgeDrawer"
	edge.Visible = false
	edge.BackgroundColor3 = HudTheme.Panel
	edge.BackgroundTransparency = 0.06
	edge.BorderSizePixel = 0
	edge.Active = true
	edge.ClipsDescendants = true
	edge.ZIndex = 14
	edge.Parent = gui
	HudHelpers.corner(edge, 10)

	local crateOdds = Instance.new("TextLabel")
	crateOdds.Name = "CrateOdds"
	crateOdds.Visible = false
	crateOdds.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	crateOdds.BackgroundTransparency = 0.2
	crateOdds.BorderSizePixel = 0
	crateOdds.Font = HudTheme.FontTitle
	crateOdds.TextSize = 14
	crateOdds.TextWrapped = true
	crateOdds.TextColor3 = Color3.fromRGB(255, 255, 255)
	crateOdds.TextXAlignment = Enum.TextXAlignment.Left
	crateOdds.TextYAlignment = Enum.TextYAlignment.Top
	crateOdds.AutoLocalize = false
	crateOdds.ZIndex = 13
	crateOdds.Parent = gui
	HudHelpers.corner(crateOdds, 8)
	pad(crateOdds, 8)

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
	-- 44 px touch target (E15); the drawer bodies start below it.
	closeBtn.Position = UDim2.new(1, -4, 0, 2)
	closeBtn.Size = UDim2.fromOffset(44, 44)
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

	local function releaseFocus()
		GuiService.SelectedObject = nil
	end

	local function shutDrawer()
		openName = nil
		edge.Visible = false
		buildBody.Visible = false
		roleBody.Visible = false
		verbBody.Visible = false
		weekBody.Visible = false
		releaseFocus()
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

	-- Gamepad B (GamepadFocus) and any other "close the menu" path.
	function MatchChrome.closeDrawers()
		shutDrawer()
		paint()
	end

	local compactRail: (on: boolean) -> () = function(_on: boolean) end
	local function railButton(name: string, label: string): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = HudTheme.FontTitle
		btn.TextSize = 14
		btn.TextScaled = false
		btn.TextWrapped = false
		btn.TextTruncate = Enum.TextTruncate.None
		btn.TextXAlignment = Enum.TextXAlignment.Center
		btn.AutoLocalize = false
		btn.Text = ""
		btn.ZIndex = 6
		btn.Active = true
		btn.ClipsDescendants = true
		btn.Parent = gui
		HudHelpers.corner(btn, 8)
		local caption = Instance.new("TextLabel")
		caption.Name = "Caption"
		caption.BackgroundTransparency = 1
		caption.Position = UDim2.fromOffset(6, 0)
		caption.Size = UDim2.new(1, -34, 1, 0)
		caption.Font = HudTheme.FontTitle
		caption.TextSize = 14
		caption.TextColor3 = Color3.fromRGB(255, 255, 255)
		caption.TextXAlignment = Enum.TextXAlignment.Left
		caption.TextYAlignment = Enum.TextYAlignment.Center
		caption.TextWrapped = false
		caption.TextTruncate = Enum.TextTruncate.None
		caption.AutoLocalize = false
		caption.Text = label
		caption.ZIndex = 6
		caption.Parent = btn
		local badge = Instance.new("TextLabel")
		badge.Name = "Badge"
		badge.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
		badge.BackgroundTransparency = 0.05
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.new(1, -4, 0.5, 0)
		badge.Size = UDim2.fromOffset(20, 18)
		badge.Font = HudTheme.FontTitle
		badge.TextSize = 11
		badge.TextColor3 = Color3.fromRGB(255, 220, 160)
		badge.TextXAlignment = Enum.TextXAlignment.Center
		badge.TextYAlignment = Enum.TextYAlignment.Center
		badge.AutoLocalize = false
		badge.ZIndex = 7
		badge.Parent = btn
		HudHelpers.corner(badge, 4)
		local badgePad = Instance.new("UIPadding")
		badgePad.PaddingLeft = UDim.new(0, 2)
		badgePad.PaddingRight = UDim.new(0, 2)
		badgePad.Parent = badge
		local glyph = Instance.new("ImageLabel")
		glyph.Name = "Glyph"
		glyph.BackgroundTransparency = 1
		glyph.AnchorPoint = Vector2.new(1, 0.5)
		glyph.Position = UDim2.new(1, -4, 0.5, 0)
		glyph.Size = UDim2.fromOffset(16, 16)
		glyph.ScaleType = Enum.ScaleType.Fit
		glyph.Visible = false
		glyph.ZIndex = 7
		glyph.Parent = btn
		return btn
	end

	local railBuild = railButton("RailBuild", "Construir")
	local railShop = railButton("RailShop", "Loja")
	local railRoles = railButton("RailRoles", "Funções")
	local pauseBtn = railButton("PauseButton", "Pausa")

	-- Compact rail entries (campaign, short screens): icon plus short text,
	-- fitted on one or two lines without breaking a word (LabelFit).
	local RAIL_ICON: { [TextButton]: string } = {
		[railBuild] = "🔨",
		[railShop] = "🛒",
		[railRoles] = "⭐",
		[pauseBtn] = "⏸",
	}
	local railCompact = false
	compactRail = function(on: boolean)
		railCompact = on
		for btn, icon in RAIL_ICON do
			local caption = btn:FindFirstChild("Caption")
			if caption and caption:IsA("TextLabel") then
				local full = caption:GetAttribute("Full")
				if typeof(full) ~= "string" then
					full = caption.Text
				end
				if on then
					caption:SetAttribute("Full", full)
					local short = if btn == railRoles then "Funções" else full :: string
					caption.TextXAlignment = Enum.TextXAlignment.Center
					LabelFit.fit(
						caption,
						{ icon .. " " .. (full :: string), icon .. " " .. short, icon },
						14,
						10
					)
				elseif caption:GetAttribute("Full") ~= nil then
					caption.Text = full :: string
					caption:SetAttribute("Full", nil)
					caption.TextXAlignment = Enum.TextXAlignment.Left
					caption.TextWrapped = false
					caption.TextScaled = false
					caption.TextSize = 14
				end
			end
		end
	end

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
	tool.Visible = false

	local hotbar = Instance.new("Frame")
	hotbar.Name = "Hotbar"
	hotbar.BackgroundTransparency = 1
	hotbar.BorderSizePixel = 0
	hotbar.Visible = true
	hotbar.ClipsDescendants = true
	hotbar.ZIndex = 6
	hotbar.Parent = gui
	local function hotSlot(name: string): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = HudTheme.FontTitle
		btn.TextSize = 13
		btn.TextScaled = false
		btn.TextWrapped = true
		btn.TextTruncate = Enum.TextTruncate.None
		btn.TextXAlignment = Enum.TextXAlignment.Center
		btn.TextYAlignment = Enum.TextYAlignment.Center
		btn.AutoLocalize = false
		btn.Text = ""
		btn.Active = true
		btn.ClipsDescendants = true
		btn.ZIndex = 6
		btn.Parent = hotbar
		HudHelpers.corner(btn, 8)
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = HudTheme.Accent
		stroke.Thickness = 1
		stroke.Parent = btn
		local caption = Instance.new("TextLabel")
		caption.Name = "Caption"
		caption.BackgroundTransparency = 1
		caption.Position = UDim2.fromOffset(4, 2)
		caption.Size = UDim2.new(1, -28, 1, -4)
		caption.Font = HudTheme.FontTitle
		caption.TextSize = 13
		caption.TextColor3 = Color3.fromRGB(255, 255, 255)
		caption.TextXAlignment = Enum.TextXAlignment.Center
		caption.TextYAlignment = Enum.TextYAlignment.Center
		caption.TextWrapped = true
		caption.TextTruncate = Enum.TextTruncate.None
		caption.AutoLocalize = false
		caption.ZIndex = 6
		caption.Parent = btn
		local badge = Instance.new("TextLabel")
		badge.Name = "Badge"
		badge.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
		badge.BackgroundTransparency = 0.05
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -4, 0, 3)
		badge.Size = UDim2.fromOffset(18, 16)
		badge.Font = HudTheme.FontTitle
		badge.TextSize = 11
		badge.TextColor3 = Color3.fromRGB(255, 220, 160)
		badge.TextXAlignment = Enum.TextXAlignment.Center
		badge.TextYAlignment = Enum.TextYAlignment.Center
		badge.AutoLocalize = false
		badge.ZIndex = 7
		badge.Parent = btn
		HudHelpers.corner(badge, 4)
		local badgePad = Instance.new("UIPadding")
		badgePad.PaddingLeft = UDim.new(0, 2)
		badgePad.PaddingRight = UDim.new(0, 2)
		badgePad.Parent = badge
		local glyph = Instance.new("ImageLabel")
		glyph.Name = "Glyph"
		glyph.BackgroundTransparency = 1
		glyph.AnchorPoint = Vector2.new(1, 0)
		glyph.Position = UDim2.new(1, -4, 0, 3)
		glyph.Size = UDim2.fromOffset(16, 16)
		glyph.ScaleType = Enum.ScaleType.Fit
		glyph.Visible = false
		glyph.ZIndex = 7
		glyph.Parent = btn
		return btn
	end
	-- Hotbar caption texts (full, then short) for LabelFit; refit on layout.
	local hotCandidates: { [TextLabel]: { string } } = {}
	local function fitHot(caption: TextLabel)
		local list = hotCandidates[caption]
		if list then
			LabelFit.fit(caption, list, 13, 9)
		end
	end
	local gunSlot = hotSlot("GunSlot")
	local knifeSlot = hotSlot("KnifeSlot")
	local reloadSlot = hotSlot("ReloadSlot")
	gunSlot.Activated:Connect(function()
		DefenseHud.press("equipGun")
	end)
	knifeSlot.Activated:Connect(function()
		DefenseHud.press("equipMelee")
	end)
	reloadSlot.Activated:Connect(function()
		DefenseHud.press("reload")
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
	railRoles.Activated:Connect(function()
		showDrawer("roles")
	end)
	railShop.Activated:Connect(function()
		showDrawer("shop")
	end)

	function MatchChrome.open(name: string)
		showDrawer(name)
	end

	local function adopt(inst: Instance?, order: number, host: Instance)
		if not inst or not inst:IsA("GuiObject") then
			return
		end
		inst.Parent = host
		fitButton(inst, order)
	end

	local function header(name: string, text: string, order: number)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.LayoutOrder = order
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, -16, 0, 32)
		label.Font = HudTheme.FontTitle
		label.TextSize = 16
		label.TextWrapped = true
		label.TextTruncate = Enum.TextTruncate.None
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.TextColor3 = Color3.fromRGB(255, 220, 160)
		label.Text = text
		label.ClipsDescendants = true
		label.AutoLocalize = false
		label.ZIndex = 9
		label.Parent = roleBody
		return label
	end

	local function dress(btn: GuiButton)
		btn.AutomaticSize = Enum.AutomaticSize.None
		btn.Size = UDim2.new(1, -8, 0, 44)
		btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = HudTheme.FontTitle
		btn.TextSize = 15
		btn.TextScaled = false
		btn.TextWrapped = true
		btn.TextTruncate = Enum.TextTruncate.None
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextYAlignment = Enum.TextYAlignment.Center
		btn.TextStrokeTransparency = 1
		btn.ClipsDescendants = true
		btn.AutoLocalize = false
		btn.Active = true
		local old = btn:FindFirstChildOfClass("UIStroke")
		if old then
			old:Destroy()
		end
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = HudTheme.Accent
		stroke.Thickness = 1
		stroke.Parent = btn
		local cap = btn:FindFirstChildOfClass("UITextSizeConstraint")
		if cap then
			cap:Destroy()
		end
		pad(btn, 8)
	end

	header("HeaderRole", "Função", 1)
	local perk = Instance.new("TextLabel")
	perk.Name = "PerkLine"
	perk.LayoutOrder = 6
	perk.BackgroundTransparency = 1
	perk.Size = UDim2.new(1, -16, 0, 40)
	perk.Font = HudTheme.FontBody
	perk.TextSize = 15
	perk.TextWrapped = true
	perk.TextTruncate = Enum.TextTruncate.None
	perk.TextXAlignment = Enum.TextXAlignment.Left
	perk.TextYAlignment = Enum.TextYAlignment.Center
	perk.TextColor3 = Color3.fromRGB(230, 230, 230)
	perk.ClipsDescendants = true
	perk.Text = ""
	perk.AutoLocalize = false
	perk.Parent = roleBody
	header("HeaderExtra", "Partida & Extras", 10)

	local nights = gui:FindFirstChild("NightChoices")
	if nights then
		local orders = {
			RoleBuilder = 2,
			RoleMedic = 3,
			RoleShooter = 4,
			KnifeNight = 11,
			BearHat = 12,
			Photo = 13,
			Invite = 14,
		}
		for _, child in nights:GetChildren() do
			if child:IsA("GuiButton") then
				adopt(child, orders[child.Name] or 19, roleBody)
				dress(child)
			end
		end
		if nights:IsA("GuiObject") then
			nights.Visible = false
		end
	end
	local hint = gui:FindFirstChild("FriendJoin")
	if hint and hint:IsA("GuiObject") then
		hint.Visible = false
	end

	local week = gui:FindFirstChild("WeekDock")
	if week and week:IsA("GuiObject") then
		week.Parent = roleBody
		week.LayoutOrder = 15
		week.Visible = true
		week.Position = UDim2.fromOffset(0, 0)
		week.Size = UDim2.new(1, -8, 0, 0)
		week.AutomaticSize = Enum.AutomaticSize.Y
		week.BackgroundTransparency = 1
		week.Active = true
	end

	local sound = gui:FindFirstChild("Sound")
	if sound and sound:IsA("GuiButton") then
		adopt(sound, 16, roleBody)
		dress(sound)
	end
	local teleport = gui:FindFirstChild("TeleportBar")
	if teleport then
		local orders = { school = 17, gunshop = 18, yard = 19, church = 20 }
		for _, child in teleport:GetChildren() do
			if child:IsA("GuiButton") then
				adopt(child, orders[child.Name] or 21, roleBody)
				dress(child)
			end
		end
		if teleport:IsA("GuiObject") then
			teleport.Visible = false
		end
	end

	for _, name in { "Actions", "Hands", "Signals", "Reload" } do
		local inst = gui:FindFirstChild(name)
		if inst and inst:IsA("GuiObject") then
			inst.Visible = false
		end
	end
	local readyBtn = gui:FindFirstChild("Ready", true)
	if readyBtn and readyBtn:IsA("GuiObject") then
		readyBtn.Parent = gui
		readyBtn.Visible = false
		readyBtn.ZIndex = 10
	end
	local holdSkip = gui:FindFirstChild("HoldSkip")
	if holdSkip and holdSkip:IsA("GuiObject") then
		holdSkip.Visible = false
		holdSkip.ZIndex = 10
		holdSkip.Active = true
	end

	local bar = gui:FindFirstChild("BuildBar")
	if bar and bar:IsA("ScrollingFrame") then
		-- Fill the drawer. A fixed 360px frame clips the sixth piece
		-- (six 58px rows plus padding need about 400px).
		bar.Parent = buildBody
		bar.AnchorPoint = Vector2.new(0, 0)
		bar.Position = UDim2.fromOffset(0, 28)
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
		shopPanel.ZIndex = 14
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

	local pillGui = Instance.new("ScreenGui")
	pillGui.Name = "WavePill"
	pillGui.ResetOnSpawn = false
	pillGui.IgnoreGuiInset = true
	pillGui.ScreenInsets = Enum.ScreenInsets.None
	pillGui.DisplayOrder = 6
	pillGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	pillGui.Parent = player:WaitForChild("PlayerGui")
	local waveLine = gui:FindFirstChild("WaveLine")
	if waveLine and waveLine:IsA("TextLabel") then
		waveLine.Parent = pillGui
		waveLine.AnchorPoint = Vector2.new(0.5, 0.5)
		waveLine.TextScaled = false
		waveLine.TextSize = 14
		waveLine.TextWrapped = false
		waveLine.TextTruncate = Enum.TextTruncate.None
		waveLine.BackgroundTransparency = 0.15
		waveLine.ZIndex = 6
		waveLine.TextSize = 13
	end
	local trophyTrack = Instance.new("Frame")
	trophyTrack.Name = "TrophyPillTrack"
	trophyTrack.AnchorPoint = Vector2.new(0.5, 0)
	trophyTrack.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	trophyTrack.BackgroundTransparency = 0.15
	trophyTrack.BorderSizePixel = 0
	trophyTrack.ZIndex = 6
	trophyTrack.Parent = pillGui
	local trophyTrackCorner = Instance.new("UICorner")
	trophyTrackCorner.CornerRadius = UDim.new(1, 0)
	trophyTrackCorner.Parent = trophyTrack
	local trophyPillFill = Instance.new("Frame")
	trophyPillFill.Name = "TrophyPillFill"
	trophyPillFill.Size = UDim2.fromScale(1, 1)
	trophyPillFill.BackgroundColor3 = Color3.fromRGB(196, 30, 58)
	trophyPillFill.BorderSizePixel = 0
	trophyPillFill.ZIndex = 7
	trophyPillFill.Parent = trophyTrack
	local trophyFillCorner = Instance.new("UICorner")
	trophyFillCorner.CornerRadius = UDim.new(1, 0)
	trophyFillCorner.Parent = trophyPillFill

	local stock = Instance.new("TextLabel")
	stock.Name = "BuildStock"
	stock.BackgroundTransparency = 1
	stock.Size = UDim2.new(1, -20, 0, 36)
	stock.Position = UDim2.fromOffset(10, 40)
	stock.Font = HudTheme.FontBody
	stock.TextSize = 13
	stock.TextWrapped = true
	stock.TextYAlignment = Enum.TextYAlignment.Center
	local stockPad = Instance.new("UIPadding")
	stockPad.PaddingLeft = UDim.new(0, 4)
	stockPad.PaddingRight = UDim.new(0, 4)
	stockPad.Parent = stock
	stock.TextScaled = false
	stock.TextXAlignment = Enum.TextXAlignment.Left
	stock.TextColor3 = Color3.fromRGB(255, 220, 160)
	stock.AutoLocalize = false
	stock.ZIndex = 9
	stock.Parent = edge
	stock.Visible = false

	local badgeHosts: { { host: Instance, key: Enum.KeyCode, pad: Enum.KeyCode } } = {
		{ host = railBuild, key = Enum.KeyCode.B, pad = Enum.KeyCode.ButtonY },
		{ host = railShop, key = Enum.KeyCode.G, pad = Enum.KeyCode.DPadDown },
		{ host = railRoles, key = Enum.KeyCode.F, pad = Enum.KeyCode.DPadLeft },
		{ host = pauseBtn, key = Enum.KeyCode.P, pad = Enum.KeyCode.DPadUp },
		{ host = gunSlot, key = Enum.KeyCode.One, pad = Enum.KeyCode.ButtonL1 },
		{ host = knifeSlot, key = Enum.KeyCode.Two, pad = Enum.KeyCode.ButtonR1 },
		{ host = reloadSlot, key = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonX },
	}

	local function refreshBadges()
		local input = UserInputService.PreferredInput
		for _, spec in badgeHosts do
			local badge = spec.host:FindFirstChild("Badge")
			local glyph = spec.host:FindFirstChild("Glyph")
			local hintOn = false
			if input == Enum.PreferredInput.Touch then
				if badge and badge:IsA("GuiObject") then
					badge.Visible = false
				end
				if glyph and glyph:IsA("GuiObject") then
					glyph.Visible = false
				end
			elseif input == Enum.PreferredInput.Gamepad then
				local image = UserInputService:GetImageForKeyCode(spec.pad)
				if glyph and glyph:IsA("ImageLabel") and image ~= "" then
					glyph.Image = image
					glyph.Visible = true
					hintOn = true
					if badge and badge:IsA("GuiObject") then
						badge.Visible = false
					end
				elseif badge and badge:IsA("TextLabel") then
					badge.Text = UserInputService:GetStringForKeyCode(spec.pad)
					badge.Visible = badge.Text ~= ""
					hintOn = badge.Visible
					if glyph and glyph:IsA("GuiObject") then
						glyph.Visible = false
					end
				end
			else
				if badge and badge:IsA("TextLabel") then
					badge.Text = UserInputService:GetStringForKeyCode(spec.key)
					badge.Visible = true
					hintOn = true
				end
				if glyph and glyph:IsA("GuiObject") then
					glyph.Visible = false
				end
			end
			local caption = spec.host:FindFirstChild("Caption")
			if caption and caption:IsA("GuiObject") then
				local gutter = if hintOn then 28 else 8
				local tall = if spec.host.Parent == hotbar then -4 else 0
				caption.Size = UDim2.new(1, -(6 + gutter), 1, tall)
			end
		end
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

	-- Short campaign screens: where the hold button and the prompt chip go
	-- (HudSlots.topSlot), or nil when the normal layout applies.
	local function campaignNow(): boolean
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		return state ~= nil and state:GetAttribute("Mode") == "campanha"
	end
	local function topSlotNow(): HudSlots.TopSlot?
		if not campaignNow() or gui.AbsoluteSize.Y >= 430 then
			return nil
		end
		local hold = gui:FindFirstChild("HoldSkip")
		local chip = gui:FindFirstChild("PromptChip")
		local holdOn = hold ~= nil and hold:IsA("GuiObject") and hold.Visible
		local chipOn = chip ~= nil and chip:IsA("GuiObject") and chip:GetAttribute("Want") == true
		-- B16: with the door prompt shown, the hold is the same step twice.
		if chipOn and chip and chip:GetAttribute("PromptDoor") == true then
			holdOn = false
		end
		if not holdOn and not chipOn then
			return nil
		end
		local inset = GuiService.TopbarInset
		local band = {
			x = inset.Min.X,
			y = inset.Min.Y,
			w = inset.Max.X - inset.Min.X,
			h = inset.Max.Y - inset.Min.Y,
		}
		return HudSlots.topSlot(
			gui.AbsoluteSize.X,
			gui.AbsoluteSize.Y,
			band,
			gui.AbsolutePosition.Y + GuiService:GetGuiInset().Y,
			holdOn,
			chipOn
		)
	end

	-- Cycle 4 finding 6: big-screen campaign text scale (boxes come scaled
	-- from Slots.place). Runs after every place() and once a second.
	local function applyTextScale()
		local k = Slots.scale(gui).k
		-- Cycle 6 B14: text floor (2.2 % of the height on big screens, 12 px
		-- on tablets), campaign only.
		local floor = if campaignNow()
			then HudSlots.textFloor(
				gui.AbsoluteSize.Y,
				k,
				UserInputService.PreferredInput == Enum.PreferredInput.Touch
			)
			else 0
		if k == 1 and floor == 0 and gui:GetAttribute("HudScaleK") == nil then
			return
		end
		local pg = player:FindFirstChild("PlayerGui")
		TextScale.apply(gui, k, floor)
		for _, name in { "CampanhaHud", "WavePill" } do
			local other = pg and pg:FindFirstChild(name)
			if other then
				TextScale.apply(other, k, floor)
			end
		end
		if k == 1 and floor == 0 then
			gui:SetAttribute("HudScaleK", nil)
		end
	end
	do
		local acc = 0
		game:GetService("RunService").Heartbeat:Connect(function(dt)
			acc += dt
			if acc >= 1 then
				acc = 0
				applyTextScale()
			end
		end)
	end

	local function placePill()
		if not waveLine or not waveLine:IsA("TextLabel") then
			return
		end
		local camera = workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else gui.AbsoluteSize
		local inset = GuiService.TopbarInset
		local bandTop = inset.Min.Y
		local bandBottom = inset.Max.Y
		local midY = if bandBottom > bandTop then (bandTop + bandBottom) / 2 else 18
		local left = inset.Min.X
		local right = inset.Max.X
		if right - left < 80 then
			left = 8
			right = math.max(left + 80, view.X - 8)
		end
		local width = math.min(460, math.max(80, right - left - 16))
		local center =
			math.clamp(view.X / 2, left + width / 2, math.max(left + width / 2, right - width / 2))
		local pillK = Slots.scale(gui).k
		waveLine.Position = UDim2.fromOffset(center, midY)
		waveLine.Size = UDim2.fromOffset(width, math.floor(28 * pillK))
		waveLine.Visible = modalKind() == nil
		-- Short campaign screens: the hold / prompt chip use this band while
		-- they are available, in place of the objective pill.
		local top = topSlotNow()
		if top and top.inBand then
			waveLine.Visible = false
		end
		local track = pillGui:FindFirstChild("TrophyPillTrack")
		if track and track:IsA("GuiObject") then
			track.Position = UDim2.fromOffset(center, midY + 16)
			track.Size = UDim2.fromOffset(width, 4)
			track.Visible = waveLine.Visible
		end
	end

	local function place()
		local w = gui.AbsoluteSize.X
		local h = gui.AbsoluteSize.Y
		if w < 50 or h < 50 then
			return
		end
		local slots = Slots.place(gui)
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
		apply("tool", gui:FindFirstChild("ToolNow"))
		apply("toast", gui:FindFirstChild("Toast"))
		apply("pause", pauseBtn)
		apply("build", railBuild)
		apply("roles", railRoles)
		apply("shop", railShop)
		local hot = slots.hotbar
		if hot and hot.w > 0 then
			hotbar.Position = UDim2.fromOffset(hot.x, hot.y)
			hotbar.Size = UDim2.fromOffset(hot.w, hot.h)
			local gap = 6
			local each = math.floor((hot.w - gap * 2) / 3)
			for index, btn in { gunSlot, knifeSlot, reloadSlot } do
				btn.Position = UDim2.fromOffset((index - 1) * (each + gap), 0)
				btn.Size = UDim2.fromOffset(each, hot.h)
			end
		else
			hotbar.Visible = false
		end
		placePill()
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
		-- Cycle 6 B1: campaign toasts fit their pill (shrink, then two lines).
		for _, name in { "Toast", "Fallen", "KingLine" } do
			local label = gui:FindFirstChild(name)
			if label and label:IsA("TextLabel") then
				local slot = if slots.toast.h > 0 then slots.toast else slots.trophy
				if campaignNow() and slot.w > 0 then
					ToastFit.attach(label, slot)
				else
					ToastFit.detach(label)
				end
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
		local innerW = math.max(80, drawer.w - 28)
		for _, name in { "HeaderRole", "HeaderExtra" } do
			local label = roleBody:FindFirstChild(name)
			if label and label:IsA("TextLabel") then
				label.Size = UDim2.fromOffset(innerW, 32)
			end
		end
		local perkLine = roleBody:FindFirstChild("PerkLine")
		if perkLine and perkLine:IsA("TextLabel") then
			perkLine.Size = UDim2.fromOffset(innerW, 40)
		end
		for _, child in roleBody:GetChildren() do
			if child:IsA("GuiButton") then
				child.Size = UDim2.fromOffset(innerW, 44)
				child.ClipsDescendants = true
			end
		end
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
			local stockH = if drawer.w < 250 then 44 else 36
			local bodyH = math.max(48, drawer.h - 54 - stockH)
			local bodyW = math.max(40, drawer.w - 16)
			buildBody.Position = UDim2.fromOffset(0, 50 + stockH)
			buildBody.Size = UDim2.new(1, 0, 1, -(50 + stockH))
			buildBar.Position = UDim2.fromOffset(0, 0)
			buildBar.Size = UDim2.fromOffset(bodyW, bodyH)
			buildBar.CanvasSize = UDim2.fromOffset(0, math.max(contentH, bodyH))
			local stock = edge:FindFirstChild("BuildStock")
			if stock and stock:IsA("TextLabel") then
				stock.Position = UDim2.fromOffset(10, 48)
				stock.Size = UDim2.fromOffset(math.max(40, drawer.w - 20), stockH - 4)
				stock.TextWrapped = true
				stock.TextSize = 13
			end
		end
		local shop = gui:FindFirstChild("ShopDrawer")
		if shop and shop:IsA("GuiObject") then
			shop.AnchorPoint = Vector2.new(0, 0)
			shop.Position = UDim2.fromOffset(drawer.x, drawer.y)
			shop.Size = UDim2.fromOffset(math.min(260, drawer.w), drawer.h)
			shop.Active = true
			shop.ClipsDescendants = true
			local list = shop:FindFirstChild("List")
			if list and list:IsA("ScrollingFrame") then
				list.Position = UDim2.fromOffset(8, 82)
				-- Leave a clear strip under the last visible row so Cartuchos is not sliced.
				list.Size = UDim2.new(1, -16, 1, -98)
				list.ClipsDescendants = true
				list.ScrollBarThickness = 6
				local inset = list:FindFirstChildOfClass("UIPadding")
				if not inset then
					inset = Instance.new("UIPadding")
					inset.Parent = list
				end
				inset.PaddingBottom = UDim.new(0, 12)
				inset.PaddingRight = UDim.new(0, 4)
			end
		end
		local cardW = math.min(360, w - 48)
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local campaign = state ~= nil and state:GetAttribute("Mode") == "campanha"
		-- The campaign Vitória card carries five stat lines.
		local cardH = if campaign then 150 else 120
		local summary = gui:FindFirstChild("Summary")
		if summary and summary:IsA("GuiObject") then
			summary.AnchorPoint = Vector2.new(0.5, 0.5)
			summary.Position = UDim2.fromScale(0.5, 0.42)
			summary.Size = UDim2.fromOffset(cardW, cardH)
			summary.ZIndex = 20
		end
		pauseCard.Position = UDim2.fromScale(0.5, 0.46)
		pauseCard.Size = UDim2.fromOffset(cardW, 140)
		if retry and retry:IsA("GuiObject") then
			retry.AnchorPoint = Vector2.new(0.5, 0)
			retry.Position = UDim2.new(0.5, 0, 0.42, cardH / 2 + 12)
		end
		gui:SetAttribute("CardBottom", cardH / 2 + 12)
		do
			local odds = gui:FindFirstChild("CrateOdds")
			if odds and odds:IsA("TextLabel") then
				local crate = Workspace:FindFirstChild("MysteryCrateSchool", true)
				local box = crate and crate:FindFirstChild("Crate")
				local board = box and box:FindFirstChild("Odds")
				local read = board and board:FindFirstChild("Read")
				local root = player.Character
					and player.Character:FindFirstChild("HumanoidRootPart")
				local near = false
				if
					box
					and box:IsA("BasePart")
					and root
					and root:IsA("BasePart")
					and (root.Position - box.Position).Magnitude <= 28
				then
					near = true
				end
				local short = gui.AbsoluteSize.Y < 430
				local show = near and short and not campaignNow() and openName == nil and not paused
				odds.Visible = show
				if board and board:IsA("BillboardGui") then
					board.Enabled = not (short and near)
				end
				if show and read and read:IsA("TextLabel") then
					odds.Text = read.Text
					local left = drawer.x
					local top = drawer.y
					local width = math.min(220, math.max(140, drawer.w))
					odds.Position = UDim2.fromOffset(left, top)
					odds.Size = UDim2.fromOffset(width, 108)
				end
			end
		end
		do
			-- Atirar (and Girar while building) sit beside Roblox's live JumpButton,
			-- never on it: TouchFit keeps >= 12 px from Pular and clear of the rail.
			-- AbsolutePosition is one shared space for both ScreenGuis, so the
			-- TouchGui insets are converted by subtracting this HUD's own origin.
			local fire = gui:FindFirstChild("FireButton")
			local rotate = gui:FindFirstChild("RotateButton")
			local guiX = gui.AbsolutePosition.X
			local guiY = gui.AbsolutePosition.Y
			local guiRight = guiX + gui.AbsoluteSize.X
			local guiBottom = guiY + gui.AbsoluteSize.Y
			local canvas = { x = guiX, y = guiY, w = gui.AbsoluteSize.X, h = gui.AbsoluteSize.Y }
			local railBoxes = {}
			local railBottom = guiY
			local railLeft = guiRight
			for _, name in { "build", "shop", "roles", "pause" } do
				local slot = slots[name]
				if slot and slot.w > 0 then
					local b = { x = guiX + slot.x, y = guiY + slot.y, w = slot.w, h = slot.h }
					table.insert(railBoxes, b)
					railBottom = math.max(railBottom, b.y + b.h)
					railLeft = math.min(railLeft, b.x)
				end
			end
			local playerGui = player:FindFirstChild("PlayerGui")
			local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
			local jump = touchGui and touchGui:FindFirstChild("JumpButton", true)
			local jumpBox: TouchFit.Box? = nil
			if jump and jump:IsA("GuiObject") and jump.Visible and jump.AbsoluteSize.X > 20 then
				jumpBox = {
					x = jump.AbsolutePosition.X,
					y = jump.AbsolutePosition.Y,
					w = jump.AbsoluteSize.X,
					h = jump.AbsoluteSize.Y,
				}
			end
			-- Cycle 2 UI audit: on short phones the first spot dipped into the
			-- centre band, so the band is an area to avoid too.
			local avoidBoxes = table.clone(railBoxes)
			table.insert(avoidBoxes, TouchFit.centerBand(canvas))
			local fireBox = TouchFit.fire(canvas, { w = 112, h = 48 }, jumpBox, avoidBoxes)
			for _, btn in { fire, rotate } do
				if btn and btn:IsA("GuiObject") then
					btn.AnchorPoint = Vector2.new(0, 0)
					btn.Position = UDim2.fromOffset(fireBox.x - guiX, fireBox.y - guiY)
					btn.Size = UDim2.fromOffset(fireBox.w, fireBox.h)
				end
			end
			local fireShown = fire ~= nil and fire:IsA("GuiObject") and fire.Visible
			local hotSlot = slots.hotbar
			if hotSlot and hotSlot.w > 0 and hotbar.Visible then
				local leftLimit = guiX + 8
				local stick = touchGui and touchGui:FindFirstChild("ThumbstickStart", true)
				if
					stick
					and stick:IsA("GuiObject")
					and stick.Visible
					and stick.AbsoluteSize.X > 10
				then
					leftLimit =
						math.max(leftLimit, stick.AbsolutePosition.X + stick.AbsoluteSize.X + 12)
				end
				local top = guiY + hotSlot.y
				local height = hotSlot.h
				local rightLimit = TouchFit.hotbarRight(
					guiRight,
					top,
					top + height,
					if fireShown then fireBox else nil,
					jumpBox
				)
				if top < railBottom and rightLimit > railLeft then
					top = railBottom + 8
				end
				if top + height > guiBottom - 4 then
					top = math.max(railBottom + 8, guiBottom - 4 - height)
				end
				local left = math.max(guiX + hotSlot.x, leftLimit)
				local width = math.min(hotSlot.w, rightLimit - left)
				if width >= 96 then
					hotbar.Position = UDim2.fromOffset(left - guiX, top - guiY)
					hotbar.Size = UDim2.fromOffset(width, height)
					local gap = 6
					local each = math.floor((width - gap * 2) / 3)
					for index, btn in { gunSlot, knifeSlot, reloadSlot } do
						btn.Position = UDim2.fromOffset((index - 1) * (each + gap), 0)
						btn.Size = UDim2.fromOffset(each, height)
					end
				end
			end
		end
		local match = gui:FindFirstChild("Match")
		if match and match:IsA("GuiObject") then
			match.Visible = false
		end
		local hold = gui:FindFirstChild("HoldSkip")
		local ready = gui:FindFirstChild("Ready")
		if hold and hold:IsA("GuiObject") then
			dropConstraint(hold)
			local guiX = gui.AbsolutePosition.X
			local guiY = gui.AbsolutePosition.Y
			-- Touch target: 44 px on short screens, 48 elsewhere (cycle 2, defect 5).
			local hudK = Slots.scale(gui).k
			local skipH = math.floor((if gui.AbsoluteSize.Y < 430 then 44 else 48) * hudK)
			local skipW = math.min(math.floor(220 * hudK), math.max(140, hotbar.AbsoluteSize.X))
			local localX = hotbar.AbsolutePosition.X - guiX
			-- Top of everything drawn by the hotbar (slot badges can stick out),
			-- then a 12 px gap so the hold button never touches it.
			local hotTop = hotbar.AbsolutePosition.Y
			for _, d in hotbar:GetDescendants() do
				if d:IsA("GuiObject") and d.Visible then
					hotTop = math.min(hotTop, d.AbsolutePosition.Y)
				end
			end
			local localY = hotTop - guiY - skipH - 12
			local coop = ready ~= nil and ready:IsA("GuiObject") and #Players:GetPlayers() > 1
			if coop then
				skipW = math.min(160, math.max(120, hotbar.AbsoluteSize.X - 108))
			end
			-- Phone: park the hold above the hotbar, left of the sightline and Atirar.
			local phone = gui.AbsoluteSize.Y < 430
				or UserInputService.PreferredInput == Enum.PreferredInput.Touch
			local skipX = if phone
				then localX
				else localX + math.max(
					0,
					(hotbar.AbsoluteSize.X - skipW - (if coop then 112 else 0)) / 2
				)
			hold.AnchorPoint = Vector2.new(0, 0)
			local readySide = 1
			local holdBox = {
				x = math.floor(skipX),
				y = math.max(8, localY),
				w = skipW,
				h = skipH,
			}
			-- Cycle 7c item 1: campaign TV/big screens keep the hold out of
			-- the centre band (shrunk under it, else beside the hotbar).
			if campaignNow() then
				local floorPx = HudSlots.textFloor(
					gui.AbsoluteSize.Y,
					hudK,
					UserInputService.PreferredInput == Enum.PreferredInput.Touch
				)
				holdBox = HudSlots.holdClearBand(holdBox, {
					x = hotbar.AbsolutePosition.X - guiX,
					y = hotTop - guiY,
					w = hotbar.AbsoluteSize.X,
					h = hotbar.AbsolutePosition.Y + hotbar.AbsoluteSize.Y - hotTop,
				}, gui.AbsoluteSize.X, gui.AbsoluteSize.Y, math.max(
					44,
					math.ceil(floorPx * 1.6)
				))
				-- Beside the hotbar: "Pronto" goes on the outer side.
				if holdBox.x ~= math.floor(skipX) then
					readySide = if holdBox.x < hotbar.AbsolutePosition.X - guiX then -1 else 1
				end
				skipW = holdBox.w
				skipH = holdBox.h
				localY = holdBox.y
			end
			hold.Position = UDim2.fromOffset(holdBox.x, holdBox.y)
			hold.Size = UDim2.fromOffset(skipW, skipH)
			hold.ZIndex = 10
			-- Cycle 4 finding 1: on short campaign screens the hold and the
			-- prompt chip take the top objective slot instead (never the
			-- centre band, never over a control).
			local top = topSlotNow()
			if top then
				local hb = top.hold
				if hb.w > 0 then
					hold.Position = UDim2.fromOffset(hb.x, hb.y)
					hold.Size = UDim2.fromOffset(hb.w, hb.h)
				end
				if coop and ready and ready:IsA("GuiObject") and hb.w > 0 then
					-- "Pronto" goes beside the hold only when it fits in the slot.
					local readyX = hb.x + hb.w + 8
					local fits = top.chip.w == 0 and readyX + 104 <= gui.AbsoluteSize.X - 8
					ready.Position = UDim2.fromOffset(readyX, hb.y)
					ready.Size = UDim2.fromOffset(104, hb.h)
					ready.Visible = ready.Visible and fits
					coop = false
				end
			end
			if hold:IsA("TextButton") then
				-- Longer campaign lines ("Segure para pular a preparação (H)")
				-- shrink to fit two lines instead of clipping; never above 16.
				hold.TextScaled = true
				hold.TextWrapped = true
				local holdCap = hold:FindFirstChildOfClass("UITextSizeConstraint")
				if holdCap then
					holdCap.MinTextSize = 11
					holdCap.MaxTextSize = 16
				end
			end
			if coop and ready and ready:IsA("GuiObject") then
				ready.AnchorPoint = Vector2.new(0, 0)
				local readyX = if readySide < 0
					then hold.Position.X.Offset - 8 - 104
					else hold.Position.X.Offset + skipW + 8
				ready.Position = UDim2.fromOffset(readyX, math.max(8, localY))
				ready.Visible = ready.Visible and readyX >= 8
				ready.Size = UDim2.fromOffset(104, skipH)
				ready.ZIndex = 10
				if ready:IsA("TextButton") then
					ready.TextScaled = false
					ready.TextSize = 13
					ready.BackgroundColor3 = Color3.fromRGB(36, 120, 64)
					ready.TextColor3 = Color3.fromRGB(255, 255, 255)
				end
			end
		end
		-- Prompt / hold-progress chip (PromptChip, short campaign screens).
		local chip = gui:FindFirstChild("PromptChip")
		if chip and chip:IsA("GuiObject") then
			local top = topSlotNow()
			local cb = if top then top.chip else nil
			if cb and cb.w > 0 and chip:GetAttribute("Want") == true then
				chip.AnchorPoint = Vector2.new(0, 0)
				chip.Position = UDim2.fromOffset(cb.x, cb.y)
				chip.Size = UDim2.fromOffset(cb.w, cb.h)
				chip.Visible = true
			else
				chip.Visible = false
			end
		end
		placePill()
		refreshBadges()
		for caption in hotCandidates do
			fitHot(caption)
		end
		if railCompact then
			compactRail(true)
		end
		applyTextScale()
	end

	local function applyPaint()
		local locale = "pt"
		local function setCaption(btn: TextButton, text: string)
			local caption = btn:FindFirstChild("Caption")
			if caption and caption:IsA("TextLabel") then
				caption.Text = text
				if caption:GetAttribute("Full") ~= nil then
					caption:SetAttribute("Full", text)
				end
			end
		end
		setCaption(pauseBtn, i18n.t("Pause", locale))
		setCaption(railBuild, i18n.t("Build", locale))
		local roleNow = player:GetAttribute("Role")
		local roleKey = if roleNow == "Medic"
			then "RoleMedic"
			elseif roleNow == "Shooter" then "RoleShooter"
			elseif roleNow == "Builder" then "RoleBuilder"
			else nil
		setCaption(
			railRoles,
			if roleKey
				then i18n.f("RolesNow", locale, i18n.t(roleKey, locale))
				else i18n.t("RolesButton", locale)
		)
		local rolesCaption = railRoles:FindFirstChild("Caption")
		if rolesCaption and rolesCaption:IsA("TextLabel") then
			rolesCaption.TextWrapped = true
			rolesCaption.TextSize = 12
			rolesCaption.TextTruncate = Enum.TextTruncate.None
		end
		setCaption(railShop, i18n.t("Shop", locale))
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
			toolLabel.Visible = false
		end
		local gunId = player:GetAttribute("GunId")
		local gunName = if typeof(gunId) == "string" and gunId ~= ""
			then i18n.t(gunId, locale)
			else i18n.t("Pistol", locale)
		local mag = tonumber(
			player:GetAttribute(if gunId == "Pump" then "PumpMag" else "PistolMag")
		) or 0
		local reserve = tonumber(
			player:GetAttribute(if gunId == "Pump" then "PumpAmmo" else "PistolAmmo")
		) or 0
		-- Cycle 4 finding 4: hotbar captions never wrap inside a word; a
		-- short label (or a smaller size) is used on narrow slots.
		local function setCaption(btn: TextButton, text: string, short: string?)
			local caption = btn:FindFirstChild("Caption")
			if caption and caption:IsA("TextLabel") then
				hotCandidates[caption] = if short then { text, short } else { text }
				fitHot(caption)
				caption.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		end
		setCaption(gunSlot, string.format("%s\n%d / %d", gunName, mag, reserve))
		local meleeId = player:GetAttribute("MeleeId")
		setCaption(
			knifeSlot,
			if typeof(meleeId) == "string" and meleeId ~= ""
				then i18n.t(meleeId, locale)
				else i18n.t("Knife", locale)
		)
		local reloading = player:GetAttribute("Reloading") == true
		setCaption(
			reloadSlot,
			i18n.t(if reloading then "Reloading" else "Reload", locale),
			i18n.t(if reloading then "ReloadingShort" else "ReloadShort", locale)
		)
		local function mark(btn: TextButton, on: boolean)
			btn.BackgroundColor3 = if on then HudTheme.Accent else Color3.fromRGB(24, 24, 28)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			local caption = btn:FindFirstChild("Caption")
			if caption and caption:IsA("TextLabel") then
				caption.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		end
		local gunOn = id == "Pistol" or id == "Pump"
		local meleeOn = id == "Knife" or id == "Hammer" or id == "Bat"
		mark(gunSlot, gunOn)
		mark(knifeSlot, meleeOn)
		mark(reloadSlot, reloading)
		if gunId == "Pistol" or gunId == "Pump" then
			if mag + reserve <= 12 then
				gunSlot.BackgroundColor3 = if gunOn
					then Color3.fromRGB(168, 92, 28)
					else Color3.fromRGB(92, 56, 20)
			end
		end
		local stock = edge:FindFirstChild("BuildStock")
		if stock and stock:IsA("TextLabel") then
			stock.Text = string.format(
				"%s %d · %s %d\n%s %d · %s %d",
				i18n.t("Wood", locale),
				tonumber(player:GetAttribute("Wood")) or 0,
				i18n.t("Stone", locale),
				tonumber(player:GetAttribute("Stone")) or 0,
				i18n.t("Metal", locale),
				tonumber(player:GetAttribute("Metal")) or 0,
				i18n.t("Trap", locale),
				tonumber(player:GetAttribute("Trap")) or 0
			)
			stock.TextWrapped = true
			stock.TextXAlignment = Enum.TextXAlignment.Left
		end
		local role = player:GetAttribute("Role")
		local perkKey = if role == "Medic"
			then "PerkMedic"
			elseif role == "Shooter" then "PerkShooter"
			elseif role == "Builder" then "PerkBuilder"
			else "RolePick"
		perk.Text = i18n.t(perkKey, locale)
		for _, spec in
			{ { "Builder", "RoleBuilder" }, { "Medic", "RoleMedic" }, { "Shooter", "RoleShooter" } }
		do
			local btn = roleBody:FindFirstChild(spec[2])
			if btn and btn:IsA("GuiButton") then
				local on = role == spec[1]
				btn.BackgroundColor3 = if on then HudTheme.Accent else Color3.fromRGB(24, 24, 28)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		end

		local drawerTitle = "Construção"
		if openName == "roles" then
			drawerTitle = "Funções"
		end
		title.Text = drawerTitle
		local drawerOn = playing and openName ~= nil and openName ~= "shop"
		edge.Visible = drawerOn
		buildBody.Visible = drawerOn and openName == "build"
		local stockLabel = edge:FindFirstChild("BuildStock")
		if stockLabel and stockLabel:IsA("GuiObject") then
			stockLabel.Visible = buildBody.Visible
		end
		roleBody.Visible = drawerOn and openName == "roles"
		verbBody.Visible = drawerOn and openName == "verbs"
		weekBody.Visible = drawerOn and openName == "week"
		local buildBar = buildBody:FindFirstChild("BuildBar")
		if buildBar and buildBar:IsA("GuiObject") then
			buildBar.Visible = buildBody.Visible
		end

		for _, child in gui:GetChildren() do
			if
				child:IsA("GuiObject")
				and not SHOW_WHILE_PLAYING[child.Name]
				and not OWN_VISIBILITY[child.Name]
				and child ~= edge
			then
				child.Visible = false
			end
		end
		for name in SHOW_WHILE_PLAYING do
			local inst = gui:FindFirstChild(name)
			if
				inst
				and inst:IsA("GuiObject")
				and name ~= "TrophyPulse"
				and name ~= "FireButton"
				and name ~= "RotateButton"
				and name ~= "MoveStick"
				and name ~= "ToolNow"
			then
				inst.Visible = playing
			end
		end
		local shop = gui:FindFirstChild("ShopDrawer")
		if shop and shop:IsA("GuiObject") then
			shop.Visible = playing and openName == "shop"
		end
		edge.Visible = drawerOn
		-- Cycle 4 finding 5: in the campaign the rail shows only what can be
		-- used now (Pausa during traversal), compact on short screens.
		gui:SetAttribute("OpenDrawer", openName or "")
		local railOpts = Slots.rail(gui.AbsoluteSize.Y)
		if railOpts then
			railBuild.Visible = playing and railOpts.show.build == true
			railShop.Visible = playing and railOpts.show.shop == true
			railRoles.Visible = playing and railOpts.show.roles == true
		end
		compactRail(railOpts ~= nil and railOpts.compactW ~= nil)

		-- Campaign: Campaign/EndCard owns the end card (cycle 4 item 11).
		local campaignEnd = campaignNow()
		local summary = gui:FindFirstChild("Summary")
		if summary and summary:IsA("GuiObject") then
			summary.Visible = (mode == "lost" or mode == "clear") and not campaignEnd
		end
		pauseCard.Visible = mode == "pause"
		if retry and retry:IsA("GuiObject") then
			retry.Visible = (mode == "lost" or mode == "clear") and not campaignEnd
		end
		local interval = phaseOf() == "build" or phaseOf() == "break"
		local hold = gui:FindFirstChild("HoldSkip")
		if hold and hold:IsA("GuiObject") then
			-- B16: on short campaign screens the door prompt chip replaces the
			-- hold ("Abrir a porta" and "Segure para começar" are one step).
			local chipNow = gui:FindFirstChild("PromptChip")
			local doorChip = chipNow ~= nil
				and campaignNow()
				and gui.AbsoluteSize.Y < 430
				and chipNow:GetAttribute("Want") == true
				and chipNow:GetAttribute("PromptDoor") == true
			hold.Visible = playing and interval and not doorChip and openName == nil
		end
		local ready = gui:FindFirstChild("Ready")
		if ready and ready:IsA("GuiObject") then
			ready.Visible = playing and interval and #Players:GetPlayers() > 1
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
			friendHint.Visible = false
		end
		if openName == nil and lastOpen ~= nil then
			releaseFocus()
		end
		lastOpen = openName
		local menuOpen = openName ~= nil or paused or modalKind() ~= nil
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			GuiService.TouchControlsEnabled = playing and not menuOpen
		else
			GuiService.TouchControlsEnabled = true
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
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placePill)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		refreshBadges()
		place()
	end)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(placePill)
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		local nextCamera = workspace.CurrentCamera
		if nextCamera then
			nextCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placePill)
			placePill()
		end
	end)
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
	gui.ChildAdded:Connect(function(child)
		if child.Name == "FireButton" or child.Name == "RotateButton" then
			task.defer(paint)
		end
	end)
	-- Re-fit Atirar whenever Roblox's jump button appears, moves or resizes.
	local jumpConns: { RBXScriptConnection } = {}
	local function watchJump()
		for _, conn in jumpConns do
			conn:Disconnect()
		end
		table.clear(jumpConns)
		local pg = player:FindFirstChild("PlayerGui")
		local tg = pg and pg:FindFirstChild("TouchGui")
		if not tg then
			return
		end
		table.insert(
			jumpConns,
			tg.DescendantAdded:Connect(function(d)
				if d.Name == "JumpButton" then
					task.defer(watchJump)
					task.defer(place)
				end
			end)
		)
		local jumpBtn = tg:FindFirstChild("JumpButton", true)
		if jumpBtn and jumpBtn:IsA("GuiObject") then
			for _, prop in { "AbsolutePosition", "AbsoluteSize", "Visible" } do
				table.insert(
					jumpConns,
					jumpBtn:GetPropertyChangedSignal(prop):Connect(function()
						task.defer(place)
					end)
				)
			end
		end
	end
	local playerGui = player:FindFirstChild("PlayerGui")
	if playerGui then
		playerGui.ChildAdded:Connect(function(child)
			if child.Name == "TouchGui" then
				task.defer(watchJump)
				task.defer(paint)
			end
		end)
	end
	watchJump()
	player.CharacterAdded:Connect(function(character)
		character.ChildAdded:Connect(paint)
		character.ChildRemoved:Connect(paint)
		task.defer(paint)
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
	do
		local oddsAcc = 0
		game:GetService("RunService").Heartbeat:Connect(function(dt)
			oddsAcc += dt
			if oddsAcc >= 0.25 then
				oddsAcc = 0
				place()
			end
		end)
	end
	task.defer(paint)
end

return MatchChrome
