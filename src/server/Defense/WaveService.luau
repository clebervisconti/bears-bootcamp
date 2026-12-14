--!strict
--[[
	Three school waves. The clock only releases zombies. It never ends the night by itself.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local PlayerState = require(script.Parent.PlayerState)
local SchoolBuilder = require(script.Parent.Parent.School.SchoolBuilder)
local CityBuilder = require(script.Parent.Parent.City.CityBuilder)
local Toast = require(script.Parent.Toast)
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

local function publish(clockLeft: number, releasing: boolean, banner: string)
	local node = folder()
	node:SetAttribute("Phase", phase)
	node:SetAttribute("Wave", wave)
	node:SetAttribute("Clock", math.max(0, math.ceil(clockLeft)))
	node:SetAttribute("Remaining", if phase == "wave" then ZombieService.remaining() else 0)
	node:SetAttribute("Queued", if phase == "wave" then ZombieService.queued() else 0)
	node:SetAttribute("Quota", shownQuota)
	-- Zombies still to beat this wave: not yet out, plus walking (HUD "X left").
	node:SetAttribute("Left", if phase == "wave" then math.max(0, shownQuota - releasedCount) + ZombieService.remaining() else 0)
	node:SetAttribute("Releasing", releasing)
	node:SetAttribute("Banner", banner)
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
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		if gen ~= generation or failed then
			return false
		end
		if PlayerState.allReady() then
			return true
		end
		publish(seconds - (os.clock() - t0), false, banner)
		task.wait(0.25)
	end
	return gen == generation and not failed
end

local function runWave(gen: number, index: number)
	wave = index
	phase = "wave"
	PlayerState.clearReady()
	local count = math.max(1, PlayerState.playerCount())
	local quota = Balance.quota(count, index)
	shownQuota = quota
	local call = Balance.rollCall(quota, index)
	local clockSeconds = Balance.Clock.Wave[index]
	-- Zombies come in groups of 3 to 5, not one at a time (QA M4).
	local groups = math.max(1, math.ceil(quota / 4))
	local interval = math.min(14, clockSeconds * 0.6 / groups)
	local released = 0
	releasedCount = 0
	local nextAt = os.clock()
	local deadline = os.clock() + clockSeconds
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
	while gen == generation and not failed and released < quota and os.clock() < deadline do
		if os.clock() >= nextAt then
			for _ = 1, math.min(quota - released, math.random(3, 5)) do
				released += 1
				releasedCount = released
				local kind = call[released] or "Zombie"
				if kind == "King" then
					Toast.all("KingComing")
				end
				ZombieService.enqueue(kind, index)
			end
			if index == 3 and released >= math.ceil(quota / 2) and folder():GetAttribute("AmmoDrop") ~= true then
				folder():SetAttribute("AmmoDrop", true)
				for _, player in game:GetService("Players"):GetPlayers() do
					PlayerState.addAmmo(player, "Pistol", 12)
					PlayerState.addAmmo(player, "Pump", 4)
				end
			end
			nextAt += interval
		end
		if released == quota and ZombieService.remaining() == 0 then
			break
		end
		publish(deadline - os.clock(), true, "Arriving")
		task.wait(0.2)
	end
	while gen == generation and not failed and ZombieService.remaining() > 0 do
		publish(0, false, "Finish")
		task.wait(0.25)
	end
	if gen ~= generation or failed or not PlayerState.someoneHolding() then
		return
	end
	local pay = Balance.WavePay[index]
	PlayerState.payStarted(pay)
	Toast.all("WavePay", pay)
	print(string.format("[Bears Bootcamp] wave %d clear +%d", index, pay))
end

local function loop(gen: number)
	phase = "build"
	wave = 1
	shownQuota = 0
	failed = false
	folder():SetAttribute("AmmoDrop", false)
	PlayerState.beginAttempt()
	PlayerState.clearReady()
	SchoolBuilder.build()
	CityBuilder.ensure()
	PlayerState.gather()
	ZombieService.clear()
	publish(Balance.Clock.Opening, false, "Hold")
	print("[Bears Bootcamp] opening build")
	waitClock(gen, Balance.Clock.Opening, "Hold")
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
			publish(Balance.Clock.Break, false, "BreakTime")
			waitClock(gen, Balance.Clock.Break, "BreakTime")
			if gen ~= generation or failed then
				return
			end
		end
	end
	if gen ~= generation or failed or not PlayerState.someoneHolding() then
		return
	end
	phase = "clear"
	PlayerState.payStarted(Balance.PlacePay)
	Toast.all("PlacePay", Balance.PlacePay)
	ZombieService.clear()
	publish(0, false, "Safe")
	print("[Bears Bootcamp] school held")
end

function WaveService.fail()
	if phase == "lost" or phase == "clear" then
		return
	end
	failed = true
	phase = "lost"
	-- Losing stops the zombies at once (QA A1).
	ZombieService.clear()
	publish(0, false, "Lost")
	print("[Bears Bootcamp] school lost")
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

function WaveService.start()
	if running then
		return
	end
	running = true
	folder()
	PlayerState.bindWipe(WaveService.fail)
	ZombieService.onTrophy(WaveService.trophyLost)
	generation = 1
	task.spawn(loop, generation)
end

return WaveService
