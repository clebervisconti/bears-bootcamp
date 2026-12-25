--!strict
--[[
	Client juice for the 14 Dec playtest: chest prompt language, hit flash,
	sounds, a first-night checklist, death fade, and the night summary.
	Sounds are engine assets so they play without a private-audio grant.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local CampaignText = require(Shared:WaitForChild("Campaign"):WaitForChild("CampaignText"))
local DefenseHud = require(script.Parent.DefenseHud)

local GameFeel = {}

local player = Players.LocalPlayer
local mix = Instance.new("SoundGroup")
mix.Name = "BootcampMix"
mix.Volume = 1
mix.Parent = SoundService

local function cue(id: string, volume: number, speed: number?)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume * mix.Volume
	sound.PlaybackSpeed = speed or 1
	sound.Parent = SoundService
	sound:Play()
	task.delay(2, function()
		sound:Destroy()
	end)
end

local function fire(action: string, extra: string?)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action, extra)
	end
end

function GameFeel.mount(gui: ScreenGui)
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Name ~= "CratePrompt" then
			return
		end
		local locale = DefenseHud.locale()
		prompt.ActionText = i18n.t("OpenChest", locale)
		local host = prompt.Parent
		local label = if host and locale == "en"
			then host:GetAttribute("LabelEn")
			else host and host:GetAttribute("LabelPt")
		prompt.ObjectText = if typeof(label) == "string" then label else i18n.t("ChestName", locale)
	end)

	-- Sits beside the health bar, or under it when the screen is too narrow.
	-- The old top-left box covered "Vida 100 / 100".
	local list = Instance.new("Frame")
	list.Name = "Tutorial"
	list.AnchorPoint = Vector2.new(0, 0)
	list.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	list.BackgroundTransparency = 0.15
	list.ClipsDescendants = true
	list.AutomaticSize = Enum.AutomaticSize.Y
	list.Size = UDim2.fromOffset(220, 0)
	list.Visible = false
	list.Parent = gui
	local listCap = Instance.new("UISizeConstraint")
	listCap.Name = "Cap"
	listCap.MaxSize = Vector2.new(300, 110)
	listCap.Parent = list
	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 4)
	listPad.PaddingBottom = UDim.new(0, 4)
	listPad.PaddingLeft = UDim.new(0, 8)
	listPad.PaddingRight = UDim.new(0, 8)
	listPad.Parent = list
	local listCorner = Instance.new("UICorner")
	listCorner.CornerRadius = UDim.new(0, 8)
	listCorner.Parent = list
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 0)
	title.AutomaticSize = Enum.AutomaticSize.Y
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Top
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.TextWrapped = true
	title.Parent = list

	local function edge(
		obj: GuiObject,
		scale: number,
		canvas: number
	): (number, number, number, number)
		local rightScale = obj.Position.X.Scale + obj.Size.X.Scale
		local rightOffset = obj.Position.X.Offset + obj.Size.X.Offset
		local udimW = obj.Size.X.Scale * canvas + obj.Size.X.Offset
		local extraW = math.max(0, obj.AbsoluteSize.X / scale - udimW)
		local rightPx = rightScale * canvas + rightOffset + extraW
		return rightPx, rightScale, rightOffset, extraW
	end

	local function placeChecklist()
		local life = gui:FindFirstChild("LifeBar")
		if not life or not life:IsA("GuiObject") or life.AbsoluteSize.Y < 2 then
			return
		end
		local fit = gui:FindFirstChild("Fit")
		local scale = if fit and fit:IsA("UIScale") and fit.Scale > 0 then fit.Scale else 1
		local canvas = gui.AbsoluteSize.X / scale
		local gap = 8
		-- Stay in the vitals row's UDim space so a short viewport cannot slide the list over the number.
		local anchor: GuiObject = life
		local livesChip = gui:FindFirstChild("Lives")
		if livesChip and livesChip:IsA("GuiObject") and livesChip.AbsoluteSize.X > 2 then
			local livesRight = edge(livesChip, scale, canvas)
			local lifeRight = edge(life, scale, canvas)
			if livesRight > lifeRight then
				anchor = livesChip
			end
		end
		local lifeRightPx, lifeRightScale, lifeRightOffset, extraW = edge(anchor, scale, canvas)
		local rightLimit = canvas - 12
		local status = gui:FindFirstChild("Status")
		if status and status:IsA("GuiObject") and status.AbsoluteSize.X > 2 then
			local statusLeft = (status.AbsolutePosition.X - gui.AbsolutePosition.X) / scale
			rightLimit = math.min(rightLimit, statusLeft - gap)
		end
		local match = gui:FindFirstChild("Match")
		if match and match:IsA("GuiObject") and match.AbsoluteSize.X > 2 then
			local matchLeft = (match.AbsolutePosition.X - gui.AbsolutePosition.X) / scale
			rightLimit = math.min(rightLimit, matchLeft - gap)
		end
		local beside = rightLimit - (lifeRightPx + gap)
		if beside >= 160 then
			local width = math.min(300, beside)
			list.Position = UDim2.new(
				lifeRightScale,
				math.floor(lifeRightOffset + extraW + gap),
				life.Position.Y.Scale,
				life.Position.Y.Offset
			)
			list.Size = UDim2.fromOffset(math.floor(width), 0)
			listCap.MaxSize = Vector2.new(math.floor(width), 110)
			title.TextSize = 13
		else
			-- Under the next-step line, so the list does not cover lives or the fall toast.
			local host = gui:FindFirstChild("NextStep")
			local hostObj: GuiObject = if host and host:IsA("GuiObject") then host else life
			local width = math.min(220, math.max(160, math.floor(canvas - 24)))
			local topScale = hostObj.Position.Y.Scale + hostObj.Size.Y.Scale
			local topOffset = hostObj.Position.Y.Offset + hostObj.Size.Y.Offset + gap
			list.Position = UDim2.new(0, 12, topScale, topOffset)
			list.Size = UDim2.fromOffset(width, 0)
			local room = 72
			local function limit(name: string)
				local block = gui:FindFirstChild(name)
				if not block or not block:IsA("GuiObject") or block.AbsoluteSize.Y < 2 then
					return
				end
				local blockTop = (block.AbsolutePosition.Y - gui.AbsolutePosition.Y) / scale
				local listTop = topScale * (gui.AbsoluteSize.Y / scale) + topOffset
				if blockTop > listTop then
					room = math.min(room, math.max(36, blockTop - listTop - 4))
				end
			end
			limit("CalmDock")
			limit("ToolNow")
			listCap.MaxSize = Vector2.new(width, math.floor(room))
			title.TextSize = if room < 64 then 11 else 12
		end
	end

	local summary = Instance.new("TextLabel")
	summary.Name = "Summary"
	summary.AnchorPoint = Vector2.new(0.5, 0.5)
	summary.Position = UDim2.fromScale(0.5, 0.45)
	summary.Size = UDim2.fromOffset(360, 140)
	summary.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	summary.TextColor3 = Color3.fromRGB(255, 255, 255)
	summary.Font = Enum.Font.GothamBold
	summary.TextSize = 18
	summary.TextWrapped = true
	summary.Visible = false
	summary.Parent = gui

	local function paint()
		local locale = DefenseHud.locale()
		local wood = tonumber(player:GetAttribute("Wood")) or 0
		local built = player:GetAttribute("BuiltOnce") == true
		local shop = player:GetAttribute("OpenedShop") == true
		title.Text = table.concat({
			i18n.t("Tutorial1", locale) .. if wood > 0 then " ✓" else "",
			i18n.t("Tutorial2", locale) .. if built then " ✓" else "",
			i18n.t("Tutorial3", locale) .. if shop then " ✓" else "",
			i18n.t("Tutorial4", locale),
		}, "\n")
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local phase = if state then state:GetAttribute("Phase") else "build"
		-- The one next-step line carries the lesson. This card covered the chest.
		list.Visible = false
		placeChecklist()
		if (phase == "lost" or phase == "clear") and state and CampaignText.isCampaign(state) then
			-- Campaign Vitória / Fim de jogo: Campaign/EndCard draws the card
			-- (cycle 4 item 11); this text card stays hidden.
			summary.Visible = false
			summary.Text = CampaignText.summary(state, player, locale)
		elseif phase == "lost" or phase == "clear" then
			summary.Visible = true
			local coins = tonumber(player:GetAttribute("Coins")) or 0
			local banner = if state then state:GetAttribute("Banner") else ""
			local cause = if banner == "TrophyLost"
				then "TrophyLost"
				elseif banner == "BearFell" then "BearFell"
				elseif banner == "YardSafe" then "YardSafe"
				elseif banner == "ChurchSafe" then "ChurchSafe"
				elseif phase == "clear" then "Safe"
				else "Lost"
			summary.Text = i18n.t("Summary", locale)
				.. "\n"
				.. i18n.t(cause, locale)
				.. "\nR$ "
				.. tostring(coins)
		else
			summary.Visible = false
		end
	end

	player.AttributeChanged:Connect(function(name)
		if name == "Finished" and player:GetAttribute("Finished") == true then
			local grade = Lighting:FindFirstChild("SchoolGrade")
			if grade and grade:IsA("ColorCorrectionEffect") then
				grade.Saturation = -1
				task.delay(1.2, function()
					if grade.Parent then
						grade.Saturation = -0.04
					end
				end)
			end
		end
		paint()
	end)

	local kingLine = Instance.new("TextLabel")
	kingLine.Name = "KingLine"
	kingLine.AnchorPoint = Vector2.new(0.5, 0)
	kingLine.Position = UDim2.fromScale(0.5, 0.16)
	kingLine.Size = UDim2.fromScale(0.55, 0.1)
	kingLine.BackgroundColor3 = Color3.fromRGB(20, 16, 8)
	kingLine.BackgroundTransparency = 0.1
	kingLine.TextColor3 = Color3.fromRGB(255, 214, 70)
	kingLine.Font = Enum.Font.GothamBold
	kingLine.TextScaled = true
	kingLine.TextWrapped = true
	kingLine.AutoLocalize = false
	kingLine.Visible = false
	kingLine.ZIndex = 6
	kingLine.Parent = gui
	local kingCorner = Instance.new("UICorner")
	kingCorner.CornerRadius = UDim.new(0, 8)
	kingCorner.Parent = kingLine
	local kingCap = Instance.new("UITextSizeConstraint")
	kingCap.MinTextSize = 14
	kingCap.MaxTextSize = 22
	kingCap.Parent = kingLine
	local crown = Instance.new("Frame")
	crown.Name = "Crown"
	crown.AnchorPoint = Vector2.new(0, 0.5)
	crown.Position = UDim2.new(0, 8, 0.5, 0)
	crown.Size = UDim2.fromOffset(18, 14)
	crown.BackgroundColor3 = Color3.fromRGB(255, 196, 40)
	crown.BorderSizePixel = 0
	crown.Visible = false
	crown.ZIndex = 7
	crown.Parent = kingLine

	local pulse = Instance.new("Frame")
	pulse.Name = "TrophyPulse"
	pulse.Size = UDim2.fromScale(1, 1)
	pulse.BackgroundColor3 = Color3.fromRGB(196, 30, 58)
	pulse.BackgroundTransparency = 1
	pulse.BorderSizePixel = 0
	pulse.Active = false
	pulse.ZIndex = 1
	pulse.Parent = gui

	local soundBtn = Instance.new("TextButton")
	soundBtn.Name = "Sound"
	soundBtn.AnchorPoint = Vector2.new(1, 0)
	soundBtn.Position = UDim2.fromScale(0.99, 0.17)
	soundBtn.Size = UDim2.fromOffset(88, 32)
	soundBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
	soundBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	soundBtn.Font = Enum.Font.GothamBold
	soundBtn.TextSize = 13
	soundBtn.AutoLocalize = false
	soundBtn.Text = i18n.t("SoundOn", DefenseHud.locale())
	soundBtn.Parent = gui
	local soundCorner = Instance.new("UICorner")
	soundCorner.CornerRadius = UDim.new(0, 8)
	soundCorner.Parent = soundBtn
	soundBtn.Activated:Connect(function()
		local on = mix.Volume > 0
		if on then
			mix.Volume = 0
			soundBtn.Text = i18n.t("SoundOff", DefenseHud.locale())
		else
			mix.Volume = 1
			soundBtn.Text = i18n.t("SoundOn", DefenseHud.locale())
		end
	end)

	local kingToken = 0
	local function showKing()
		kingToken += 1
		local token = kingToken
		kingLine.Text = i18n.t("KingNext", "pt")
		kingLine.Visible = true
		crown.Visible = true
		task.delay(4.5, function()
			if token == kingToken then
				kingLine.Visible = false
				crown.Visible = false
			end
		end)
	end

	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 30)
		if state then
			state.AttributeChanged:Connect(function(name)
				if name == "Phase" or name == "Banner" then
					local phase = state:GetAttribute("Phase")
					if phase == "wave" then
						cue("rbxasset://sounds/electronicpingshort.wav", 0.35)
					end
					paint()
				elseif name == "StatZumbis" or name == "StatSalvos" or name == "StatTempo" then
					local phase = state:GetAttribute("Phase")
					if phase == "clear" or phase == "lost" then
						paint()
					end
				elseif name == "KingWarn" then
					showKing()
				elseif name == "TrophyHurt" then
					pulse.BackgroundTransparency = 0.55
					task.delay(0.18, function()
						if pulse.Parent then
							pulse.BackgroundTransparency = 1
						end
					end)
				elseif name == "TrophyAlarm" and state:GetAttribute("TrophyAlarm") == true then
					cue("rbxasset://sounds/electronicpingshort.wav", 0.4, 1.35)
				end
			end)
		end
		paint()
	end)

	player:GetAttributeChangedSignal("BuyFlash"):Connect(function()
		local character = player.Character
		if not character then
			return
		end
		local highlight = character:FindFirstChild("BuyFlash")
		if not highlight then
			local created = Instance.new("Highlight")
			created.Name = "BuyFlash"
			created.FillColor = Color3.fromRGB(245, 245, 245)
			created.OutlineColor = Color3.fromRGB(196, 30, 58)
			created.FillTransparency = 0.4
			created.Parent = character
			highlight = created
		end
		if highlight:IsA("Highlight") then
			highlight.Enabled = true
			task.delay(0.45, function()
				if highlight.Parent and highlight:IsA("Highlight") then
					highlight.Enabled = false
				end
			end)
		end
	end)

	local function watchZombie(inst: Instance)
		if not inst:IsA("Model") then
			return
		end
		local last = inst:GetAttribute("Health")
		inst:GetAttributeChangedSignal("Health"):Connect(function()
			local health = inst:GetAttribute("Health")
			if typeof(health) ~= "number" or typeof(last) ~= "number" or health >= last then
				last = health
				return
			end
			last = health
			local highlight = inst:FindFirstChild("HitFlash")
			if not highlight then
				local created = Instance.new("Highlight")
				created.Name = "HitFlash"
				created.FillColor = Color3.fromRGB(255, 255, 255)
				created.FillTransparency = 0.2
				created.OutlineTransparency = 1
				created.Parent = inst
				highlight = created
			end
			if highlight:IsA("Highlight") then
				highlight.Enabled = true
				task.delay(0.08, function()
					if highlight.Parent and highlight:IsA("Highlight") then
						highlight.Enabled = false
					end
				end)
			end
			cue("rbxasset://sounds/hit.wav", 0.45)
		end)
	end
	for _, inst in CollectionService:GetTagged(Names.Tags.Zombie) do
		watchZombie(inst)
	end
	CollectionService:GetInstanceAddedSignal(Names.Tags.Zombie):Connect(watchZombie)

	local lifeBar = gui:FindFirstChild("LifeBar")
	if lifeBar and lifeBar:IsA("GuiObject") then
		lifeBar:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeChecklist)
		lifeBar:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeChecklist)
	end
	local livesChip = gui:FindFirstChild("Lives")
	if livesChip and livesChip:IsA("GuiObject") then
		livesChip:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeChecklist)
		livesChip:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeChecklist)
	end
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(placeChecklist)
	end
	task.defer(placeChecklist)

	-- Each label gets its own button. A shared 78px width let
	-- "Noite só de faca" and "Chapéu de urso" paint as one string.
	local row = Instance.new("Frame")
	row.Name = "NightChoices"
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.new(0.02, 0, 0.97, 0)
	row.Size = UDim2.new(0.96, 0, 0, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.BackgroundTransparency = 1
	row.Visible = false
	row.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Wraps = true
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	layout.Parent = row

	local function choiceButton(order: number, key: string, action: string?, extra: string?)
		local btn = Instance.new("TextButton")
		btn.Name = key
		btn.LayoutOrder = order
		btn.AutomaticSize = Enum.AutomaticSize.X
		btn.Size = UDim2.fromOffset(0, 32)
		btn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 13
		btn.AutoLocalize = false
		btn.TextXAlignment = Enum.TextXAlignment.Center
		btn.Parent = row
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = btn
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = btn
		if action then
			btn.Activated:Connect(function()
				cue("rbxasset://sounds/switch.wav", 0.3)
				fire(action, extra)
			end)
		end
		return btn
	end

	local choices = {
		choiceButton(1, "RoleBuilder", "role", "Builder"),
		choiceButton(2, "RoleMedic", "role", "Medic"),
		choiceButton(3, "RoleShooter", "role", "Shooter"),
		choiceButton(4, "KnifeNight", "challenge", "Knife"),
		choiceButton(5, "BearHat", "hat", nil),
	}
	local photo = choiceButton(6, "Photo", nil, nil)
	photo.Activated:Connect(function()
		gui.Enabled = not gui.Enabled
		if not gui.Enabled then
			task.delay(4, function()
				gui.Enabled = true
			end)
		end
	end)

	local invite = choiceButton(7, "Invite", nil, nil)
	local inviting = false
	invite.Activated:Connect(function()
		if inviting then
			return
		end
		inviting = true
		-- PromptGameInvite must run in the click, before any yield, or the list never opens.
		local SocialService = game:GetService("SocialService")
		local options = Instance.new("ExperienceInviteOptions")
		options.PromptMessage = i18n.t("InvitePrompt", DefenseHud.locale())
		local sent = pcall(function()
			SocialService:PromptGameInvite(player, options)
		end)
		if not sent then
			DefenseHud.toast(i18n.t("InviteFallback", DefenseHud.locale()))
		end
		inviting = false
	end)

	local hint = Instance.new("TextLabel")
	hint.Name = "FriendJoin"
	hint.AnchorPoint = Vector2.new(0, 1)
	hint.Size = UDim2.new(0.62, 0, 0, 0)
	hint.AutomaticSize = Enum.AutomaticSize.Y
	hint.BackgroundTransparency = 1
	hint.TextColor3 = Color3.fromRGB(255, 255, 255)
	hint.TextStrokeTransparency = 0.45
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 13
	hint.TextWrapped = true
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextYAlignment = Enum.TextYAlignment.Bottom
	hint.AutoLocalize = false
	hint.Parent = gui

	local function placeHint()
		if hint.Parent ~= gui then
			return
		end
		local fit = gui:FindFirstChild("Fit")
		local scale = if fit and fit:IsA("UIScale") and fit.Scale > 0 then fit.Scale else 1
		local top = (row.AbsolutePosition.Y - gui.AbsolutePosition.Y) / scale
		hint.Position = UDim2.new(0.02, 0, 0, math.floor(top - 4))
	end

	local function paintChoices()
		local locale = DefenseHud.locale()
		for _, btn in choices do
			btn.Text = i18n.t(btn.Name, locale)
		end
		photo.Text = i18n.t("Photo", locale)
		invite.Text = i18n.f("Invite", locale, #Players:GetPlayers(), Balance.ServerCap)
		hint.Text = i18n.t("FriendJoin", locale)
		task.defer(placeHint)
	end
	paintChoices()
	player:GetAttributeChangedSignal("Locale"):Connect(paintChoices)
	Players.PlayerAdded:Connect(paintChoices)
	Players.PlayerRemoving:Connect(paintChoices)
	row:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeHint)
	row:GetPropertyChangedSignal("AbsolutePosition"):Connect(placeHint)
end

return GameFeel
