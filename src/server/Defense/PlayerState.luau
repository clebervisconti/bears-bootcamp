--!strict
--[[
	Server wallet, health, lives, and pieces.
	Attributes are a mirror for the HUD. Grants read this module, not the client.
	Health at 0 spends one life. Lives left mean a knockdown, then a respawn.
	Zero lives finishes that bear. Solo then ends; co-op ends when every bear is out.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local LivesRule = require(Shared:WaitForChild("Defense"):WaitForChild("LivesRule"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local CollisionGroups = require(script.Parent.CollisionGroups)
local Toast = require(script.Parent.Toast)

export type Record = {
	coins: number,
	health: number,
	lives: number,
	respawnSerial: number,
	needsSpawn: boolean,
	downed: boolean,
	downedHurt: number,
	finished: boolean,
	pieces: number,
	wood: number,
	stone: number,
	metal: number,
	traps: number,
	owned: { [string]: boolean },
	melee: string,
	gun: string,
	pistolReserve: number,
	pistolMag: number,
	pumpReserve: number,
	pumpMag: number,
	lastHit: number,
	safeUntil: number,
	ready: boolean,
	started: boolean,
	reloading: boolean,
	conns: { RBXScriptConnection },
	prompt: ProximityPrompt?,
}

local PlayerState = {}

local records: { [Player]: Record } = {}
local onCharacter: ((Player, Model) -> ())? = nil
local onWipe: (() -> ())? = nil
local onStand: ((Player) -> ())? = nil
local spawnSite: string? = nil

local function mirror(player: Player, rec: Record)
	player:SetAttribute("Coins", rec.coins)
	player:SetAttribute("Health", if rec.downed then 0 else rec.health)
	player:SetAttribute("Lives", rec.lives)
	player:SetAttribute("Downed", rec.downed)
	player:SetAttribute("Finished", rec.finished)
	player:SetAttribute("Pieces", rec.pieces)
	player:SetAttribute("Wood", rec.wood)
	player:SetAttribute("Stone", rec.stone)
	player:SetAttribute("Metal", rec.metal)
	player:SetAttribute("Trap", rec.traps)
	player:SetAttribute("MeleeId", rec.melee)
	player:SetAttribute("GunId", rec.gun)
	player:SetAttribute("PistolAmmo", rec.pistolReserve)
	player:SetAttribute("PistolMag", rec.pistolMag)
	player:SetAttribute("PumpAmmo", rec.pumpReserve)
	player:SetAttribute("PumpMag", rec.pumpMag)
	player:SetAttribute("Reloading", rec.reloading)
	player:SetAttribute("OwnsHammer", rec.owned.Hammer == true)
	player:SetAttribute("OwnsBat", rec.owned.Bat == true)
	player:SetAttribute("OwnsPistol", rec.owned.Pistol == true)
	player:SetAttribute("OwnsPump", rec.owned.Pump == true)
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChildOfClass("Humanoid")
end

local function applyMove(player: Player, rec: Record)
	local hum = humanoidOf(player)
	if not hum then
		return
	end
	hum.BreakJointsOnDeath = false
	-- Dead stays off so a knockdown can stand back up. PlatformStand is the fall.
	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end)
	if rec.finished or rec.downed then
		hum.WalkSpeed = 0
		hum.JumpHeight = 0
		hum.AutoRotate = false
		hum.PlatformStand = true
	else
		hum.WalkSpeed = Balance.WalkSpeed
		hum.JumpHeight = 7.2
		hum.AutoRotate = true
		hum.PlatformStand = false
	end
	hum.MaxHealth = Balance.Health
	hum.Health = math.max(1, if rec.finished then 1 else rec.health)
end

local function clearPrompt(rec: Record)
	if rec.prompt then
		rec.prompt:Destroy()
		rec.prompt = nil
	end
end

local function checkWipe()
	local anyone = false
	local count = 0
	for player, rec in records do
		if player.Parent then
			count += 1
			if not rec.finished then
				anyone = true
			end
		end
	end
	if count > 0 and not anyone and onWipe then
		onWipe()
	end
end

local function finish(player: Player, rec: Record)
	rec.finished = true
	rec.downed = false
	rec.health = 0
	clearPrompt(rec)
	applyMove(player, rec)
	-- Fall over so it is clear the player is out (QA M3).
	local hum = humanoidOf(player)
	if hum then
		hum.PlatformStand = true
	end
	mirror(player, rec)
end

function PlayerState.bindCharacter(fn: (Player, Model) -> ())
	onCharacter = fn
end

function PlayerState.bindWipe(fn: () -> ())
	onWipe = fn
end

function PlayerState.bindStand(fn: (Player) -> ())
	onStand = fn
end

function PlayerState.get(player: Player): Record?
	return records[player]
end

function PlayerState.playerCount(): number
	local n = 0
	for player in records do
		if player.Parent then
			n += 1
		end
	end
	return n
end

function PlayerState.solo(): boolean
	return PlayerState.playerCount() <= 1
end

function PlayerState.someoneHolding(): boolean
	for player, rec in records do
		if player.Parent and not rec.finished then
			return true
		end
	end
	return false
end

function PlayerState.targets(): { Player }
	local list = {}
	for player, rec in records do
		if player.Parent and not rec.finished and player.Character then
			table.insert(list, player)
		end
	end
	return list
end

function PlayerState.mirror(player: Player)
	local rec = records[player]
	if rec then
		mirror(player, rec)
	end
end

local function findSpawn(): BasePart?
	local wantChurch = spawnSite == "church"
	local fallback: BasePart? = nil
	for _, inst in CollectionService:GetTagged(Names.Tags.Spawn) do
		if inst:IsA("BasePart") then
			if not fallback then
				fallback = inst
			end
			local isChurch = inst:GetAttribute("Site") == "church"
			if wantChurch == isChurch then
				return inst
			end
		end
	end
	return fallback
end

local function placeAtSpawn(player: Player)
	local spawn = findSpawn()
	local character = player.Character
	if spawn and character then
		character:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
	end
end

local function onChar(player: Player, character: Model)
	local rec = records[player]
	if not rec then
		return
	end
	CollisionGroups.apply(character, CollisionGroups.Players)
	applyMove(player, rec)
	if rec.needsSpawn then
		placeAtSpawn(player)
		rec.needsSpawn = false
	end
	if onCharacter then
		onCharacter(player, character)
	end
end

local function load(player: Player)
	task.spawn(function()
		if not player.Parent then
			return
		end
		local ok = pcall(function()
			player:LoadCharacterAsync()
		end)
		if not ok and player.Parent then
			pcall(function()
				player:LoadCharacter()
			end)
		end
	end)
end

function PlayerState.onJoin(player: Player, started: boolean)
	if records[player] then
		return
	end
	local rec: Record = {
		coins = 0,
		health = Balance.Health,
		lives = Balance.Lives,
		respawnSerial = 0,
		needsSpawn = false,
		downed = false,
		downedHurt = 0,
		finished = false,
		pieces = 0,
		wood = Balance.StarterWood,
		stone = 0,
		metal = 0,
		traps = 0,
		-- Everyone starts with the pistol (Cleber, 2026-12-14).
		owned = { Knife = true, Pistol = true },
		melee = "Knife",
		gun = "Pistol",
		pistolReserve = Balance.Weapons.Pistol.grant,
		pistolMag = Balance.Weapons.Pistol.mag,
		pumpReserve = 0,
		pumpMag = 0,
		lastHit = 0,
		safeUntil = 0,
		ready = false,
		started = started,
		reloading = false,
		conns = {},
		prompt = nil,
	}
	records[player] = rec
	mirror(player, rec)
	table.insert(
		rec.conns,
		player.CharacterAdded:Connect(function(character)
			onChar(player, character)
		end)
	)
	if player.Character then
		onChar(player, player.Character)
	else
		load(player)
	end
end

function PlayerState.onLeave(player: Player)
	local rec = records[player]
	if not rec then
		return
	end
	for _, conn in rec.conns do
		conn:Disconnect()
	end
	clearPrompt(rec)
	records[player] = nil
	checkWipe()
end

function PlayerState.markStarted(player: Player)
	local rec = records[player]
	if rec then
		rec.started = true
	end
end

function PlayerState.setReady(player: Player, value: boolean)
	local rec = records[player]
	if not rec or rec.finished or rec.downed then
		return
	end
	rec.ready = value
end

function PlayerState.clearReady()
	for _, rec in records do
		rec.ready = false
	end
end

function PlayerState.allReady(): boolean
	local need = 0
	local got = 0
	for player, rec in records do
		if player.Parent and not rec.finished then
			need += 1
			if rec.ready then
				got += 1
			end
		end
	end
	return need > 0 and got == need
end

function PlayerState.beginAttempt()
	for player, rec in records do
		if player.Parent then
			rec.pieces = 0
			rec.wood = 0
			rec.stone = 0
			rec.metal = 0
			rec.traps = 0
			mirror(player, rec)
		end
	end
	PlayerState.restoreAll()
end

function PlayerState.gather(site: string?)
	spawnSite = site
	for player, rec in records do
		if player.Parent and player.Character and not rec.finished then
			placeAtSpawn(player)
		end
	end
end

local function refillAmmo(rec: Record)
	local pistol = Balance.Weapons.Pistol
	local pump = Balance.Weapons.Pump
	if rec.pistolReserve < (pistol.grant :: number) then
		rec.pistolReserve = pistol.grant :: number
	end
	rec.pistolMag = pistol.mag :: number
	if rec.pumpReserve < (pump.grant :: number) then
		rec.pumpReserve = pump.grant :: number
	end
	rec.pumpMag = pump.mag :: number
end

function PlayerState.restoreAll()
	for player, rec in records do
		if player.Parent then
			rec.respawnSerial += 1
			rec.lives = Balance.Lives
			rec.needsSpawn = false
			rec.health = Balance.Health
			rec.downed = false
			rec.downedHurt = 0
			rec.finished = false
			rec.reloading = false
			refillAmmo(rec)
			clearPrompt(rec)
			applyMove(player, rec)
			mirror(player, rec)
			if not player.Character then
				load(player)
			end
		end
	end
end

function PlayerState.hurt(player: Player, amount: number, _source: Vector3?)
	local rec = records[player]
	if not rec or rec.finished then
		return
	end
	if amount ~= amount or amount <= 0 then
		return
	end
	local now = os.clock()
	if now - rec.lastHit < Balance.HitGate then
		return
	end
	if os.clock() < rec.safeUntil then
		return
	end
	rec.lastHit = now
	-- A knockdown already spent a life. Hits during the wait do not spend another.
	if rec.downed then
		return
	end
	if player:GetAttribute("Role") == "Medic" then
		amount *= 0.85
	end
	rec.health = math.max(0, rec.health - amount)
	if rec.health <= 0 then
		local left, outcome = LivesRule.spend(rec.lives)
		rec.lives = left
		rec.health = 0
		if outcome == "respawn" then
			rec.downed = true
			rec.downedHurt = 0
			rec.respawnSerial += 1
			local serial = rec.respawnSerial
			applyMove(player, rec)
			local hum = humanoidOf(player)
			if hum then
				hum.PlatformStand = true
				hum.WalkSpeed = 0
			end
			mirror(player, rec)
			if left == 1 then
				Toast.send(player, "FellBackOne")
			else
				Toast.send(player, "FellBack", left)
			end
			task.delay(Balance.RespawnWait, function()
				if not player.Parent or records[player] ~= rec then
					return
				end
				if rec.finished or rec.respawnSerial ~= serial then
					return
				end
				rec.downed = false
				rec.downedHurt = 0
				rec.health = Balance.Health
				rec.safeUntil = os.clock() + Balance.SpawnProtect
				rec.needsSpawn = true
				clearPrompt(rec)
				applyMove(player, rec)
				local stand = humanoidOf(player)
				if stand then
					stand.PlatformStand = false
					stand.WalkSpeed = Balance.WalkSpeed
				end
				if player.Character then
					placeAtSpawn(player)
					rec.needsSpawn = false
				end
				mirror(player, rec)
				if onStand then
					onStand(player)
				end
			end)
		else
			finish(player, rec)
			checkWipe()
		end
	else
		applyMove(player, rec)
		mirror(player, rec)
	end
end

function PlayerState.tryRevive(who: Player, downed: Player): boolean
	if who == downed then
		return false
	end
	local helper = records[who]
	local rec = records[downed]
	if not helper or not rec then
		return false
	end
	if helper.downed or helper.finished or not rec.downed or rec.finished then
		return false
	end
	local a = who.Character and who.Character:FindFirstChild("HumanoidRootPart")
	local b = downed.Character and downed.Character:FindFirstChild("HumanoidRootPart")
	if not a or not b or not a:IsA("BasePart") or not b:IsA("BasePart") then
		return false
	end
	if (a.Position - b.Position).Magnitude > 10 then
		return false
	end
	rec.respawnSerial += 1
	rec.downed = false
	rec.downedHurt = 0
	rec.health = Balance.Health
	rec.safeUntil = os.clock() + Balance.SpawnProtect
	clearPrompt(rec)
	applyMove(downed, rec)
	local hum = humanoidOf(downed)
	if hum then
		hum.PlatformStand = false
		hum.WalkSpeed = Balance.WalkSpeed
	end
	mirror(downed, rec)
	if onStand then
		onStand(downed)
	end
	return true
end

function PlayerState.addCoins(player: Player, amount: number)
	local rec = records[player]
	if not rec or amount <= 0 then
		return
	end
	rec.coins += math.floor(amount)
	mirror(player, rec)
end

function PlayerState.payStarted(amount: number)
	if amount <= 0 then
		return
	end
	for player, rec in records do
		if player.Parent and rec.started then
			rec.coins += amount
			mirror(player, rec)
		end
	end
end

function PlayerState.readyTally(): (number, number)
	local need = 0
	local got = 0
	for player, rec in records do
		if player.Parent and not rec.finished then
			need += 1
			if rec.ready then
				got += 1
			end
		end
	end
	return got, need
end

local function startedPlayers(): { Player }
	local list = {}
	for player, rec in records do
		if player.Parent and rec.started then
			table.insert(list, player)
		end
	end
	table.sort(list, function(a, b)
		return a.UserId < b.UserId
	end)
	return list
end

-- Kill coins go into one pot and split across whoever started the night and is still here.
function PlayerState.splitPot(amount: number)
	if amount <= 0 then
		return
	end
	local list = startedPlayers()
	local count = #list
	if count == 0 then
		return
	end
	local share = math.floor(amount / count)
	local extra = amount - share * count
	for index, player in list do
		local got = share + if index <= extra then 1 else 0
		if got > 0 then
			PlayerState.addCoins(player, got)
			Toast.send(player, "KillPay", got)
		end
	end
end

-- Wave bonus shrinks a tenth per extra bear and never drops below half.
-- A clean trophy pays an extra slice: half alone, a quarter in a group.
function PlayerState.payWave(base: number, clean: boolean): number
	local list = startedPlayers()
	local count = #list
	if count == 0 or base <= 0 then
		return 0
	end
	local cut = math.min(1 - Balance.WaveGroupFloor, Balance.WaveGroupCut * (count - 1))
	local pay = math.floor(base * (1 - cut))
	if clean then
		local bonus = if count <= 1 then Balance.CleanSolo else Balance.CleanGroup
		pay += math.floor(pay * bonus)
	end
	if pay <= 0 then
		return 0
	end
	for _, player in list do
		PlayerState.addCoins(player, pay)
	end
	return pay
end

function PlayerState.trySpend(player: Player, price: number): boolean
	local rec = records[player]
	if not rec or price < 0 or rec.coins < price then
		return false
	end
	rec.coins -= price
	mirror(player, rec)
	return true
end

function PlayerState.addPieces(player: Player, amount: number)
	local rec = records[player]
	if not rec or rec.downed or rec.finished then
		return
	end
	rec.pieces += amount
	mirror(player, rec)
end

local function field(material: string): string?
	if material == "Wood" then
		return "wood"
	elseif material == "Stone" then
		return "stone"
	elseif material == "Metal" then
		return "metal"
	elseif material == "Trap" then
		return "traps"
	end
	return nil
end

function PlayerState.addMaterial(player: Player, material: string, amount: number)
	local rec = records[player] :: any
	local key = field(material)
	if not rec or not key or rec.downed or rec.finished then
		return
	end
	rec[key] += amount
	mirror(player, rec)
end

function PlayerState.tryMaterial(player: Player, material: string, cost: number): boolean
	local rec = records[player] :: any
	local key = field(material)
	if not rec or not key or rec.downed or rec.finished or rec[key] < cost then
		return false
	end
	rec[key] -= cost
	mirror(player, rec)
	return true
end

function PlayerState.tryPieces(player: Player, cost: number): boolean
	local rec = records[player]
	if not rec or rec.downed or rec.finished or rec.pieces < cost then
		return false
	end
	rec.pieces -= cost
	mirror(player, rec)
	return true
end

function PlayerState.grantWeapon(player: Player, id: string): boolean
	local rec = records[player]
	if not rec or rec.owned[id] then
		return false
	end
	rec.owned[id] = true
	local spec = Balance.Weapons[id]
	if spec and spec.kind == "melee" then
		rec.melee = id
	elseif id == "Pistol" then
		rec.gun = "Pistol"
		rec.pistolMag = math.min(spec.mag :: number, spec.grant :: number)
		rec.pistolReserve = (spec.grant :: number) - rec.pistolMag
	elseif id == "Pump" then
		rec.gun = "Pump"
		rec.pumpMag = math.min(spec.mag :: number, spec.grant :: number)
		rec.pumpReserve = (spec.grant :: number) - rec.pumpMag
	end
	mirror(player, rec)
	return true
end

function PlayerState.addAmmo(player: Player, weapon: string, amount: number)
	local rec = records[player]
	if not rec then
		return
	end
	if weapon == "Pistol" then
		rec.pistolReserve = math.min(Balance.AmmoMax.Pistol, rec.pistolReserve + amount)
	elseif weapon == "Pump" then
		rec.pumpReserve = math.min(Balance.AmmoMax.Pump, rec.pumpReserve + amount)
	end
	mirror(player, rec)
end

function PlayerState.ammoFull(player: Player, weapon: string): boolean
	local rec = records[player]
	if not rec then
		return false
	end
	if weapon == "Pistol" then
		return rec.pistolReserve >= Balance.AmmoMax.Pistol
	end
	return rec.pumpReserve >= Balance.AmmoMax.Pump
end

function PlayerState.equip(player: Player, id: string): boolean
	local rec = records[player]
	if not rec or not rec.owned[id] or rec.downed or rec.finished then
		return false
	end
	local spec = Balance.Weapons[id]
	if not spec then
		return false
	end
	if spec.kind == "melee" then
		rec.melee = id
	else
		rec.gun = id
	end
	mirror(player, rec)
	return true
end

function PlayerState.eachStarted(fn: (Player, Record) -> ())
	for player, rec in records do
		if player.Parent and rec.started then
			fn(player, rec)
		end
	end
end

return PlayerState
