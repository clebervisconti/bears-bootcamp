--!strict
--[[
	Hub UI — mission picker + objective / progression (PT/EN).
	Layout tuned for ~11-year-old readability: big buttons, clear steps.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MissionTypes = require(Shared:WaitForChild("Hub"):WaitForChild("MissionTypes"))
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local HudTheme = require(script.Parent.Hud.HudTheme)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local LocaleController = require(script.Parent.LocaleController)

local HubClient = {}

local player = Players.LocalPlayer
local rootFrame: Frame? = nil
local titleLabel: TextLabel? = nil
local welcomeLabel: TextLabel? = nil
local hintLabel: TextLabel? = nil
local progressLabel: TextLabel? = nil
local objectiveLabel: TextLabel? = nil
local descLabel: TextLabel? = nil
local missionButtons: { TextButton } = {}
local cancelBtn: TextButton? = nil
local lastState: any = nil

local function t(key: string): string
	return i18n.t(key, LocaleController.get())
end

local function getRemote(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(Remotes.Folder)
	local ev = folder:WaitForChild(name)
	assert(ev:IsA("RemoteEvent"))
	return ev
end

local function refresh()
	if titleLabel then
		titleLabel.Text = t("ModeHub")
	end
	if welcomeLabel then
		welcomeLabel.Text = t("HubWelcome")
	end
	if hintLabel then
		hintLabel.Text = t("HubHint")
	end
	if progressLabel and lastState and lastState.progression then
		progressLabel.Text = string.format(
			"%s %d   ·   %s %d",
			t("MissionsDone"),
			lastState.progression.missionsCompleted or 0,
			t("ProgressionTier"),
			lastState.progression.campusTier or 0
		)
	elseif progressLabel then
		progressLabel.Text = string.format("%s 0   ·   %s 0", t("MissionsDone"), t("ProgressionTier"))
	end

	local activeId = lastState and lastState.activeMissionId
	if descLabel then
		if activeId and lastState.activeDescKey then
			descLabel.Text = t(lastState.activeDescKey)
			descLabel.Visible = true
		elseif not activeId then
			descLabel.Text = t("SoloFriendly")
			descLabel.Visible = true
		else
			descLabel.Visible = false
		end
	end
	if objectiveLabel then
		if activeId and lastState.objectiveKey then
			local step = lastState.objectiveIndex or 1
			local total = lastState.objectiveCount or step
			local carryingNote = if lastState.carrying then (" · " .. t("CarryingPackage")) else ""
			objectiveLabel.Text = string.format(
				"%s %d/%d\n%s%s",
				t("MissionStep"),
				step,
				total,
				t(lastState.objectiveKey),
				carryingNote
			)
			objectiveLabel.Visible = true
		elseif activeId then
			objectiveLabel.Text = t("MissionProgress")
			objectiveLabel.Visible = true
		else
			objectiveLabel.Visible = false
		end
	end
	if cancelBtn then
		cancelBtn.Visible = activeId ~= nil
		cancelBtn.Text = t("MissionCancel")
	end
	for _, btn in missionButtons do
		local id = btn:GetAttribute("MissionId")
		local def = if typeof(id) == "string" then MissionTypes.get(id) else nil
		if def then
			btn.Text = t(def.titleKey)
			btn.Visible = activeId == nil
		end
	end
end

function HubClient.mount(locale: string)
	local screen = Instance.new("ScreenGui")
	screen.Name = "HubHud"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player:WaitForChild("PlayerGui")

	local panel = Instance.new("Frame")
	panel.Name = "HubPanel"
	panel.Position = UDim2.fromOffset(16, 12)
	panel.Size = UDim2.fromOffset(320, 300)
	panel.BackgroundColor3 = HudTheme.Panel
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Parent = screen
	HudHelpers.corner(panel)
	HudHelpers.stroke(panel, HudTheme.Stroke, 2)
	-- Red accent bar (school cue)
	local accent = Instance.new("Frame")
	accent.Name = "AccentBar"
	accent.Size = UDim2.new(1, 0, 0, 5)
	accent.BackgroundColor3 = HudTheme.Accent
	accent.BorderSizePixel = 0
	accent.Parent = panel
	rootFrame = panel

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -20, 0, 26)
	title.Position = UDim2.fromOffset(10, 12)
	title.Font = HudTheme.FontTitle
	title.TextSize = HudTheme.TitleSize
	title.TextColor3 = HudTheme.Accent
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = t("ModeHub")
	title.Parent = panel
	titleLabel = title

	local welcome = Instance.new("TextLabel")
	welcome.BackgroundTransparency = 1
	welcome.Size = UDim2.new(1, -20, 0, 40)
	welcome.Position = UDim2.fromOffset(10, 40)
	welcome.Font = HudTheme.FontBody
	welcome.TextSize = HudTheme.BodySize
	welcome.TextColor3 = HudTheme.Text
	welcome.TextWrapped = true
	welcome.TextXAlignment = Enum.TextXAlignment.Left
	welcome.TextYAlignment = Enum.TextYAlignment.Top
	welcome.Text = t("HubWelcome")
	welcome.Parent = panel
	welcomeLabel = welcome

	local hint = Instance.new("TextLabel")
	hint.BackgroundTransparency = 1
	hint.Size = UDim2.new(1, -20, 0, 20)
	hint.Position = UDim2.fromOffset(10, 82)
	hint.Font = HudTheme.FontSmall
	hint.TextSize = HudTheme.SmallSize
	hint.TextColor3 = HudTheme.Muted
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Text = t("HubHint")
	hint.Parent = panel
	hintLabel = hint

	local progress = Instance.new("TextLabel")
	progress.BackgroundTransparency = 1
	progress.Size = UDim2.new(1, -20, 0, 20)
	progress.Position = UDim2.fromOffset(10, 104)
	progress.Font = HudTheme.FontBody
	progress.TextSize = HudTheme.SmallSize
	progress.TextColor3 = HudTheme.Muted
	progress.TextXAlignment = Enum.TextXAlignment.Left
	progress.Text = ""
	progress.Parent = panel
	progressLabel = progress

	local desc = Instance.new("TextLabel")
	desc.BackgroundTransparency = 1
	desc.Size = UDim2.new(1, -20, 0, 34)
	desc.Position = UDim2.fromOffset(10, 126)
	desc.Font = HudTheme.FontSmall
	desc.TextSize = HudTheme.SmallSize
	desc.TextColor3 = HudTheme.Muted
	desc.TextWrapped = true
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextYAlignment = Enum.TextYAlignment.Top
	desc.Text = t("SoloFriendly")
	desc.Parent = panel
	descLabel = desc

	local objective = Instance.new("TextLabel")
	objective.BackgroundColor3 = HudTheme.PanelSoft
	objective.BackgroundTransparency = 0.15
	objective.Size = UDim2.new(1, -20, 0, 56)
	objective.Position = UDim2.fromOffset(10, 162)
	objective.Font = HudTheme.FontTitle
	objective.TextSize = HudTheme.BodySize
	objective.TextColor3 = HudTheme.Text
	objective.TextWrapped = true
	objective.TextXAlignment = Enum.TextXAlignment.Left
	objective.TextYAlignment = Enum.TextYAlignment.Center
	objective.Visible = false
	objective.Parent = panel
	HudHelpers.corner(objective, 8)
	HudHelpers.stroke(objective, HudTheme.Warn, 1.5)
	local objPad = Instance.new("UIPadding")
	objPad.PaddingLeft = UDim.new(0, 10)
	objPad.PaddingRight = UDim.new(0, 10)
	objPad.Parent = objective
	objectiveLabel = objective

	local listY = 228
	for i, mission in MissionTypes.Catalog do
		local btn = Instance.new("TextButton")
		btn.Name = "Mission_" .. mission.id
		btn:SetAttribute("MissionId", mission.id)
		btn.Size = UDim2.new(1, -20, 0, 40)
		btn.Position = UDim2.fromOffset(10, listY + (i - 1) * 46)
		btn.BackgroundColor3 = HudTheme.Accent
		btn.Font = HudTheme.FontTitle
		btn.TextSize = HudTheme.ButtonSize
		btn.TextColor3 = HudTheme.Text
		btn.Text = t(mission.titleKey)
		btn.AutoButtonColor = true
		btn.Parent = panel
		HudHelpers.corner(btn, HudTheme.ButtonCorner)
		HudHelpers.stroke(btn, HudTheme.Stroke, 1)
		btn.MouseButton1Click:Connect(function()
			getRemote(Remotes.HubStartMission):FireServer(mission.id)
		end)
		table.insert(missionButtons, btn)
	end

	panel.Size = UDim2.fromOffset(320, listY + #MissionTypes.Catalog * 46 + 56)

	local cancel = Instance.new("TextButton")
	cancel.Name = "Cancel"
	cancel.Size = UDim2.new(1, -20, 0, 36)
	cancel.Position = UDim2.new(0, 10, 1, -46)
	cancel.BackgroundColor3 = HudTheme.Stroke
	cancel.Font = HudTheme.FontBody
	cancel.TextSize = HudTheme.BodySize
	cancel.TextColor3 = HudTheme.Text
	cancel.Text = t("MissionCancel")
	cancel.Visible = false
	cancel.Parent = panel
	HudHelpers.corner(cancel, HudTheme.ButtonCorner)
	cancel.MouseButton1Click:Connect(function()
		getRemote(Remotes.HubCancelMission):FireServer()
	end)
	cancelBtn = cancel

	getRemote(Remotes.HubState).OnClientEvent:Connect(function(state)
		lastState = state
		refresh()
		if player:GetAttribute("InCtf") == true and rootFrame then
			rootFrame.Visible = false
		elseif rootFrame then
			rootFrame.Visible = true
		end
	end)

	getRemote(Remotes.HubMissionEvent).OnClientEvent:Connect(function(kind, payload)
		if kind == "Completed" then
			if objectiveLabel then
				objectiveLabel.Text = t("MissionComplete")
				objectiveLabel.TextColor3 = HudTheme.Success
				objectiveLabel.Visible = true
			end
		elseif kind == "ObjectiveDone" then
			if objectiveLabel then
				objectiveLabel.Text = t("ObjectiveComplete")
				objectiveLabel.TextColor3 = HudTheme.Text
				objectiveLabel.Visible = true
			end
		elseif kind == "Carrying" then
			-- Keep step line; append package note (avoid flicker overwrite)
			if objectiveLabel and lastState and lastState.objectiveKey then
				local step = lastState.objectiveIndex or 1
				local total = lastState.objectiveCount or step
				objectiveLabel.Text = string.format(
					"%s %d/%d\n%s · %s",
					t("MissionStep"),
					step,
					total,
					t(lastState.objectiveKey),
					t("CarryingPackage")
				)
				objectiveLabel.TextColor3 = HudTheme.Warn
				objectiveLabel.Visible = true
			elseif objectiveLabel then
				objectiveLabel.Text = t("CarryingPackage")
				objectiveLabel.TextColor3 = HudTheme.Warn
				objectiveLabel.Visible = true
			end
		elseif kind == "Objective" and typeof(payload) == "table" and payload.objectiveKey then
			if objectiveLabel then
				local step = payload.objectiveIndex or 1
				local total = payload.objectiveCount or step
				objectiveLabel.TextColor3 = HudTheme.Text
				objectiveLabel.Text = string.format(
					"%s %d/%d\n%s",
					t("MissionStep"),
					step,
					total,
					t(payload.objectiveKey)
				)
				objectiveLabel.TextColor3 = HudTheme.Text
				objectiveLabel.Visible = true
			end
		elseif kind == "Started" then
			if objectiveLabel then
				objectiveLabel.Text = t("MissionStart")
				objectiveLabel.TextColor3 = HudTheme.Text
				objectiveLabel.Visible = true
			end
		elseif kind == "Started" then
			if objectiveLabel then
				objectiveLabel.Text = t("MissionStart")
				objectiveLabel.TextColor3 = HudTheme.Text
				objectiveLabel.Visible = true
			end
		end
	end)

	player:GetAttributeChangedSignal("InCtf"):Connect(function()
		if rootFrame then
			rootFrame.Visible = player:GetAttribute("InCtf") ~= true
		end
	end)

	LocaleController.onChanged(function()
		refresh()
	end)

	refresh()
	print(string.format("[HubClient] %s (%d missions)", t("HubWelcome"), #MissionTypes.Catalog))
	local _ = locale
end

return HubClient
