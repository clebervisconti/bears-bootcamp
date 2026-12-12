--!strict
--[[
	Server-authoritative Capture the Flag.
	Pickup / drop / return / capture, score, longer round timer, rematch/queue hook.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Names = require(Shared:WaitForChild("Greybox"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))

local RemoteBootstrap = require(script.Parent.Parent.Remotes.RemoteBootstrap)
local BindToGreybox = require(script.Parent.Parent.Greybox.BindToGreybox)
local TeamService = require(script.Parent.Parent.Teams.TeamService)
local PaintballService = require(script.Parent.Parent.Tools.PaintballService)
local HubService = require(script.Parent.Parent.Hub.HubService)

type TeamId = "A" | "B"
type FlagState = "Home" | "Carried" | "Dropped"
type RoundPhase = "Waiting" | "Countdown" | "Active" | "RoundEnd"

type FlagRuntime = {
	teamId: TeamId,
	state: FlagState,
	carrierUserId: number?,
	part: BasePart,
	homeCFrame: CFrame,
	droppedAt: number?,
}

local CtfService = {}

local scoreA = 0
local scoreB = 0
local phase: RoundPhase = "Waiting"
local timeLeft = Config.CTF.RoundSeconds
local roundId = 0
local winner: TeamId? = nil
local queued: { [number]: boolean } = {}
local rematchVotes: { [number]: boolean } = {}
local flags: { [TeamId]: FlagRuntime } = {} :: any
local countdownLeft = 0

local function toastAll(key: string, payload: { [string]: any }?)
	RemoteBootstrap.get(Remotes.CtfToast):FireAllClients(key, payload or {})
end

local function toastPlayer(player: Player, key: string, payload: { [string]: any }?)
	RemoteBootstrap.get(Remotes.CtfToast):FireClient(player, key, payload or {})
end

local function queuedList(): { number }
	local list = {}
	for userId, on in queued do
		if on then
			table.insert(list, userId)
		end
	end
	return list
end

local function rematchCount(): number
	local n = 0
	for _, on in rematchVotes do
		if on then
			n += 1
		end
	end
	return n
end

local function queuedPlayers(): { Player }
	local list = {}
	for userId, on in queued do
		if on then
			local player = Players:GetPlayerByUserId(userId)
			if player then
				table.insert(list, player)
			end
		end
	end
	return list
end

local function queuedTeamCounts(): (number, number)
	local a, b = 0, 0
	for _, player in queuedPlayers() do
		local t = TeamService.getTeam(player)
		if t == "A" then
			a += 1
		elseif t == "B" then
			b += 1
		end
	end
	return a, b
end

local function snapshot()
	local flagSnaps = {}
	for _, flag in flags do
		table.insert(flagSnaps, {
			teamId = flag.teamId,
			state = flag.state,
			carrierUserId = flag.carrierUserId,
			position = flag.part.Position,
		})
	end
	local displayTime = timeLeft
	if phase == "Countdown" then
		displayTime = countdownLeft
	end
	local teamA, teamB = queuedTeamCounts()
	return {
		phase = phase,
		scoreA = scoreA,
		scoreB = scoreB,
		timeLeft = math.max(0, math.floor(displayTime)),
		roundId = roundId,
		flags = flagSnaps,
		queuedUserIds = queuedList(),
		winner = winner,
		rematchVotes = rematchCount(),
		teamCountA = teamA,
		teamCountB = teamB,
		maxPerTeam = Config.Teams.MaxPlayersPerTeam,
	}
end

local function broadcast()
	RemoteBootstrap.get(Remotes.CtfState):FireAllClients(snapshot())
end

local function ensureFlagBillboard(part: BasePart, teamId: TeamId)
	local existing = part:FindFirstChild("FlagClarity")
	if existing then
		existing:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "FlagClarity"
	bb.Size = UDim2.fromOffset(160, 36)
	bb.StudsOffset = Vector3.new(0, Config.CTF.FlagBillboardStuds, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 220
	bb.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.25
	label.BackgroundColor3 = Config.Colors.SchoolBlack
	label.TextColor3 = if teamId == "A" then Config.Colors.TeamA else Config.Colors.TeamB
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = if teamId == "A" then "FLAG A" else "FLAG B"
	label.Parent = bb
end

local function setFlagClarityLabel(flag: FlagRuntime)
	local bb = flag.part:FindFirstChild("FlagClarity")
	local label = bb and bb:FindFirstChild("Label")
	if not label or not label:IsA("TextLabel") then
		return
	end
	local teamTag = if flag.teamId == "A" then "A" else "B"
	if flag.state == "Home" then
		label.Text = "FLAG " .. teamTag
	elseif flag.state == "Carried" then
		label.Text = "TAKEN " .. teamTag
	else
		label.Text = "DROP " .. teamTag
	end
end

local function captureFanfare(position: Vector3, teamId: TeamId)
	-- Lightweight placeholder VFX (designer may replace); gameplay hook for capture juice
	local burst = Instance.new("Part")
	burst.Name = "CaptureFanfare"
	burst.Shape = Enum.PartType.Ball
	burst.Size = Vector3.new(4, 4, 4)
	burst.Anchored = true
	burst.CanCollide = false
	burst.Material = Enum.Material.Neon
	burst.Color = if teamId == "A" then Config.Colors.TeamA else Config.Colors.TeamB
	burst.Transparency = 0.2
	burst.Position = position
	burst.Parent = Workspace
	task.delay(0.85, function()
		burst:Destroy()
	end)
end

local function ensureFlagPart(teamId: TeamId, flagName: string): FlagRuntime
	local home = BindToGreybox.getFlagStandCFrame(teamId) or CFrame.new(0, 8, if teamId == "A" then 120 else -120)

	local existing = Workspace:FindFirstChild(flagName, true)
	local part: BasePart
	if existing and existing:IsA("BasePart") then
		part = existing
	else
		part = Instance.new("Part")
		part.Name = flagName
		part.Size = Vector3.new(1.4, 5, 0.35)
		part.Anchored = true
		part.CanCollide = false
		part.Material = Enum.Material.Neon
		part.Color = if teamId == "A" then Config.Colors.TeamA else Config.Colors.TeamB
		local campus = Workspace:FindFirstChild(Names.Root)
		part.Parent = if campus then campus else Workspace
	end

	part.CFrame = home
	part.Anchored = true
	ensureFlagBillboard(part, teamId)

	return {
		teamId = teamId,
		state = "Home",
		carrierUserId = nil,
		part = part,
		homeCFrame = home,
		droppedAt = nil,
	}
end

local function resetFlagsHome()
	for _, flag in flags do
		flag.state = "Home"
		flag.carrierUserId = nil
		flag.droppedAt = nil
		flag.part.Anchored = true
		flag.part.CFrame = flag.homeCFrame
		local campus = Workspace:FindFirstChild(Names.Root)
		flag.part.Parent = if campus then campus else Workspace
		setFlagClarityLabel(flag)
	end
end

local function setInCtf(player: Player, value: boolean)
	player:SetAttribute("InCtf", value)
end

local function teleportToSpawn(player: Player)
	local teamId = TeamService.getTeam(player) or "A"
	local cf = BindToGreybox.getSpawnCFrame(teamId)
	local character = player.Character
	if character and cf then
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.CFrame = cf
		end
	end
end

local function dropFlagFromCarrier(userId: number)
	for _, flag in flags do
		if flag.state == "Carried" and flag.carrierUserId == userId then
			flag.state = "Dropped"
			flag.carrierUserId = nil
			flag.droppedAt = os.clock()
			flag.part.Anchored = true
			local player = Players:GetPlayerByUserId(userId)
			local character = player and player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				flag.part.CFrame = CFrame.new(root.Position + Vector3.new(0, 2, 0))
			end
			setFlagClarityLabel(flag)
			toastAll("CtfDrop", { teamId = flag.teamId })
		end
	end
end

local function returnFlag(flag: FlagRuntime)
	flag.state = "Home"
	flag.carrierUserId = nil
	flag.droppedAt = nil
	flag.part.Anchored = true
	flag.part.CFrame = flag.homeCFrame
	setFlagClarityLabel(flag)
	toastAll("CtfReturn", { teamId = flag.teamId })
end

local function attachFlagVisual(flag: FlagRuntime, carrier: Player)
	local character = carrier.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	flag.part.Anchored = false
	flag.part.CanCollide = false
	flag.part.CFrame = root.CFrame * CFrame.new(0, 3, 1)
	local weld = flag.part:FindFirstChildOfClass("WeldConstraint")
	if weld then
		weld:Destroy()
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = root
	w.Part1 = flag.part
	w.Parent = flag.part
end

local function detachFlagVisual(flag: FlagRuntime)
	local weld = flag.part:FindFirstChildOfClass("WeldConstraint")
	if weld then
		weld:Destroy()
	end
	flag.part.Anchored = true
end

local function tryPickup(player: Player, flag: FlagRuntime)
	local teamId = TeamService.getTeam(player)
	if not teamId or phase ~= "Active" then
		return
	end
	if PaintballService.isTagged(player) then
		return
	end
	if flag.state == "Home" and flag.teamId == teamId then
		return -- can't pick own home flag
	end
	if flag.state == "Carried" then
		return
	end

	-- Own dropped flag → return
	if flag.state == "Dropped" and flag.teamId == teamId then
		detachFlagVisual(flag)
		returnFlag(flag)
		broadcast()
		return
	end

	-- Enemy flag (home or dropped) → carry
	if flag.teamId ~= teamId then
		-- One flag at a time
		for _, other in flags do
			if other.carrierUserId == player.UserId then
				return
			end
		end
		flag.state = "Carried"
		flag.carrierUserId = player.UserId
		flag.droppedAt = nil
		attachFlagVisual(flag, player)
		setFlagClarityLabel(flag)
		toastAll("CtfPickup", { teamId = flag.teamId, carrier = player.Name })
		toastPlayer(player, "CtfCarrying", {})
		broadcast()
	end
end

local function tryCapture(player: Player)
	local teamId = TeamService.getTeam(player)
	if not teamId or phase ~= "Active" then
		return
	end
	local enemyId: TeamId = if teamId == "A" then "B" else "A"
	local enemyFlag = flags[enemyId]
	if not enemyFlag or enemyFlag.state ~= "Carried" or enemyFlag.carrierUserId ~= player.UserId then
		return
	end
	local ownFlag = flags[teamId]
	if not ownFlag or ownFlag.state ~= "Home" then
		return -- classic CTF: own flag must be home
	end
	local baseName = if teamId == "A" then Names.CTF.BaseFloorA else Names.CTF.BaseFloorB
	local character = player.Character
	if not character or not BindToGreybox.isNear(character, baseName, Config.CTF.CaptureRadius) then
		return
	end

	local capturePos = enemyFlag.part.Position
	detachFlagVisual(enemyFlag)
	enemyFlag.state = "Home"
	enemyFlag.carrierUserId = nil
	enemyFlag.part.CFrame = enemyFlag.homeCFrame
	enemyFlag.part.Anchored = true
	setFlagClarityLabel(enemyFlag)

	if teamId == "A" then
		scoreA += 1
	else
		scoreB += 1
	end
	captureFanfare(capturePos, teamId)
	toastAll("CtfCapture", { teamId = teamId, scoreA = scoreA, scoreB = scoreB })
	toastAll("CtfCaptureFanfare", { teamId = teamId })
	print(string.format("[CTF] Capture by %s — A:%d B:%d", teamId, scoreA, scoreB))

	if scoreA >= Config.CTF.ScoreToWin or scoreB >= Config.CTF.ScoreToWin then
		CtfService.endRound(if scoreA > scoreB then "A" elseif scoreB > scoreA then "B" else nil)
	else
		broadcast()
	end
end

local function updateCarriedFlagPositions()
	for _, flag in flags do
		if flag.state == "Carried" and flag.carrierUserId then
			local player = Players:GetPlayerByUserId(flag.carrierUserId)
			if not player or not player.Character then
				dropFlagFromCarrier(flag.carrierUserId)
			end
		elseif flag.state == "Dropped" and flag.droppedAt then
			if os.clock() - flag.droppedAt >= Config.CTF.FlagReturnSeconds then
				returnFlag(flag)
			end
		end
	end
end

local function queueCount(): number
	return #queuedList()
end

local function canStart(): boolean
	if Config.CTF.AllowThinLobbyStart then
		return queueCount() >= Config.CTF.MinPlayersToStart
	end
	local a, b = 0, 0
	for userId, on in queued do
		if on then
			local player = Players:GetPlayerByUserId(userId)
			if player then
				local t = TeamService.getTeam(player)
				if t == "A" then
					a += 1
				elseif t == "B" then
					b += 1
				end
			end
		end
	end
	return TeamService.rosterValid() and a >= 1 and b >= 1
end

function CtfService.getPhase(): string
	return phase
end

function CtfService.getScore(): (number, number)
	return scoreA, scoreB
end

function CtfService.isCombatActive(): boolean
	return phase == "Active"
end

function CtfService.endRound(win: TeamId?)
	phase = "RoundEnd"
	winner = win
	if not win then
		if scoreA > scoreB then
			winner = "A"
		elseif scoreB > scoreA then
			winner = "B"
		end
	end
	toastAll("CtfRoundEnd", { winner = winner, scoreA = scoreA, scoreB = scoreB })

	for _, player in Players:GetPlayers() do
		if queued[player.UserId] then
			PaintballService.stripBlaster(player)
			local t = TeamService.getTeam(player)
			if winner == nil then
				toastPlayer(player, "CtfTie", {})
			elseif t == winner then
				toastPlayer(player, "CtfYouWin", {})
			else
				toastPlayer(player, "CtfYouLose", {})
			end
		end
	end

	resetFlagsHome()
	rematchVotes = {}
	broadcast()
end

function CtfService.beginCountdown()
	if phase ~= "Waiting" then
		return
	end
	phase = "Countdown"
	countdownLeft = Config.CTF.CountdownSeconds
	roundId += 1
	scoreA = 0
	scoreB = 0
	winner = nil
	resetFlagsHome()
	toastAll("CtfCountdown", { seconds = countdownLeft })
	broadcast()
end

function CtfService.beginActive()
	phase = "Active"
	timeLeft = Config.CTF.RoundSeconds
	-- Re-seat queued roster so 2–4 parties land balanced before the whistle
	TeamService.rebalancePlayers(queuedPlayers())
	for userId, on in queued do
		if on then
			local player = Players:GetPlayerByUserId(userId)
			if player then
				HubService.cancelMission(player)
				setInCtf(player, true)
				teleportToSpawn(player)
				PaintballService.resetHealth(player)
				PaintballService.giveBlaster(player)
				PaintballService.grantSpawnProtection(player)
			end
		end
	end
	toastAll("CtfActive", {})
	toastAll("CtfHowTo", {})
	broadcast()
end

local function returnPlayerToHub(player: Player)
	PaintballService.stripBlaster(player)
	setInCtf(player, false)
	local hub = BindToGreybox.getHubSpawnCFrame()
	local character = player.Character
	if character and hub then
		local hrp = character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			hrp.CFrame = hub
		end
	end
end

function CtfService.resetToWaiting()
	phase = "Waiting"
	timeLeft = Config.CTF.RoundSeconds
	winner = nil
	rematchVotes = {}
	resetFlagsHome()
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InCtf") then
			returnPlayerToHub(player)
		end
	end
	broadcast()
end

function CtfService.requestJoin(player: Player)
	if phase == "Countdown" or phase == "Active" then
		toastPlayer(player, "CtfMatchInProgress", {})
		return
	end
	if phase ~= "Waiting" and phase ~= "RoundEnd" then
		return
	end
	local maxP = Config.Teams.MaxPlayersPerTeam
	local players = queuedPlayers()
	if not queued[player.UserId] then
		if #players >= maxP * 2 then
			toastPlayer(player, "CtfQueueFull", {})
			return
		end
		table.insert(players, player)
	end
	if not TeamService.rebalancePlayers(players) then
		toastPlayer(player, "CtfQueueFull", {})
		return
	end
	local teamId = TeamService.getTeam(player)
	if teamId then
		local onTeam = TeamService.countQueuedOnTeam(players, teamId)
		if onTeam > maxP then
			toastPlayer(player, "CtfTeamFull", {})
			return
		end
	end
	queued[player.UserId] = true
	toastPlayer(player, "CtfQueued", {})
	-- Honest solo messaging: no CTF bots — thin lobby is practice; real fun needs a friend
	if #queuedPlayers() <= 1 then
		toastPlayer(player, "CtfNeedFriend", {})
	else
		toastPlayer(player, "WaitingPlayers", {})
	end
	broadcast()
	if phase == "Waiting" and canStart() then
		CtfService.beginCountdown()
	end
end

function CtfService.requestLeave(player: Player)
	queued[player.UserId] = nil
	rematchVotes[player.UserId] = nil
	if player:GetAttribute("InCtf") then
		dropFlagFromCarrier(player.UserId)
		PaintballService.resetHealth(player)
		returnPlayerToHub(player)
		toastPlayer(player, "CtfReturnedHub", {})
	end
	broadcast()
end

function CtfService.requestRematch(player: Player)
	if phase ~= "RoundEnd" then
		return
	end
	if not queued[player.UserId] then
		queued[player.UserId] = true
	end
	rematchVotes[player.UserId] = true
	broadcast()
	local needed = math.max(1, math.ceil(queueCount() / 2))
	if rematchCount() >= needed then
		CtfService.resetToWaiting()
		-- Keep queue; auto-start next
		if canStart() then
			CtfService.beginCountdown()
		end
	end
end

local function tickGameplay(dt: number)
	if phase == "Countdown" then
		countdownLeft -= dt
		if countdownLeft <= 0 then
			CtfService.beginActive()
		else
			-- light broadcast every ~1s handled below
		end
		return
	end

	if phase == "Active" then
		timeLeft -= dt
		updateCarriedFlagPositions()

		for _, player in Players:GetPlayers() do
			if queued[player.UserId] and not PaintballService.isTagged(player) then
				local character = player.Character
				if character then
					for teamId, flag in flags do
						if flag.state == "Home" then
							local stand = if teamId == "A" then Names.CTF.FlagStandA else Names.CTF.FlagStandB
							if BindToGreybox.isNear(character, stand, Config.CTF.FlagPickupRadius) then
								tryPickup(player, flag)
							end
						elseif flag.state == "Dropped" then
							if (character:GetPivot().Position - flag.part.Position).Magnitude <= Config.CTF.FlagPickupRadius then
								tryPickup(player, flag)
							end
						end
					end
					tryCapture(player)
				end
			end
		end

		if timeLeft <= 0 then
			CtfService.endRound(nil)
		end
	end
end

function CtfService.init()
	flags.A = ensureFlagPart("A", Names.CTF.FlagA)
	flags.B = ensureFlagPart("B", Names.CTF.FlagB)
	resetFlagsHome()

	PaintballService.setTaggedHook(function(player)
		dropFlagFromCarrier(player.UserId)
		broadcast()
	end)
	PaintballService.setCombatActivePredicate(function()
		return CtfService.isCombatActive()
	end)

	RemoteBootstrap.get(Remotes.CtfRequestJoin).OnServerEvent:Connect(function(player)
		CtfService.requestJoin(player)
	end)
	RemoteBootstrap.get(Remotes.CtfRequestLeave).OnServerEvent:Connect(function(player)
		CtfService.requestLeave(player)
	end)
	RemoteBootstrap.get(Remotes.CtfRequestRematch).OnServerEvent:Connect(function(player)
		CtfService.requestRematch(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		dropFlagFromCarrier(player.UserId)
		queued[player.UserId] = nil
		rematchVotes[player.UserId] = nil
		setInCtf(player, false)
		broadcast()
	end)

	-- Touch pads for queue / rematch (dedicated queue pad; ProgressionPad only if not on a mission)
	local function hookQueue(pad: BasePart?, requireNoMission: boolean)
		if not pad then
			return
		end
		pad.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			if not player or queued[player.UserId] or phase ~= "Waiting" then
				return
			end
			if requireNoMission and HubService.getActiveMissionId(player) then
				return
			end
			CtfService.requestJoin(player)
		end)
	end
	hookQueue(BindToGreybox.getPart(Names.CTF.QueuePad), false)
	hookQueue(BindToGreybox.getPart(Names.MissionHub.ProgressionPad), true)
	local rematchPad = BindToGreybox.getPart(Names.CTF.RematchPad)
	if rematchPad then
		rematchPad.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			if player and phase == "RoundEnd" then
				CtfService.requestRematch(player)
			end
		end)
	end

	local broadcastAcc = 0
	local gameplayAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		gameplayAcc += dt
		if gameplayAcc >= 0.15 then
			tickGameplay(gameplayAcc)
			gameplayAcc = 0
		end
		broadcastAcc += dt
		if broadcastAcc >= 1 then
			broadcastAcc = 0
			if phase ~= "Waiting" or queueCount() > 0 then
				broadcast()
			end
		end
	end)

	broadcast()
	print(string.format(
		"[CTF] Ready — win at %d, round %ds — %s",
		Config.CTF.ScoreToWin,
		Config.CTF.RoundSeconds,
		i18n.t("CtfJoin")
	))
end

-- Public stub API kept
function CtfService.recordCapture(teamId: string)
	if teamId == "A" then
		scoreA += 1
	elseif teamId == "B" then
		scoreB += 1
	end
	if scoreA >= Config.CTF.ScoreToWin or scoreB >= Config.CTF.ScoreToWin then
		CtfService.endRound(if scoreA > scoreB then "A" else "B")
	else
		broadcast()
	end
end

function CtfService.resetRound()
	CtfService.resetToWaiting()
	scoreA = 0
	scoreB = 0
end

return CtfService
