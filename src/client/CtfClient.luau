--!strict
--[[
	CTF HUD — score, timer, phase, join / rematch buttons (PT/EN).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = require(Shared:WaitForChild("Config"))
local HudTheme = require(script.Parent.Hud.HudTheme)
local LocaleController = require(script.Parent.LocaleController)

local CtfClient = {}

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local scoreLabel: TextLabel? = nil
local phaseLabel: TextLabel? = nil
local rosterLabel: TextLabel? = nil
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
	if phaseLabel and lastSnapshot then
		local phase = lastSnapshot.phase
		local phaseText = t("CtfWaiting")
		if phase == "Countdown" then
			phaseText = string.format("%s %d", t("CtfCountdown"), lastSnapshot.timeLeft)
		elseif phase == "Active" then
			phaseText = string.format("%s · %s %s", t("CtfActive"), t("TimeLeft"), formatTime(lastSnapshot.timeLeft))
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
	if scoreLabel and lastSnapshot then
		scoreLabel.Text = string.format(
			"%s  %s %d  —  %d %s",
			t("CtfScore"),
			t("TeamRed"),
			lastSnapshot.scoreA or 0,
			lastSnapshot.scoreB or 0,
			t("TeamBlue")
		)
	end
	if rosterLabel then
		local maxP = (lastSnapshot and lastSnapshot.maxPerTeam) or Config.Teams.MaxPlayersPerTeam
		local a = (lastSnapshot and lastSnapshot.teamCountA) or 0
		local b = (lastSnapshot and lastSnapshot.teamCountB) or 0
		rosterLabel.Text = string.format(
			"%s  %s %d/%d · %s %d/%d",
			t("TeamRoster"),
			t("TeamRed"),
			a,
			maxP,
			t("TeamBlue"),
			b,
			maxP
		)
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
	panel.Position = UDim2.new(0.5, 0, 0, 12)
	panel.Size = UDim2.fromOffset(460, 92)
	panel.BackgroundColor3 = HudTheme.Panel
	panel.BackgroundTransparency = 0.15
	panel.BorderSizePixel = 0
	panel.Parent = screen
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Color = HudTheme.Accent
	stroke.Thickness = 1.5
	stroke.Parent = panel

	local score = Instance.new("TextLabel")
	score.Name = "Score"
	score.BackgroundTransparency = 1
	score.Size = UDim2.new(1, -16, 0, 28)
	score.Position = UDim2.fromOffset(8, 8)
	score.Font = Enum.Font.GothamBold
	score.TextSize = 18
	score.TextColor3 = HudTheme.Text
	score.Text = t("CtfScore")
	score.TextXAlignment = Enum.TextXAlignment.Center
	score.Parent = panel
	scoreLabel = score

	local phase = Instance.new("TextLabel")
	phase.Name = "Phase"
	phase.BackgroundTransparency = 1
	phase.Size = UDim2.new(1, -16, 0, 22)
	phase.Position = UDim2.fromOffset(8, 36)
	phase.Font = Enum.Font.Gotham
	phase.TextSize = 13
	phase.TextColor3 = HudTheme.Muted
	phase.Text = t("WaitingPlayers")
	phase.TextXAlignment = Enum.TextXAlignment.Center
	phase.Parent = panel
	phaseLabel = phase

	local roster = Instance.new("TextLabel")
	roster.Name = "Roster"
	roster.BackgroundTransparency = 1
	roster.Size = UDim2.new(1, -16, 0, 22)
	roster.Position = UDim2.fromOffset(8, 60)
	roster.Font = Enum.Font.GothamBold
	roster.TextSize = 13
	roster.TextColor3 = HudTheme.Text
	roster.Text = string.format(
		"%s  %s 0/%d · %s 0/%d",
		t("TeamRoster"),
		t("TeamRed"),
		Config.Teams.MaxPlayersPerTeam,
		t("TeamBlue"),
		Config.Teams.MaxPlayersPerTeam
	)
	roster.TextXAlignment = Enum.TextXAlignment.Center
	roster.Parent = panel
	rosterLabel = roster

	local toast = Instance.new("TextLabel")
	toast.Name = "Toast"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 116)
	toast.Size = UDim2.fromOffset(360, 36)
	toast.BackgroundColor3 = HudTheme.Accent
	toast.BackgroundTransparency = 0.2
	toast.Font = Enum.Font.GothamBold
	toast.TextSize = 16
	toast.TextColor3 = HudTheme.Text
	toast.Visible = false
	toast.Parent = screen
	local toastCorner = Instance.new("UICorner")
	toastCorner.CornerRadius = UDim.new(0, 6)
	toastCorner.Parent = toast
	toastLabel = toast

	local join = Instance.new("TextButton")
	join.Name = "Join"
	join.AnchorPoint = Vector2.new(1, 1)
	join.Position = UDim2.new(1, -16, 1, -16)
	join.Size = UDim2.fromOffset(200, 44)
	join.BackgroundColor3 = HudTheme.Accent
	join.Font = Enum.Font.GothamBold
	join.TextSize = 16
	join.TextColor3 = HudTheme.Text
	join.Text = t("CtfJoin")
	join.AutoButtonColor = true
	join.Parent = screen
	local joinCorner = Instance.new("UICorner")
	joinCorner.CornerRadius = UDim.new(0, 8)
	joinCorner.Parent = join
	joinBtn = join

	local rematch = Instance.new("TextButton")
	rematch.Name = "Rematch"
	rematch.AnchorPoint = Vector2.new(1, 1)
	rematch.Position = UDim2.new(1, -16, 1, -68)
	rematch.Size = UDim2.fromOffset(200, 40)
	rematch.BackgroundColor3 = HudTheme.Blue
	rematch.Font = Enum.Font.GothamBold
	rematch.TextSize = 15
	rematch.TextColor3 = HudTheme.Text
	rematch.Text = t("CtfRematch")
	rematch.Visible = false
	rematch.Parent = screen
	local rematchCorner = Instance.new("UICorner")
	rematchCorner.CornerRadius = UDim.new(0, 8)
	rematchCorner.Parent = rematch
	rematchBtn = rematch

	local hp = Instance.new("TextLabel")
	hp.Name = "Hp"
	hp.AnchorPoint = Vector2.new(0, 1)
	hp.Position = UDim2.new(0, 16, 1, -16)
	hp.Size = UDim2.fromOffset(160, 28)
	hp.BackgroundColor3 = HudTheme.Panel
	hp.BackgroundTransparency = 0.2
	hp.Font = Enum.Font.GothamBold
	hp.TextSize = 14
	hp.TextColor3 = HudTheme.Text
	hp.Text = string.format("%s 100", t("PaintballHp"))
	hp.Parent = screen
	local hpCorner = Instance.new("UICorner")
	hpCorner.CornerRadius = UDim.new(0, 6)
	hpCorner.Parent = hp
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
		-- During countdown, show countdown seconds in phase via timeLeft abuse — server still sends RoundSeconds once Active.
		if snap and snap.phase == "Countdown" then
			-- keep timeLeft as-is; server broadcasts each second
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
				hpLabel.Text = string.format("%s %d · %s", t("PaintballHp"), hpVal, t("SpawnProtected"))
				hpLabel.TextColor3 = HudTheme.Blue
			elseif status.tagged then
				hpLabel.Text = string.format("%s %d", t("PaintballHp"), hpVal)
				hpLabel.TextColor3 = HudTheme.Accent
			else
				hpLabel.Text = string.format("%s %d", t("PaintballHp"), hpVal)
				hpLabel.TextColor3 = HudTheme.Text
			end
		end
	end)

	LocaleController.onChanged(function()
		refreshCopy()
		if hpLabel then
			local text = hpLabel.Text
			local num = string.match(text, "%d+")
			hpLabel.Text = string.format("%s %s", t("PaintballHp"), num or "100")
		end
	end)

	print(string.format(
		"[CtfClient] %s | first to %d",
		t("CtfJoin"),
		Config.CTF.ScoreToWin
	))
	-- silence unused locale param (resolved via LocaleController)
	local _ = locale
end

return CtfClient
