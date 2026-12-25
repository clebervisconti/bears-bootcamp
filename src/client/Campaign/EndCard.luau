--!strict
--[[
	Campaign Fim de jogo / Vitória card (cycle 4 item 11). The only centre
	element besides Pause. One real card:
	- title (Vitória! / Fim de jogo) and a subtitle (act, chapter);
	- stats as tiles: big number, small label (clear hierarchy);
	- one story line from Seu Tobias on the radio;
	- primary "Jogar de novo" (retry: from the last rest room, or the act
	  again after a victory) and secondary "Voltar ao início" (start of the
	  act).
	It fits a 316 px tall canvas (262 px card) and scales up on TV with the
	campaign HUD scale (Slots.scale), never past the canvas. Defense keeps
	its own Summary card (this module stays hidden there).
	The pause card gets the current objective under its title (campaign).
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CampaignText = require(Shared:WaitForChild("Campaign"):WaitForChild("CampaignText"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local HudHelpers = require(script.Parent.Parent.Hud.HudHelpers)
local HudTheme = require(script.Parent.Parent.Hud.HudTheme)
local Slots = require(script.Parent.Parent.Hud.Slots)

local EndCard = {}

local player = Players.LocalPlayer

local CARD_W = 440
local CARD_H = 262

local function fire(action: string)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action)
	end
end

local function text(
	parent: Instance,
	name: string,
	size: number,
	font: Enum.Font,
	color: Color3
): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Font = font
	t.TextSize = size
	t.TextColor3 = color
	t.TextWrapped = true
	t.AutoLocalize = false
	t.ZIndex = 32
	t.Parent = parent
	return t
end

local function button(parent: Instance, name: string, primary: boolean): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.BackgroundColor3 = if primary then Color3.fromRGB(196, 30, 58) else Color3.fromRGB(44, 44, 52)
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = HudTheme.FontTitle
	b.TextSize = 17
	b.TextWrapped = true
	b.AutoLocalize = false
	b.ZIndex = 33
	b.Parent = parent
	HudHelpers.corner(b, 10)
	if not primary then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = Color3.fromRGB(150, 150, 160)
		stroke.Thickness = 1
		stroke.Parent = b
	end
	return b
end

function EndCard.mount()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CartaoFim"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 20
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local card = Instance.new("Frame")
	card.Name = "Cartao"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(CARD_W, CARD_H)
	card.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
	card.BackgroundTransparency = 0.04
	card.Active = true
	card.ZIndex = 30
	card.Parent = gui
	HudHelpers.corner(card, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(255, 214, 70)
	stroke.Parent = card
	local scale = Instance.new("UIScale")
	scale.Parent = card

	local title = text(card, "Titulo", 26, HudTheme.FontTitle, Color3.fromRGB(255, 214, 70))
	title.Position = UDim2.fromOffset(16, 10)
	title.Size = UDim2.new(1, -32, 0, 32)
	local sub = text(card, "Subtitulo", 14, Enum.Font.GothamMedium, Color3.fromRGB(210, 210, 220))
	sub.Position = UDim2.fromOffset(16, 42)
	sub.Size = UDim2.new(1, -32, 0, 18)

	local grid = Instance.new("Frame")
	grid.Name = "Numeros"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(16, 66)
	grid.Size = UDim2.new(1, -32, 0, 96)
	grid.ZIndex = 31
	grid.Parent = card
	local layout = Instance.new("UIGridLayout")
	layout.CellPadding = UDim2.fromOffset(8, 8)
	layout.CellSize = UDim2.new(0.5, -4, 0, 44)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid

	local tiles: { { frame: Frame, value: TextLabel, label: TextLabel } } = {}
	for i = 1, 4 do
		local tile = Instance.new("Frame")
		tile.Name = "Numero" .. i
		tile.LayoutOrder = i
		tile.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
		tile.ZIndex = 31
		tile.Parent = grid
		HudHelpers.corner(tile, 8)
		local value = text(tile, "Valor", 20, HudTheme.FontTitle, Color3.fromRGB(255, 255, 255))
		value.Position = UDim2.fromOffset(10, 0)
		value.Size = UDim2.new(0.42, -10, 1, 0)
		value.TextXAlignment = Enum.TextXAlignment.Left
		local label =
			text(tile, "Rotulo", 13, Enum.Font.GothamMedium, Color3.fromRGB(190, 195, 210))
		label.Position = UDim2.new(0.42, 0, 0, 0)
		label.Size = UDim2.new(0.58, -8, 1, 0)
		label.TextXAlignment = Enum.TextXAlignment.Left
		table.insert(tiles, { frame = tile, value = value, label = label })
	end

	local radio = text(card, "Radio", 14, Enum.Font.GothamMedium, Color3.fromRGB(170, 220, 255))
	radio.Position = UDim2.fromOffset(16, 166)
	radio.Size = UDim2.new(1, -32, 0, 36)
	radio.TextXAlignment = Enum.TextXAlignment.Left
	radio.TextYAlignment = Enum.TextYAlignment.Center

	local again = button(card, "JogarDeNovo", true)
	again.AnchorPoint = Vector2.new(0, 1)
	again.Position = UDim2.new(0, 16, 1, -12)
	again.Size = UDim2.new(0.5, -22, 0, 46)
	again.Text = i18n.t("PlayAgain", "pt")
	local home = button(card, "VoltarInicio", false)
	home.AnchorPoint = Vector2.new(1, 1)
	home.Position = UDim2.new(1, -16, 1, -12)
	home.Size = UDim2.new(0.5, -22, 0, 46)
	home.Text = i18n.t("BackToStart", "pt")
	card.SelectionGroup = true
	again.Activated:Connect(function()
		fire("retry")
	end)
	home.Activated:Connect(function()
		fire("restartAct")
	end)

	local function fit()
		local size = gui.AbsoluteSize
		if size.X < 50 then
			return
		end
		local w = math.min(CARD_W, size.X - 24)
		card.Size = UDim2.fromOffset(w, CARD_H)
		local k = Slots.scale(gui).k
		scale.Scale = math.max(0.5, math.min(k, (size.Y - 16) / CARD_H, (size.X - 16) / w))
	end

	local function setTile(i: number, value: string?, label: string?)
		local t = tiles[i]
		t.frame.Visible = value ~= nil
		t.value.Text = value or ""
		t.label.Text = label or ""
	end

	-- Cycle 6 B4: no old caption under or beside the end card (toasts, the
	-- downed banner, the king line, bear lines, the horde sign). Their
	-- owners may show them again on a timer, so they are kept hidden while
	-- the card is open.
	local CAPTIONS = {
		{ "SchoolHud", "Toast" },
		{ "SchoolHud", "Fallen" },
		{ "SchoolHud", "KingLine" },
		{ "CampanhaHud", "FalaUrso" },
		{ "CampanhaHud", "AvisoHorda" },
	}
	local function captions(): { GuiObject }
		local out = {}
		local pg = player:FindFirstChild("PlayerGui")
		for _, c in CAPTIONS do
			local root = pg and pg:FindFirstChild(c[1])
			local g = root and root:FindFirstChild(c[2])
			if g and g:IsA("GuiObject") then
				table.insert(out, g)
			end
		end
		return out
	end
	local guarding = false
	local function guard()
		if guarding then
			return
		end
		guarding = true
		task.spawn(function()
			while gui.Enabled do
				for _, g in captions() do
					g.Visible = false
				end
				task.wait(0.2)
			end
			guarding = false
		end)
	end

	local function paint(state: Instance)
		local phase = state:GetAttribute("Phase")
		local on = CampaignText.isCampaign(state) and (phase == "lost" or phase == "clear")
		gui.Enabled = on
		if not on then
			return
		end
		for _, g in captions() do
			g.Visible = false
		end
		guard()
		fit()
		-- Gamepad: the primary button holds the selection (A presses it).
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = again
		end
		local secs = tonumber(state:GetAttribute("StatTempo")) or 0
		local kills = tonumber(state:GetAttribute("StatZumbis")) or 0
		local saves = tonumber(state:GetAttribute("StatSalvos")) or 0
		local chapter = tonumber(state:GetAttribute("Chapter")) or 1
		local clock = string.format("%d:%02d", math.floor(secs / 60), secs % 60)
		if phase == "clear" then
			title.Text = i18n.t("EndWinTitle", "pt")
			sub.Text = i18n.t("EndWinSub", "pt")
			setTile(1, tostring(kills), i18n.t("EndKills", "pt"))
			setTile(2, tostring(saves), i18n.t("EndSaves", "pt"))
			setTile(3, clock, i18n.t("EndTime", "pt"))
			setTile(
				4,
				"R$ " .. tostring(tonumber(player:GetAttribute("CampEarned")) or 0),
				i18n.t("EndCoins", "pt")
			)
			radio.Text = i18n.t("EndWinRadio", "pt")
			stroke.Color = Color3.fromRGB(255, 214, 70)
		else
			title.Text = i18n.t("EndLoseTitle", "pt")
			-- B8: after the generator started, "Jogar de novo" is by the generator.
			sub.Text = if state:GetAttribute("RetryAt") == "gerador"
				then i18n.t("EndLoseGerador", "pt")
				else i18n.f("EndLoseSub", "pt", chapter)
			setTile(1, tostring(chapter), i18n.t("EndChapter", "pt"))
			setTile(2, tostring(kills), i18n.t("EndKills", "pt"))
			setTile(3, clock, i18n.t("EndTime", "pt"))
			setTile(4, nil, nil)
			radio.Text = i18n.t("EndLoseRadio", "pt")
			stroke.Color = Color3.fromRGB(150, 180, 255)
		end
		-- Studio harness: the card fits the canvas and its buttons are 44+.
		if RunService:IsStudio() and Workspace:GetAttribute("PlaytestAuto") == true then
			task.delay(0.3, function()
				local cs = gui.AbsoluteSize
				local cp, csz = card.AbsolutePosition - gui.AbsolutePosition, card.AbsoluteSize
				local inside = cp.X >= 0
					and cp.Y >= 0
					and cp.X + csz.X <= cs.X + 1
					and cp.Y + csz.Y <= cs.Y + 1
				local big = again.AbsoluteSize.Y >= 44 and home.AbsoluteSize.Y >= 44
				-- B13: nothing else speaks while the end card is open.
				local shown = {}
				for _, g in captions() do
					if g.Visible then
						table.insert(shown, g.Name)
					end
				end
				local radioKey = state:GetAttribute("RadioKey")
				if typeof(radioKey) == "string" and radioKey ~= "" then
					table.insert(shown, "radio " .. radioKey)
				end
				print(
					if #shown == 0
						then "PASS end_card_no_captions " .. tostring(phase)
						else "FAIL end_card_no_captions: " .. table.concat(shown, ", ")
				)
				print(
					string.format(
						"%s end_card_fit %s card=%dx%d canvas=%dx%d botoes=%d",
						if inside and big then "PASS" else "FAIL",
						tostring(phase),
						csz.X,
						csz.Y,
						cs.X,
						cs.Y,
						math.floor(math.min(again.AbsoluteSize.Y, home.AbsoluteSize.Y))
					)
				)
			end)
		end
	end

	-- Pause card (MatchChrome): the current objective under the title.
	local function pauseLine(state: Instance)
		local pg = player:FindFirstChild("PlayerGui")
		local hud = pg and pg:FindFirstChild("SchoolHud")
		local pauseCard = hud and hud:FindFirstChild("PauseCard")
		if not pauseCard then
			return
		end
		local line = pauseCard:FindFirstChild("Objetivo")
		if not line then
			local l = text(
				pauseCard,
				"Objetivo",
				14,
				Enum.Font.GothamMedium,
				Color3.fromRGB(210, 210, 220)
			)
			l.Position = UDim2.fromOffset(12, 50)
			l.Size = UDim2.new(1, -24, 0, 30)
			l.ZIndex = 21
			line = l
		end
		local label = line :: TextLabel
		label.Visible = CampaignText.isCampaign(state)
		if label.Visible then
			label.Text = CampaignText.objective(state, "pt")
		end
	end

	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if not state then
			return
		end
		state.AttributeChanged:Connect(function(name)
			if
				name == "Phase"
				or name == "Mode"
				or name == "RetryAt"
				or string.sub(name, 1, 4) == "Stat"
			then
				paint(state)
			end
			if name == "ObjectiveKey" or name == "RadioKey" or name == "Mode" then
				pauseLine(state)
			end
		end)
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		paint(state)
		pauseLine(state)
	end)
end

return EndCard
