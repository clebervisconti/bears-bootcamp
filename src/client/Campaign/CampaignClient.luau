--!strict
--[[
	Campaign-only client pieces. Idle unless the server's state folder says
	Mode = "campanha". Everything stays on the screen edges:
	- Act card under the vitals (top-left), 4 s, slides in and out. Its box
	  comes from HudSlots (below the vitals, left of the centre band); on
	  short screens it shows the title only.
	- Bear lines (E12): one short caption at the bottom-left, above the item
	  row (HudSlots.line), 3.5 s, never two at once.
	- "Voltar ao início do ato" under "Tentar de novo" on the Fim de jogo card
	  (central modal allowed).
	- A downed or sleeping bear does not see the prompt to lift/wake itself.
	The objective pill, energy and bear state live in DefenseHud (CampaignText).
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Acts = require(Shared:WaitForChild("Campaign"):WaitForChild("Acts"))
local HudSlots = require(Shared:WaitForChild("Defense"):WaitForChild("HudSlots"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local UiAudit = require(Shared:WaitForChild("Defense"):WaitForChild("UiAudit"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local HudTheme = require(script.Parent.Parent.Hud.HudTheme)
local HudHelpers = require(script.Parent.Parent.Hud.HudHelpers)
local Slots = require(script.Parent.Parent.Hud.Slots)

local CampaignClient = {}

local SLIDE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function fire(action: string)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action)
	end
end

function CampaignClient.mount()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "CampanhaHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 6
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Act card: top-left, under the vitals row; never in the center.
	local card = Instance.new("Frame")
	card.Name = "CartelaAto"
	card.Position = UDim2.fromOffset(-340, 84)
	card.Size = UDim2.fromOffset(320, 52)
	card.BackgroundColor3 = HudTheme.Panel
	card.BackgroundTransparency = 0.1
	card.Visible = false
	card.Parent = gui
	HudHelpers.corner(card, 10)
	local title = Instance.new("TextLabel")
	title.Name = "Titulo"
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(12, 4)
	title.Size = UDim2.new(1, -24, 0, 24)
	title.Font = HudTheme.FontTitle
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(255, 214, 70)
	title.AutoLocalize = false
	title.Parent = card
	local line = Instance.new("TextLabel")
	line.Name = "Linha"
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(12, 27)
	line.Size = UDim2.new(1, -24, 0, 20)
	line.Font = Enum.Font.GothamMedium
	line.TextSize = 14
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextColor3 = Color3.fromRGB(255, 255, 255)
	line.AutoLocalize = false
	line.Parent = card

	-- Card box (HudSlots.card): under the vitals on tall screens; on short
	-- screens the top edge band (cycle 4 finding 2), sliding down from above.
	local cardBox = { x = 8, y = 84, w = 320, h = 52 }
	local cardShort = false
	-- Cycle 7b item 3: SchoolHud boxes the card must not cover (the hold
	-- button and the prompt chip share the short-screen trophy row), in
	-- this canvas's pixels.
	local function busyBoxes(): { HudSlots.Box }
		local out = {}
		local pg = player:FindFirstChild("PlayerGui")
		local school = pg and pg:FindFirstChild("SchoolHud")
		if not school or not school:IsA("ScreenGui") or not school.Enabled then
			return out
		end
		local origin = gui.AbsolutePosition
		for _, name in { "HoldSkip", "PromptChip" } do
			local g = school:FindFirstChild(name)
			if g and g:IsA("GuiObject") and g.Visible then
				table.insert(out, {
					x = g.AbsolutePosition.X - origin.X,
					y = g.AbsolutePosition.Y - origin.Y,
					w = g.AbsoluteSize.X,
					h = g.AbsoluteSize.Y,
				})
			end
		end
		return out
	end
	local function altBox(slots: { [string]: HudSlots.Box }): HudSlots.Box
		-- The toast slot, only while no toast is showing there.
		local pg = player:FindFirstChild("PlayerGui")
		local school = pg and pg:FindFirstChild("SchoolHud")
		local toast = school and school:FindFirstChild("Toast")
		if toast and toast:IsA("GuiObject") and toast.Visible then
			return { x = 0, y = 0, w = 0, h = 0 }
		end
		return slots.toast or { x = 0, y = 0, w = 0, h = 0 }
	end
	local function fitCard()
		local size = gui.AbsoluteSize
		local slots = Slots.place(gui)
		local b = HudSlots.cardAvoid(slots.card, busyBoxes(), altBox(slots))
		cardShort = size.Y < 430
		cardBox = { x = b.x, y = b.y, w = b.w, h = b.h }
		card.Size = UDim2.fromOffset(math.max(1, b.w), math.max(1, b.h))
		line.Visible = not cardShort
		title.TextScaled = true
		if cardShort then
			title.Position = UDim2.fromOffset(10, 2)
			title.Size = UDim2.new(1, -20, 1, -4)
			title.TextXAlignment = Enum.TextXAlignment.Center
		else
			title.Position = UDim2.fromOffset(12, 4)
			title.Size = UDim2.new(1, -24, 0, 24)
			title.TextXAlignment = Enum.TextXAlignment.Left
		end
	end
	local function hiddenPos(): UDim2
		if cardShort then
			return UDim2.fromOffset(cardBox.x, -cardBox.h - 80)
		end
		return UDim2.fromOffset(-340, cardBox.y)
	end
	local function shownPos(): UDim2
		return UDim2.fromOffset(cardBox.x, cardBox.y)
	end
	local titleCap = Instance.new("UITextSizeConstraint")
	titleCap.MinTextSize = 12
	titleCap.MaxTextSize = 18
	titleCap.Parent = title

	-- Studio harness (PlaytestAuto): the settled card must be on an edge.
	local function checkCard()
		if not RunService:IsStudio() or Workspace:GetAttribute("PlaytestAuto") ~= true then
			return
		end
		local size = gui.AbsoluteSize
		local r = {
			name = "CartelaAto",
			x = math.floor(card.AbsolutePosition.X - gui.AbsolutePosition.X),
			y = math.floor(card.AbsolutePosition.Y - gui.AbsolutePosition.Y),
			w = math.floor(card.AbsoluteSize.X),
			h = math.floor(card.AbsoluteSize.Y),
		}
		-- Cycle 7b item 3: the settled card covers no hold button / chip.
		local hit = 0
		for _, o in busyBoxes() do
			if HudSlots.overlaps(r, o) then
				hit += 1
			end
		end
		print(
			string.format(
				"%s act_card_clear_hold %dx%d busy=%d",
				if hit == 0 then "PASS" else "FAIL",
				size.X,
				size.Y,
				hit
			)
		)
		local why = UiAudit.clearOf(r, {}, size.X, size.Y)
		if why == "" then
			print(string.format("PASS act_card_edge %dx%d y=%d h=%d", size.X, size.Y, r.y, r.h))
		else
			print(
				string.format(
					"FAIL act_card_edge %dx%d: %s x=%d y=%d w=%d h=%d",
					size.X,
					size.Y,
					why,
					r.x,
					r.y,
					r.w,
					r.h
				)
			)
		end
	end

	local serial = 0
	-- B13: the running slide; a canvas change cancels it and snaps the card to
	-- the new box (the old tween kept moving it to the old tall-layout box:
	-- x 8 y 46 on a 750 x 343 canvas, inside the centre band).
	local slide: Tween? = nil
	local function play(t: Tween)
		if slide then
			slide:Cancel()
		end
		slide = t
		t:Play()
	end
	local function showCard(state: Instance)
		fitCard()
		if cardBox.w <= 0 then
			return
		end
		local act = state:GetAttribute("Act")
		local info = Acts.List[if typeof(act) == "string" then act else Acts.Default]
		if not info then
			return
		end
		title.Text = i18n.t(info.titleKey, "pt")
		line.Text = i18n.t(info.lineKey, "pt")
		serial += 1
		local mine = serial
		card.Visible = true
		card.Position = hiddenPos()
		local inTween = TweenService:Create(card, SLIDE, { Position = shownPos() })
		inTween.Completed:Connect(function(status)
			if mine == serial and status == Enum.PlaybackState.Completed then
				fitCard()
				card.Position = shownPos()
				checkCard()
			end
		end)
		play(inTween)
		-- Cycle 7b item 3: the hold button / prompt chip can appear while the
		-- card shows (rest-room arrival): move to a clear box or hide.
		local leaving = false
		task.spawn(function()
			while true do
				task.wait(0.2)
				if mine ~= serial or not card.Visible then
					return
				end
				local old = cardBox
				fitCard()
				if cardBox.w <= 0 or (leaving and (cardBox.x ~= old.x or cardBox.y ~= old.y)) then
					serial += 1
					if slide then
						slide:Cancel()
						slide = nil
					end
					card.Visible = false
					return
				elseif cardBox.x ~= old.x or cardBox.y ~= old.y then
					if slide then
						slide:Cancel()
						slide = nil
					end
					card.Position = shownPos()
				end
			end
		end)
		task.delay(4, function()
			if mine ~= serial then
				return
			end
			leaving = true
			local out = TweenService:Create(card, SLIDE, { Position = hiddenPos() })
			out.Completed:Connect(function(status)
				if mine == serial and status == Enum.PlaybackState.Completed then
					card.Visible = false
				end
			end)
			play(out)
		end)
	end
	-- The canvas can change after join (rotation, Device Simulator): refit.
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if card.Visible then
			if slide then
				slide:Cancel()
				slide = nil
			end
			fitCard()
			card.Position = shownPos()
			task.delay(0.3, function()
				if card.Visible then
					checkCard()
				end
			end)
		end
	end)

	-- Bear line caption (E12), bottom-left above the item row.
	local fala = Instance.new("TextLabel")
	fala.Name = "FalaUrso"
	fala.BackgroundColor3 = HudTheme.Panel
	fala.BackgroundTransparency = 0.15
	fala.TextColor3 = Color3.fromRGB(255, 255, 255)
	fala.Font = Enum.Font.GothamMedium
	fala.TextSize = 14
	fala.TextXAlignment = Enum.TextXAlignment.Left
	fala.TextTruncate = Enum.TextTruncate.AtEnd
	fala.AutoLocalize = false
	fala.Visible = false
	fala.ZIndex = 5
	fala.Parent = gui
	HudHelpers.corner(fala, 8)
	local falaPad = Instance.new("UIPadding")
	falaPad.PaddingLeft = UDim.new(0, 8)
	falaPad.PaddingRight = UDim.new(0, 8)
	falaPad.Parent = fala
	local falaSerial = 0
	local function drawerOpen(): boolean
		local hud = player:FindFirstChild("PlayerGui")
		hud = hud and hud:FindFirstChild("SchoolHud")
		local drawer = hud and hud:FindFirstChild("EdgeDrawer")
		return drawer ~= nil and drawer:IsA("GuiObject") and drawer.Visible
	end
	-- Set below, once the horde sign exists: true while it holds the line slot.
	local hordeHoldsLine: () -> boolean = function()
		return false
	end
	local function showKey(key: any)
		if typeof(key) ~= "string" or key == "" then
			return
		end
		local box = Slots.place(gui).line
		if box.w <= 0 or drawerOpen() or hordeHoldsLine() then
			return
		end
		-- B4: no bear line under an end card.
		local st = ReplicatedStorage:FindFirstChild(Names.State)
		local ph = st and st:GetAttribute("Phase")
		if ph == "lost" or ph == "clear" then
			return
		end
		fala.Position = UDim2.fromOffset(box.x, box.y)
		fala.Size = UDim2.fromOffset(box.w, box.h)
		fala.Text = i18n.t(key, "pt")
		falaSerial += 1
		local mine = falaSerial
		fala.Visible = true
		task.delay(3.5, function()
			if mine == falaSerial then
				fala.Visible = false
			end
		end)
	end
	local function showLine(state: Instance)
		showKey(state:GetAttribute("BearLine"))
	end
	-- Client-side edge cues (PathArrows: "Porta atrás de vocês").
	player:GetAttributeChangedSignal("DicaLocal"):Connect(function()
		showKey(player:GetAttribute("DicaLocal"))
	end)

	-- Horde warning sign (director polish): an orange edge label for 3 s when
	-- the server says a horde is coming (HordeAt). Box from HudSlots.sign:
	-- under the toast slot, or the bear-line slot on short screens.
	local sign = Instance.new("TextLabel")
	sign.Name = "AvisoHorda"
	sign.BackgroundColor3 = Color3.fromRGB(150, 70, 10)
	sign.BackgroundTransparency = 0.1
	sign.TextColor3 = Color3.fromRGB(255, 255, 255)
	sign.Font = HudTheme.FontTitle
	sign.TextSize = 15
	sign.AutoLocalize = false
	sign.Visible = false
	sign.ZIndex = 6
	sign.Parent = gui
	HudHelpers.corner(sign, 8)
	local signStroke = Instance.new("UIStroke")
	signStroke.Color = Color3.fromRGB(255, 190, 90)
	signStroke.Thickness = 2
	signStroke.Parent = sign
	local signSerial = 0
	local signShared = false
	hordeHoldsLine = function()
		return sign.Visible and signShared
	end
	local function showHorde()
		local boxes = Slots.place(gui)
		local box = boxes.sign
		if box.w <= 0 then
			return
		end
		sign.Position = UDim2.fromOffset(box.x, box.y)
		sign.Size = UDim2.fromOffset(box.w, box.h)
		sign.Text = i18n.t("HordeWarn", "pt")
		-- Sharing the bear-line slot (short screens): the line gives way.
		signShared = box.x == boxes.line.x and box.y == boxes.line.y
		if signShared then
			falaSerial += 1
			fala.Visible = false
		end
		signSerial += 1
		local mine = signSerial
		sign.Visible = true
		for i = 1, 3 do
			task.delay(i * 0.5 - 0.25, function()
				if mine == signSerial then
					signStroke.Transparency = 0.6
				end
			end)
			task.delay(i * 0.5, function()
				if mine == signSerial then
					signStroke.Transparency = 0
				end
			end)
		end
		task.delay(3, function()
			if mine == signSerial then
				sign.Visible = false
			end
		end)
	end

	-- Second button on the Fim de jogo card.
	local restart = Instance.new("TextButton")
	restart.Name = "VoltarInicio"
	restart.AnchorPoint = Vector2.new(0.5, 0)
	restart.Size = UDim2.fromOffset(240, 44)
	restart.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	restart.TextColor3 = Color3.fromRGB(255, 255, 255)
	restart.Font = HudTheme.FontTitle
	restart.TextSize = 16
	restart.AutoLocalize = false
	restart.Text = i18n.t("RestartAct", "pt")
	restart.Visible = false
	restart.ZIndex = 30
	restart.Parent = gui
	HudHelpers.corner(restart, 8)
	restart.Activated:Connect(function()
		fire("restartAct")
	end)

	local function placeRestart()
		local hud = player:FindFirstChild("PlayerGui")
		hud = hud and hud:FindFirstChild("SchoolHud")
		local retry = hud and hud:FindFirstChild("Retry", true)
		if retry and retry:IsA("GuiObject") and retry.AbsoluteSize.Y > 0 then
			local y = retry.AbsolutePosition.Y + retry.AbsoluteSize.Y + 10 - gui.AbsolutePosition.Y
			restart.Position = UDim2.new(0.5, 0, 0, y)
		else
			restart.Position = UDim2.new(0.5, 0, 0.42, 140)
		end
	end

	local function sync(state: Instance)
		local campaign = state:GetAttribute("Mode") == "campanha"
		gui.Enabled = campaign
		if not campaign then
			return
		end
		-- Cycle 4 item 11: the end card (EndCard) carries "Voltar ao início".
		restart.Visible = false
		local endPhase = state:GetAttribute("Phase")
		if endPhase == "lost" or endPhase == "clear" then
			falaSerial += 1
			fala.Visible = false
			signSerial += 1
			sign.Visible = false
		end
		if restart.Visible then
			fala.Visible = false
			signSerial += 1
			sign.Visible = false
		end
		if restart.Visible then
			task.defer(placeRestart)
		end
	end

	-- A downed bear must not see "Levantar" on itself.
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt:GetAttribute("OwnerId") == player.UserId then
			prompt.Enabled = false
		end
	end)

	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if not state then
			return
		end
		local lastCard = state:GetAttribute("ActCard")
		state.AttributeChanged:Connect(function(name)
			if name == "BearLineSerial" then
				showLine(state)
			elseif name == "HordeAt" then
				local phase = state:GetAttribute("Phase")
				if phase ~= "lost" and phase ~= "clear" then
					showHorde()
				end
			elseif name == "ActCard" then
				local value = state:GetAttribute("ActCard")
				if value ~= lastCard then
					lastCard = value
					showCard(state)
				end
			elseif name == "Phase" or name == "Mode" then
				sync(state)
			end
		end)
		sync(state)
		if state:GetAttribute("Mode") == "campanha" then
			showCard(state)
		end
	end)
end

return CampaignClient
