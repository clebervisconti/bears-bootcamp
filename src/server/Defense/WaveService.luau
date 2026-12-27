--!strict
--[[
	Three school waves. The clock only releases zombies. It never ends the night by itself.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local PauseService = require(script.Parent.PauseService)
local PlayerState = require(script.Parent.PlayerState)
local SchoolBuilder = require(script.Parent.Parent.School.SchoolBuilder)
local ChurchBuilder = require(script.Parent.Parent.Church.ChurchBuilder)
local CityBuilder = require(script.Parent.Parent.City.CityBuilder)
local CrateService = require(script.Parent.CrateService)
local Toast = require(script.Parent.Toast)
local WeekService = require(script.Parent.WeekService)
local ZombieService = require(script.Parent.ZombieService)

local WaveService = {}

local stateFolder: Folder
local phase = "build"
local wave = 1
local shownQuota = 0
local releasedCount = 0
local generation = 0
local failed = false
local running = false
local trophyHp = Balance.TrophyHealth
local trophyClean = true
local holding: { [Player]: number } = {}
local alarmOn = false
local site = "school"
local schoolHeld = false

local function nightProfile(): any
	if site == "yard" then
		return Balance.Yard
	end
	if site == "church" then
		return Balance.Church
	end
	return nil
end

local function folder(): Folder
	if stateFolder and stateFolder.Parent then
		return stateFolder
	end
	local existing = ReplicatedStorage:FindFirstChild(Names.State)
	if existing and existing:IsA("Folder") then
		stateFolder = existing
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = Names.State
	created.Parent = ReplicatedStorage
	stateFolder = created
	return created
end

local function skipProgress(): (number, number)
	local present = 0
	local got = 0
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local rec = PlayerState.get(player)
		if rec and not rec.finished then
			present += 1
			local startedHold = holding[player]
			if startedHold and now - startedHold >= Balance.HoldSkip then
				got += 1
			end
		else
			holding[player] = nil
		end
	end
	local need = if present <= 1 then math.max(present, 1) else present - 1
	return got, need
end

local function publish(clockLeft: number, releasing: boolean, banner: string)
	local node = folder()
	node:SetAttribute("Phase", phase)
	node:SetAttribute("Wave", wave)
	node:SetAttribute("Clock", math.max(0, math.ceil(clockLeft)))
	node:SetAttribute("Remaining", if phase == "wave" then ZombieService.remaining() else 0)
	node:SetAttribute("Queued", if phase == "wave" then ZombieService.queued() else 0)
	node:SetAttribute("Quota", shownQuota)
	-- Zombies still to beat this wave: not yet out, plus walking (HUD "X left").
	node:SetAttribute(
		"Left",
		if phase == "wave"
			then math.max(0, shownQuota - releasedCount) + ZombieService.remaining()
			else 0
	)
	node:SetAttribute("Releasing", releasing)
	node:SetAttribute("Banner", banner)
	local readyGot, readyNeed = PlayerState.readyTally()
	local skipGot, skipNeed = skipProgress()
	node:SetAttribute("ReadyGot", readyGot)
	node:SetAttribute("ReadyNeed", readyNeed)
	node:SetAttribute("SkipGot", skipGot)
	node:SetAttribute("SkipNeed", skipNeed)
	node:SetAttribute("TrophyHealth", trophyHp)
	node:SetAttribute("TrophyMax", Balance.TrophyHealth)
	node:SetAttribute("TrophyClean", trophyClean)
	node:SetAttribute("TrophyAlarm", alarmOn)
	node:SetAttribute("Site", site)
	node:SetAttribute("Night", if site == "yard" then 2 else 1)
	node:SetAttribute("SchoolHeld", schoolHeld)
end

function WaveService.phase(): string
	return phase
end

function WaveService.wave(): number
	return wave
end

function WaveService.starterJoin(): boolean
	return phase == "build" or phase == "break"
end

local function waitClock(gen: number, seconds: number, banner: string): boolean
	local left = seconds
	while left > 0 do
		if gen ~= generation or failed then
			return false
		end
		if PlayerState.allReady() then
			return true
		end
		local skipGot, skipNeed = skipProgress()
		if skipNeed > 0 and skipGot >= skipNeed then
			return true
		end
		publish(left, false, banner)
		task.wait(0.25)
		if not PauseService.frozen() then
			left -= 0.25
		end
	end
	return gen == generation and not failed
end

local function runWave(gen: number, index: number)
	wave = index
	phase = "wave"
	table.clear(holding)
	trophyClean = true
	PlayerState.clearReady()
	if index == 2 then
		folder():SetAttribute("KingWarn", os.clock())
	end
	local count = math.max(1, PlayerState.playerCount())
	local extra = nightProfile()
	local quota = if extra
		then math.max(1, count) * (extra.WaveMultiplier[index] or 5)
		else Balance.quota(count, index)
	shownQuota = quota
	local call = if extra
		then Balance.rollCallWeights(quota, extra.WaveMix[index])
		else Balance.rollCall(quota, index)
	local clockSeconds = if extra then extra.Clock.Wave[index] else Balance.Clock.Wave[index]
	-- Zombies come in groups of 3 to 5, not one at a time (QA M4).
	local groups = math.max(1, math.ceil(quota / 4))
	local interval = math.min(14, clockSeconds * 0.6 / groups)
	local released = 0
	releasedCount = 0
	local nextAt = os.clock()
	local left = clockSeconds
	-- Wave 1 on the school: one zombie first, and it cannot hurt during the lesson.
	local lesson = index == 1 and extra == nil
	local lessonEnd = if lesson
		then game:GetService("Workspace"):GetServerTimeNow() + Balance.Wave1Lesson
		else 0
	if lesson then
		folder():SetAttribute("LessonUntil", lessonEnd)
	end
	folder():SetAttribute("Quota", quota)
	print(string.format("[Bears Bootcamp] wave %d quota %d", index, quota))
	task.spawn(function()
		local sound = Instance.new("Sound")
		sound.Name = "WaveBeep"
		sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		sound.Volume = 0.4
		sound.Parent = game:GetService("SoundService")
		sound:Play()
		task.delay(1.2, function()
			sound:Destroy()
		end)
	end)
	while gen == generation and not failed and released < quota and left > 0 do
		if PauseService.frozen() then
			publish(left, true, "Arriving")
			task.wait(0.2)
			nextAt += 0.2
			continue
		end
		local nowServer = game:GetService("Workspace"):GetServerTimeNow()
		if lesson and nowServer >= lessonEnd then
			folder():SetAttribute("LessonUntil", 0)
			lesson = false
			nextAt = os.clock()
		end
		if os.clock() >= nextAt then
			local teaching = lesson and nowServer < lessonEnd
			local room = quota - released
			local batch = if teaching
				then (if released < 1 then 1 else 0)
				else math.min(room, math.random(3, 5))
			for _ = 1, batch do
				released += 1
				releasedCount = released
				local kind = call[released] or "Zombie"
				ZombieService.enqueue(kind, index)
			end
			if batch > 0 then
				nextAt += interval
			end
			if
				index == 3
				and released >= math.ceil(quota / 2)
				and folder():GetAttribute("AmmoDrop") ~= true
			then
				folder():SetAttribute("AmmoDrop", true)
				for _, player in game:GetService("Players"):GetPlayers() do
					PlayerState.addAmmo(player, "Pistol", 12)
					PlayerState.addAmmo(player, "Pump", 4)
				end
			end
		end
		if released == quota and ZombieService.remaining() == 0 then
			break
		end
		publish(left, true, "Arriving")
		task.wait(0.2)
		if not PauseService.frozen() then
			left -= 0.2
		end
	end
	while gen == generation and not failed and ZombieService.remaining() > 0 do
		publish(0, false, "Finish")
		task.wait(0.25)
	end
	if gen ~= generation or failed or not PlayerState.someoneHolding() then
		return
	end
	local pay = if extra then (extra.WavePay[index] or 0) else (Balance.WavePay[index] or 0)
	local paid = PlayerState.payWave(pay, trophyClean)
	Toast.all("WavePay", paid)
	if trophyClean then
		Toast.all("CleanWave")
	end
	print(
		string.format(
			"[Bears Bootcamp] wave %d clear +%d clean %s",
			index,
			paid,
			tostring(trophyClean)
		)
	)
end

local function loop(gen: number)
	phase = "build"
	wave = 1
	shownQuota = 0
	failed = false
	trophyHp = Balance.TrophyHealth
	trophyClean = true
	alarmOn = false
	table.clear(holding)
	folder():SetAttribute("AmmoDrop", false)
	PlayerState.beginAttempt()
	PlayerState.clearReady()
	local extra = nightProfile()
	if site == "church" then
		ChurchBuilder.build()
		ZombieService.setSite("church")
	else
		SchoolBuilder.build()
		CityBuilder.ensure()
		ZombieService.setSite("school")
	end
	CrateService.ensure()
	PlayerState.gather(site)
	ZombieService.clear()
	local opening = if extra then extra.Clock.Opening else Balance.Clock.Opening
	local openBanner = if site == "yard"
		then "YardNight"
		elseif site == "church" then "ChurchNight"
		else "Hold"
	publish(opening, false, openBanner)
	print("[Bears Bootcamp] opening build " .. site)
	waitClock(gen, opening, openBanner)
	if gen ~= generation or failed then
		return
	end
	for index = 1, 3 do
		runWave(gen, index)
		if gen ~= generation or failed or not PlayerState.someoneHolding() then
			return
		end
		if index < 3 then
			phase = "break"
			PlayerState.restoreAll()
			CityBuilder.refill()
			PlayerState.clearReady()
			local breakFor = if nightProfile()
				then nightProfile().Clock.Break
				else Balance.Clock.Break
			publish(breakFor, false, "BreakTime")
			waitClock(gen, breakFor, "BreakTime")
			if gen ~= generation or failed then
				return
			end
		end
	end
	if gen ~= generation or failed or not PlayerState.someoneHolding() then
		return
	end
	phase = "clear"
	for _, player in Players:GetPlayers() do
		WeekService.markTutorial(player)
	end
	local payout = if nightProfile() then nightProfile().PlacePay else Balance.PlacePay
	if site == "school" then
		schoolHeld = true
	end
	PlayerState.payStarted(payout)
	Toast.all("PlacePay", payout)
	ZombieService.clear()
	local banner = if site == "yard"
		then "YardSafe"
		elseif site == "church" then "ChurchSafe"
		else "Safe"
	publish(0, false, banner)
	print("[Bears Bootcamp] " .. site .. " held")
end

function WaveService.startYard(): boolean
	if not schoolHeld or phase ~= "clear" then
		return false
	end
	site = "yard"
	generation += 1
	failed = false
	task.spawn(loop, generation)
	return true
end

function WaveService.startChurch(): boolean
	if not schoolHeld or phase ~= "clear" then
		return false
	end
	site = "church"
	generation += 1
	failed = false
	task.spawn(loop, generation)
	return true
end

function WaveService.debugOpen(which: string): boolean
	schoolHeld = true
	phase = "clear"
	folder():SetAttribute("SchoolHeld", true)
	if which == "yard" then
		return WaveService.startYard()
	end
	if which == "church" then
		return WaveService.startChurch()
	end
	return false
end

function WaveService.fail()
	if phase == "lost" or phase == "clear" then
		return
	end
	failed = true
	phase = "lost"
	-- Losing stops the zombies at once (QA A1).
	ZombieService.clear()
	-- A downed bear with the trophy still up did not lose the school.
	local banner = if trophyHp > 0 then "BearFell" else "TrophyLost"
	publish(0, false, banner)
	print(if trophyHp > 0 then "[Bears Bootcamp] bear fell" else "[Bears Bootcamp] school lost")
end

function WaveService.trophyLost()
	if phase ~= "wave" and phase ~= "break" then
		return
	end
	failed = true
	phase = "lost"
	ZombieService.clear()
	publish(0, false, "TrophyLost")
	print("[Bears Bootcamp] zombies took the trophy")
end

function WaveService.retry()
	-- After a win the same button plays again (QA A2).
	if phase ~= "lost" and phase ~= "clear" then
		return
	end
	generation += 1
	failed = false
	task.spawn(loop, generation)
end

function WaveService.ready(player: Player)
	if phase ~= "build" and phase ~= "break" then
		return
	end
	PlayerState.setReady(player, true)
end

function WaveService.hold(player: Player, down: boolean)
	if phase ~= "build" and phase ~= "break" then
		holding[player] = nil
		return
	end
	local rec = PlayerState.get(player)
	if not rec or rec.finished or rec.downed then
		holding[player] = nil
		return
	end
	if down then
		if not holding[player] then
			holding[player] = os.clock()
		end
	else
		holding[player] = nil
	end
end

function WaveService.hurtTrophy(amount: number)
	if phase ~= "wave" or failed or amount <= 0 then
		return
	end
	trophyHp = math.max(0, trophyHp - amount)
	trophyClean = false
	local node = folder()
	node:SetAttribute("TrophyHealth", trophyHp)
	node:SetAttribute("TrophyClean", false)
	node:SetAttribute("TrophyHurt", os.clock())
	if trophyHp <= 0 then
		WaveService.trophyLost()
	end
end

function WaveService.setAlarm(near: boolean)
	if alarmOn == near then
		return
	end
	alarmOn = near
	folder():SetAttribute("TrophyAlarm", near)
end

local function signalMark(position: Vector3, color: Color3, name: string)
	local pad = Instance.new("Part")
	pad.Name = name
	pad.Anchored = true
	pad.CanCollide = false
	pad.CanQuery = false
	pad.CanTouch = false
	pad.Size = Vector3.new(4, 0.2, 4)
	pad.Position = Vector3.new(position.X, 1.15, position.Z)
	pad.Color = color
	pad.Material = Enum.Material.Neon
	pad.Parent = Workspace
	task.delay(4, function()
		pad:Destroy()
	end)
end

function WaveService.signal(player: Player, kind: string)
	if kind == "skip" then
		folder():SetAttribute("SkipNudge", os.clock())
		return
	end
	if kind == "here" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			signalMark(root.Position, Color3.fromRGB(245, 245, 245), "SignalHere")
		end
		return
	end
	if kind == "care" then
		local at = Vector3.new(30, 1, 40)
		for _, inst in CollectionService:GetTagged(Names.Tags.Trophy) do
			if inst:IsA("BasePart") then
				at = inst.Position
				break
			end
		end
		signalMark(at, Color3.fromRGB(220, 40, 50), "SignalCare")
	end
end

function WaveService.start()
	if running then
		return
	end
	running = true
	folder()
	PlayerState.bindWipe(WaveService.fail)
	ZombieService.onTrophy(WaveService.trophyLost)
	ZombieService.onTrophyHurt(WaveService.hurtTrophy)
	ZombieService.onAlarm(WaveService.setAlarm)
	generation = 1
	task.spawn(loop, generation)
end

return WaveService
