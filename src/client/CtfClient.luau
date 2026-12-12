--!strict
--[[
	CTF HUD — score, timer, phase, join / rematch (PT/EN).
	Kid-readable: color-split score, big timer, short how-to tip.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = require(Shared:WaitForChild("Config"))
local HudTheme = require(script.Parent.Hud.HudTheme)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local LocaleController = require(script.Parent.LocaleController)

local CtfClient = {}

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local scoreRedLabel: TextLabel? = nil
local scoreBlueLabel: TextLabel? = nil
local phaseLabel: TextLabel? = nil
local rosterLabel: TextLabel? = nil
local tipLabel: TextLabel? = nil
local toastLabel: TextLabel? = nil
local joinBtn: TextButton? = nil
local rematchBtn: TextButton? = nil
local hpLabel: TextLabel? = nil
local lastSnapshot: any = nil
local queued = false

local function t(key: string): string
	return i18n.t(key, LocaleController.get())
end

local function formatTime(seconds: number): string
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	return string.format("%d:%02d", m, s)
end

local function refreshCopy()
	if scoreRedLabel and lastSnapshot then
		scoreRedLabel.Text = string.format("%s\n%d", t("TeamRed"), lastSnapshot.scoreA or 0)
	elseif scoreRedLabel then
		scoreRedLabel.Text = string.format("%s\n0", t("TeamRed"))
	end
	if scoreBlueLabel and lastSnapshot then
		scoreBlueLabel.Text = string.format("%s\n%d", t("TeamBlue"), lastSnapshot.scoreB or 0)
	elseif scoreBlueLabel then
		scoreBlueLabel.Text = string.format("%s\n0", t("TeamBlue"))
	end

	if phaseLabel and lastSnapshot then
		local phase = lastSnapshot.phase
		local phaseText = t("CtfWaiting")
		if phase == "Countdown" then
			phaseText = string.format("%s %d", t("CtfCountdown"), lastSnapshot.timeLeft)
		elseif phase == "Active" then
			phaseText = string.format("%s  ·  %s %s", t("CtfActive"), t("TimeLeft"), formatTime(lastSnapshot.timeLeft))
		elseif phase == "RoundEnd" then
			phaseText = t("CtfRoundEnd")
		elseif queued then
			phaseText = t("CtfQueued")
		else
			phaseText = t("WaitingPlayers")
		end
		phaseLabel.Text = phaseText
	elseif phaseLabel then
		phaseLabel.Text = t("WaitingPlayers")
	end

	if rosterLabel then
		local maxP = (lastSnapshot and lastSnapshot.maxPerTeam) or Config.Teams.MaxPlayersPerTeam
		local a = (lastSnapshot and lastSnapshot.teamCountA) or 0
		local b = (lastSnapshot and lastSnapshot.teamCountB) or 0
		rosterLabel.Text = string.format(
			"%s  %d/%d  ·  %s  %d/%d",
			t("TeamRed"),
			a,
			maxP,
			t("TeamBlue"),
			b,
			maxP
		)
	end

	if tipLabel then
		local showTip = not lastSnapshot or lastSnapshot.phase == "Waiting" or queued
		tipLabel.Visible = showTip == true
		tipLabel.Text = t("CtfHowTo")
	end

	if joinBtn then
		joinBtn.Text = if queued then t("CtfLeave") else t("CtfJoin")
	end
	if rematchBtn then
		rematchBtn.Text = t("CtfRematch")
		local show = lastSnapshot and lastSnapshot.phase == "RoundEnd"
		rematchBtn.Visible = show == true
	end
end

local function showToast(key: string)
	if not toastLabel then
		return
	end
	toastLabel.Text = t(key)
	toastLabel.Visible = true
	task.delay(2.5, function()
		if toastLabel and toastLabel.Text == t(key) then
			toastLabel.Visible = false
		end
	end)
end

local function getRemote(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild(Remotes.Folder)
	local ev = folder:WaitForChild(name)
	assert(ev:IsA("RemoteEvent"))
	return ev
end

function CtfClient.mount(locale: string)
	local screen = Instance.new("ScreenGui")
	screen.Name = "CtfHud"
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player:WaitForChild("PlayerGui")
	gui = screen

	local panel = Instance.new("Frame")
	panel.Name = "ScorePanel"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 10)
	panel.Size = UDim2.fromOffset(520, 108)
	panel.BackgroundColor3 = HudTheme.Panel
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Parent = screen
	HudHelpers.corner(panel)
	HudHelpers.stroke(panel, HudTheme.Accent, 2)

	-- Split score: Red | Blue (kids parse colors faster than one string)
	local scoreRow = Instance.new("Frame")
	scoreRow.Name = "ScoreRow"
	scoreRow.BackgroundTransparency = 1
	scoreRow.Size = UDim2.new(1, -16, 0, 48)
	scoreRow.Position = UDim2.fromOffset(8, 8)
	scoreRow.Parent = panel

	local redBox = Instance.new("Frame")
	redBox.Name = "RedScore"
	redBox.Size = UDim2.new(0.48, 0, 1, 0)
	redBox.BackgroundColor3 = HudTheme.Accent
	redBox.BackgroundTransparency = 0.15
	redBox.BorderSizePixel = 0
	redBox.Parent = scoreRow
	HudHelpers.corner(redBox, 8)

	local red = Instance.new("TextLabel")
	red.BackgroundTransparency = 1
	red.Size = UDim2.fromScale(1, 1)
	red.Font = HudTheme.FontTitle
	red.TextSize = 16
	red.TextColor3 = HudTheme.Text
	red.Text = string.format("%s\n0", t("TeamRed"))
	red.Parent = redBox
	scoreRedLabel = red

	local blueBox = Instance.new("Frame")
	blueBox.Name = "BlueScore"
	blueBox.AnchorPoint = Vector2.new(1, 0)
	blueBox.Position = UDim2.fromScale(1, 0)
	blueBox.Size = UDim2.new(0.48, 0, 1, 0)
	blueBox.BackgroundColor3 = HudTheme.Blue
	blueBox.BackgroundTransparency = 0.15
	blueBox.BorderSizePixel = 0
	blueBox.Parent = scoreRow
	HudHelpers.corner(blueBox, 8)

	local blue = Instance.new("TextLabel")
	blue.BackgroundTransparency = 1
	blue.Size = UDim2.fromScale(1, 1)
	blue.Font = HudTheme.FontTitle
	blue.TextSize = 16
	blue.TextColor3 = HudTheme.Text
	blue.Text = string.format("%s\n0", t("TeamBlue"))
	blue.Parent = blueBox
	scoreBlueLabel = blue

	local vs = Instance.new("TextLabel")
	vs.BackgroundTransparency = 1
	vs.AnchorPoint = Vector2.new(0.5, 0.5)
	vs.Position = UDim2.fromScale(0.5, 0.5)
	vs.Size = UDim2.fromOffset(36, 28)
	vs.Font = HudTheme.FontTitle
	vs.TextSize = 14
	vs.TextColor3 = HudTheme.Muted
	vs.Text = t("CtfScore")
	vs.Parent = scoreRow

	local phase = Instance.new("TextLabel")
	phase.Name = "Phase"
	phase.BackgroundTransparency = 1
	phase.Size = UDim2.new(1, -16, 0, 22)
	phase.Position = UDim2.fromOffset(8, 58)
	phase.Font = HudTheme.FontBody
	phase.TextSize = HudTheme.BodySize
	phase.TextColor3 = HudTheme.Text
	phase.Text = t("WaitingPlayers")
	phase.TextXAlignment = Enum.TextXAlignment.Center
	phase.Parent = panel
	phaseLabel = phase

	local roster = Instance.new("TextLabel")
	roster.Name = "Roster"
	roster.BackgroundTransparency = 1
	roster.Size = UDim2.new(1, -16, 0, 20)
	roster.Position = UDim2.fromOffset(8, 80)
	roster.Font = HudTheme.FontSmall
	roster.TextSize = HudTheme.SmallSize
	roster.TextColor3 = HudTheme.Muted
	roster.Text = string.format(
		"%s  0/%d  ·  %s  0/%d",
		t("TeamRed"),
		Config.Teams.MaxPlayersPerTeam,
		t("TeamBlue"),
		Config.Teams.MaxPlayersPerTeam
	)
	roster.TextXAlignment = Enum.TextXAlignment.Center
	roster.Parent = panel
	rosterLabel = roster

	local tip = Instance.new("TextLabel")
	tip.Name = "HowTo"
	tip.AnchorPoint = Vector2.new(0.5, 0)
	tip.Position = UDim2.new(0.5, 0, 0, 126)
	tip.Size = UDim2.fromOffset(520, 34)
	tip.BackgroundColor3 = HudTheme.PanelSoft
	tip.BackgroundTransparency = 0.12
	tip.Font = HudTheme.FontSmall
	tip.TextSize = HudTheme.SmallSize
	tip.TextColor3 = HudTheme.Text
	tip.TextWrapped = true
	tip.Text = t("CtfHowTo")
	tip.Parent = screen
	HudHelpers.corner(tip, 8)
	HudHelpers.stroke(tip, HudTheme.Stroke, 1)
	local tipPad = Instance.new("UIPadding")
	tipPad.PaddingLeft = UDim.new(0, 10)
	tipPad.PaddingRight = UDim.new(0, 10)
	tipPad.Parent = tip
	tipLabel = tip

	local toast = Instance.new("TextLabel")
	toast.Name = "Toast"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 168)
	toast.Size = UDim2.fromOffset(380, 40)
	toast.BackgroundColor3 = HudTheme.Accent
	toast.BackgroundTransparency = 0.12
	toast.Font = HudTheme.FontTitle
	toast.TextSize = HudTheme.BodySize
	toast.TextColor3 = HudTheme.Text
	toast.Visible = false
	toast.Parent = screen
	HudHelpers.corner(toast, 8)
	toastLabel = toast

	local join = Instance.new("TextButton")
	join.Name = "Join"
	join.AnchorPoint = Vector2.new(1, 1)
	join.Position = UDim2.new(1, -16, 1, -16)
	join.Size = UDim2.fromOffset(220, 48)
	join.BackgroundColor3 = HudTheme.Accent
	join.Font = HudTheme.FontTitle
	join.TextSize = HudTheme.ButtonSize
	join.TextColor3 = HudTheme.Text
	join.Text = t("CtfJoin")
	join.AutoButtonColor = true
	join.Parent = screen
	HudHelpers.corner(join, HudTheme.ButtonCorner)
	HudHelpers.stroke(join, HudTheme.Stroke, 1)
	joinBtn = join

	local rematch = Instance.new("TextButton")
	rematch.Name = "Rematch"
	rematch.AnchorPoint = Vector2.new(1, 1)
	rematch.Position = UDim2.new(1, -16, 1, -72)
	rematch.Size = UDim2.fromOffset(220, 44)
	rematch.BackgroundColor3 = HudTheme.Blue
	rematch.Font = HudTheme.FontTitle
	rematch.TextSize = HudTheme.ButtonSize
	rematch.TextColor3 = HudTheme.Text
	rematch.Text = t("CtfRematch")
	rematch.Visible = false
	rematch.Parent = screen
	HudHelpers.corner(rematch, HudTheme.ButtonCorner)
	rematchBtn = rematch

	local hp = Instance.new("TextLabel")
	hp.Name = "Hp"
	hp.AnchorPoint = Vector2.new(0, 1)
	hp.Position = UDim2.new(0, 16, 1, -16)
	hp.Size = UDim2.fromOffset(200, 36)
	hp.BackgroundColor3 = HudTheme.Panel
	hp.BackgroundTransparency = 0.1
	hp.Font = HudTheme.FontTitle
	hp.TextSize = HudTheme.BodySize
	hp.TextColor3 = HudTheme.Text
	hp.Text = string.format("%s  100", t("PaintballHp"))
	hp.Parent = screen
	HudHelpers.corner(hp, 8)
	HudHelpers.stroke(hp, HudTheme.Stroke, 1)
	hpLabel = hp

	join.MouseButton1Click:Connect(function()
		if queued then
			getRemote(Remotes.CtfRequestLeave):FireServer()
		else
			getRemote(Remotes.CtfRequestJoin):FireServer()
		end
	end)
	rematch.MouseButton1Click:Connect(function()
		getRemote(Remotes.CtfRequestRematch):FireServer()
	end)

	getRemote(Remotes.CtfState).OnClientEvent:Connect(function(snap)
		lastSnapshot = snap
		queued = false
		if snap and snap.queuedUserIds then
			for _, id in snap.queuedUserIds do
				if id == player.UserId then
					queued = true
					break
				end
			end
		end
		refreshCopy()
	end)

	getRemote(Remotes.CtfToast).OnClientEvent:Connect(function(key)
		if typeof(key) == "string" then
			showToast(key)
		end
	end)

	getRemote(Remotes.PaintballStatus).OnClientEvent:Connect(function(status)
		if hpLabel and typeof(status) == "table" then
			local hpVal = status.hp or Config.Paintball.MaxHealth
			if status.spawnProtected then
				hpLabel.Text = string.format("%s  %d  ·  %s", t("PaintballHp"), hpVal, t("SpawnProtected"))
				hpLabel.TextColor3 = HudTheme.Blue
			elseif status.tagged then
				hpLabel.Text = string.format("%s  %d", t("PaintballHp"), hpVal)
				hpLabel.TextColor3 = HudTheme.Accent
			else
				hpLabel.Text = string.format("%s  %d", t("PaintballHp"), hpVal)
				hpLabel.TextColor3 = HudTheme.Text
			end
		end
	end)

	LocaleController.onChanged(function()
		refreshCopy()
		if hpLabel then
			local text = hpLabel.Text
			local num = string.match(text, "%d+")
			hpLabel.Text = string.format("%s  %s", t("PaintballHp"), num or "100")
		end
	end)

	print(string.format(
		"[CtfClient] %s | first to %d",
		t("CtfJoin"),
		Config.CTF.ScoreToWin
	))
	local _ = locale
end

return CtfClient
