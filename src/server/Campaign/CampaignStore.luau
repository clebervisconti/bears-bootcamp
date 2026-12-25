--!strict
--[[
	CampaignStore (ADR-004, E7-S2): R$, weapons, ammo and the furthest act,
	per player, in the DataStore "CampanhaV1", key "u_<UserId>".

	STUDIO NEVER WRITES THE LIVE DATASTORE: inside Studio the backend is the
	in-memory store from CampaignStoreCore (it lives as long as the Studio
	server). Only a published server opens the real DataStore.

	When: load on join; save at every rest-room door close (the checkpoint),
	at act end, on leave (the last checkpoint, so leaving mid-chapter goes
	back to the rest room) and in BindToClose. A light refresh every 5 min
	keeps the session lock fresh. A failed load turns saving off for that
	player for the session, so a default profile never overwrites real data.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local ChapterRule = require(Shared:WaitForChild("Campaign"):WaitForChild("ChapterRule"))

local Core = require(script.Parent.CampaignStoreCore)
local PlayerState = require(script.Parent.Parent.Defense.PlayerState)

local CampaignStore = {}

type Progress = { actUnlocked: number, campaignDone: boolean }

local backend: Core.Backend? = nil
local mode = "off"
if RunService:IsStudio() then
	backend = Core.memoryBackend()
	mode = "memoria (Studio)"
else
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(Core.STORE_NAME)
	end)
	if ok and ds then
		local store = ds :: DataStore
		backend = {
			update = function(key: string, transform: (any) -> any): (boolean, any)
				return pcall(function()
					return store:UpdateAsync(key, function(old)
						return transform(old)
					end)
				end)
			end,
		}
		mode = "DataStore " .. Core.STORE_NAME
	else
		warn("[CampaignStore] DataStore indisponivel; o progresso nao sera salvo")
	end
end

local limits: Core.Limits = {
	weapons = table.clone(Balance.WeaponOrder) :: { string },
	starter = { "Knife", "Pistol" },
	ammoMax = { pistol = Balance.AmmoMax.Pistol, pump = Balance.AmmoMax.Pump },
	magMax = {
		pistol = Balance.Weapons.Pistol.mag :: number,
		pump = Balance.Weapons.Pump.mag :: number,
	},
	coinsMax = 1000000,
	acts = 5,
}

local store: Core.Store? = if backend
	then Core.new({
		backend = backend,
		jobId = if game.JobId ~= "" then game.JobId else "studio",
		now = function(): number
			return os.time()
		end,
		wait = function(n: number)
			task.wait(n)
		end,
		limits = limits,
		log = function(msg: string)
			warn("[CampaignStore] " .. msg)
		end,
	})
	else nil

local progress: { [Player]: Progress } = {}
local canSave: { [Player]: boolean } = {}
local walletOf: ((Player) -> ChapterRule.Wallet?)? = nil

function CampaignStore.mode(): string
	return mode
end

-- Loads (yields). Returns the saved data, or nil for "nothing to apply".
function CampaignStore.load(player: Player): Core.Data?
	local s = store
	if not s then
		return nil
	end
	local ok, data, reason = s:load(player.UserId)
	if not ok or not data then
		-- Not a new player: the store failed or another server holds the lock.
		canSave[player] = false
		warn(
			string.format(
				"[CampaignStore] %s nao carregou (%s): esta sessao nao salva",
				player.Name,
				tostring(reason)
			)
		)
		return nil
	end
	canSave[player] = true
	progress[player] = { actUnlocked = data.actUnlocked, campaignDone = data.campaignDone }
	return data
end

-- Puts a loaded save on the PlayerState record (R$, weapons, ammo).
function CampaignStore.apply(player: Player, data: Core.Data)
	local rec = PlayerState.get(player)
	if not rec or data.fresh then
		return
	end
	rec.coins = data.coins
	rec.owned = table.clone(data.owned)
	rec.owned.Knife = true
	rec.owned.Pistol = true
	rec.melee = if rec.owned.Bat then "Bat" elseif rec.owned.Hammer then "Hammer" else "Knife"
	rec.gun = if rec.owned.Pump then "Pump" else "Pistol"
	rec.pistolReserve = data.ammo.pistolReserve
	rec.pistolMag = data.ammo.pistolMag
	rec.pumpReserve = data.ammo.pumpReserve
	rec.pumpMag = data.ammo.pumpMag
	PlayerState.mirror(player)
end

-- What to save for a player: the campaign's checkpoint wallet.
function CampaignStore.bindWallet(fn: (Player) -> ChapterRule.Wallet?)
	walletOf = fn
end

function CampaignStore.markAct(player: Player, unlocked: number, campaignDone: boolean?)
	local p = progress[player]
	if not p then
		p = { actUnlocked = 1, campaignDone = false }
		progress[player] = p
	end
	p.actUnlocked = math.clamp(math.max(p.actUnlocked, unlocked), 1, limits.acts)
	if campaignDone then
		p.campaignDone = true
	end
end

local function build(player: Player): Core.Data?
	local fn = walletOf
	local wallet = if fn then fn(player) else nil
	if not wallet then
		return nil
	end
	local p = progress[player] or { actUnlocked = 1, campaignDone = false }
	return Core.sanitize({
		schema = Core.SCHEMA,
		coins = wallet.coins,
		owned = wallet.owned,
		ammo = {
			pistolReserve = wallet.pistolReserve,
			pistolMag = wallet.pistolMag,
			pumpReserve = wallet.pumpReserve,
			pumpMag = wallet.pumpMag,
		},
		actUnlocked = p.actUnlocked,
		campaignDone = p.campaignDone,
	}, limits)
end

-- Saves (yields). release = true on leave and shutdown.
function CampaignStore.save(player: Player, release: boolean): boolean
	local s = store
	if not s or canSave[player] ~= true then
		return false
	end
	local data = build(player)
	if not data then
		return false
	end
	local ok, reason = s:save(player.UserId, data, release)
	if not ok then
		warn(string.format("[CampaignStore] %s nao salvou (%s)", player.Name, tostring(reason)))
		if reason == "locked" then
			-- Another server owns this bear now: stop writing from here.
			canSave[player] = false
		end
	end
	return ok
end

function CampaignStore.saveLater(player: Player)
	task.spawn(CampaignStore.save, player, false)
end

-- Left while still loading: hand the lock back with the data as it was.
function CampaignStore.release(player: Player, data: Core.Data)
	local s = store
	if s and canSave[player] == true then
		s:save(player.UserId, data, true)
	end
	progress[player] = nil
	canSave[player] = nil
end

function CampaignStore.leave(player: Player)
	CampaignStore.save(player, true)
	progress[player] = nil
	canSave[player] = nil
end

function CampaignStore.start(players: () -> { Player })
	print("[CampaignStore] salvando em: " .. mode)
	game:BindToClose(function()
		if RunService:IsStudio() then
			return -- memory only; stopping a playtest must not wait
		end
		local pending = 0
		for _, player in players() do
			pending += 1
			task.spawn(function()
				CampaignStore.save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.25)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(300)
			for _, player in players() do
				if canSave[player] then
					task.spawn(CampaignStore.save, player, false)
				end
			end
		end
	end)
end

return CampaignStore
