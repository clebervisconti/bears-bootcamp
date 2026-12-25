--!strict
--[[
	Night defense numbers from the defense scope.
	Three zombie types since 2026-12-13. They only ever attack players and cover.
]]

export type ZombieType = "Zombie" | "Lava" | "King" | "Yard"
export type WeaponId = "Knife" | "Hammer" | "Bat" | "Pistol" | "Pump"
export type PieceId = "WoodDoor" | "MetalDoor" | "StoneWall" | "Stairs" | "BearPost"
export type ShopId = WeaponId | "PistolAmmo" | "PumpAmmo" | "Pieces" | "Trap"

local Balance = {}

Balance.Health = 100
-- Three falls end the night for that bear. A fall with lives left stands back up.
Balance.Lives = 3
Balance.RespawnWait = 3
Balance.SpawnProtect = 3
Balance.WalkSpeed = 16
Balance.HitGate = 0.4
Balance.ReviveHold = 2.5
-- Old half-health get-up. Falls now return at full Health after RespawnWait.
Balance.ReviveHealth = 50
Balance.DownedDamage = 30
Balance.ActiveCap = 30
-- Zombies walk to the trophy and only turn on a player this close. Guess for the first city test.
Balance.Aggro = 45
Balance.TrophyReach = 4
Balance.TrophyHealth = 180
Balance.TrophyAlarm = 24
-- The king ignores bears until it is this close to the trophy.
Balance.KingNear = 16
Balance.HoldSkip = 1.35
-- Wave 1 is the lesson. One zombie arrives first and does not hurt during this window.
Balance.Wave1Lesson = 18
-- Enough wood for one wood door, so the first cover can be placed before a chest.
Balance.StarterWood = 3
-- Each extra bear removes a tenth of the wave bonus. It never falls below half.
Balance.WaveGroupCut = 0.1
Balance.WaveGroupFloor = 0.5
Balance.CleanSolo = 0.5
Balance.CleanGroup = 0.25
Balance.PopPerSecond = 2
-- One public server holds at most 5 players. Wave size uses the same cap.
Balance.ServerCap = 5
Balance.PlayerCapForQuota = Balance.ServerCap

Balance.Clock = {
	Opening = 60,
	Wave = { 70, 100, 160 },
	Break = 60, -- truce between waves (Cleber, 2026-12-14)
}

-- Solo-scale quotas (playtest 14 Dec): wave 1 is a teaching night, wave 3 is not a x3 cliff.
Balance.WaveMultiplier = { 3, 10, 18 }

Balance.WavePay = { 40, 80, 140 }
Balance.PlacePay = 200
Balance.CampaignPay = 1000

Balance.CoverHealth = 80
Balance.ShopPiecePack = 8
Balance.ShopPiecePrice = 60
Balance.CratePieces = 4
Balance.CrateCount = 10

-- Three types, locked 2026-12-13: Zombie (Zumbi), Lava Zombie (Zumbi de lava), King Zombie (Zumbi rei).
-- Speeds, health and coins are first-playtest guesses.
Balance.Zombies = {
	Zombie = {
		speed = 12,
		health = 40,
		swing = 1.4,
		reach = 5,
		weapon = "Knife",
		coins = 10, -- R$ 10 per normal zombie (Cleber, 2026-12-14)
		scale = 1,
	},
	Lava = {
		speed = 14,
		health = 70,
		swing = 0.9,
		reach = 5,
		weapon = "Knife",
		coins = 15,
		scale = 1.1,
	},
	King = {
		speed = 10,
		health = 220,
		swing = 1.4,
		reach = 7,
		weapon = "Bat",
		coins = 50,
		scale = 1.45,
	},
	-- Second night only. Walks the long edge of the yard, then cuts in.
	Yard = {
		speed = 13,
		health = 55,
		swing = 1.3,
		reach = 5,
		weapon = "Knife",
		coins = 18,
		scale = 1,
	},
}

-- Wave 1 damage. Wave 2 = x1.5, wave 3 = x2. Integers are the script values.
Balance.Damage = {
	Zombie = { 4, 9, 12 },
	Lava = { 10, 15, 20 },
	King = { 18, 27, 36 },
	Yard = { 6, 10, 14 },
}

Balance.Weapons = {
	Knife = { damage = 10, swing = 0.5, reach = 5, price = 0, kind = "melee" },
	Hammer = { damage = 16, swing = 0.55, reach = 5, price = 80, kind = "melee", stun = 0.3 },
	Bat = { damage = 24, swing = 0.65, reach = 7, price = 200, kind = "melee", knock = true },
	Pistol = {
		damage = 20,
		swing = 0.35,
		reach = 80,
		price = 450,
		kind = "gun",
		mag = 12,
		reload = 1.2,
		grant = 36,
	},
	Pump = {
		damage = 14,
		pellets = 6,
		swing = 0.8,
		reach = 40,
		sweet = 12,
		price = 960,
		kind = "gun",
		mag = 5,
		reload = 0.55,
		grant = 20,
	},
}

Balance.WeaponOrder = { "Knife", "Hammer", "Bat", "Pistol", "Pump" }

-- Cycle 6 B9: campaign-only weapon prices (a solo bear reaches finale wave
-- 3 with about R$ 810-835 and could not buy the Pump at 960). Defense
-- keeps Weapons[...].price.
Balance.CampaignWeaponPrice = { Pump = 600 }
function Balance.weaponPrice(id: string, campaign: boolean): number
	local special = if campaign then (Balance.CampaignWeaponPrice :: any)[id] else nil
	if typeof(special) == "number" then
		return special
	end
	local spec = (Balance.Weapons :: any)[id]
	return if spec then spec.price else 0
end

-- Chests give one material. Builds cost a fixed amount of one material.
-- Amounts, odds and health are guesses for the first test (2026-12-14).
-- "Trap" is carried like a material: chests and the shop give them, and
-- placing one from the Build menu spends one.
export type Material = "Wood" | "Stone" | "Metal" | "Trap"
Balance.Materials = { "Wood", "Stone", "Metal", "Trap" } :: { Material }
-- Guesses (2026-12-14): one chest in ten holds a trap.
Balance.ChestOdds = { Wood = 0.45, Stone = 0.27, Metal = 0.18, Trap = 0.1 }
Balance.ChestAmount = 5
Balance.ChestTrapAmount = 1
-- Guess: a trap costs a bit more than a pistol ammo pack.
Balance.TrapPrice = 50
-- Without a trap in hand, placing one costs this much metal.
Balance.TrapMetalCost = 2 -- confirmed by Cleber, 2026-12-14
-- A trap takes this much health from every zombie on it, then breaks (Cleber).
Balance.TrapDamage = 10
-- Sitting at a desk in a classroom with a teacher pays R$ 10 every 3 to 6 s (Cleber, 2026-12-14).
Balance.ClassPay = 10
Balance.ClassPayMin = 3
Balance.ClassPayMax = 6

-- Health per piece (Cleber, 2026-12-14): wood 100, stone 500, metal 1000.
Balance.Pieces = {
	WoodDoor = {
		material = "Wood",
		cost = 3,
		size = Vector3.new(6, 8, 1),
		health = 100,
		door = true,
		color = Color3.fromRGB(150, 100, 55),
	},
	MetalDoor = {
		material = "Metal",
		cost = 3,
		size = Vector3.new(6, 8, 1),
		health = 1000,
		door = true,
		color = Color3.fromRGB(150, 156, 166),
	},
	StoneWall = {
		material = "Stone",
		cost = 4,
		size = Vector3.new(8, 8, 1.5),
		health = 500,
		color = Color3.fromRGB(128, 128, 124),
	},
	Stairs = {
		material = "Wood",
		cost = 3,
		size = Vector3.new(6, 6, 8),
		health = 100,
		stairs = true,
		color = Color3.fromRGB(170, 120, 70),
	},
	-- Takes Balance.TrapDamage from every zombie on it, then breaks (Cleber, 2026-12-14).
	Trap = {
		material = "Trap",
		cost = 1,
		size = Vector3.new(3, 0.5, 3),
		health = 1,
		trap = true,
		color = Color3.fromRGB(90, 92, 98),
	},
	-- A post the bear places. It shoots by itself. It is not a wall.
	BearPost = {
		material = "Wood",
		cost = 4,
		size = Vector3.new(3, 6, 3),
		health = 80,
		tower = true,
		color = Color3.fromRGB(196, 30, 58),
	},
}

Balance.PieceOrder = { "WoodDoor", "MetalDoor", "StoneWall", "Stairs", "Trap", "BearPost" }
Balance.TowerCap = 8
Balance.TowerTiers = {
	{ range = 28, interval = 1.2, damage = 8, upgrade = 0 },
	{ range = 38, interval = 0.9, damage = 14, upgrade = 70 },
	{ range = 48, interval = 0.65, damage = 20, upgrade = 140 },
}

export type WeekReward = { kind: string, amount: number? }
-- Fixed row. Day 7 is a scarf and does not change a shot.
Balance.Week = {
	{ kind = "coins", amount = 20 },
	{ kind = "wood", amount = 4 },
	{ kind = "coins", amount = 40 },
	{ kind = "wood", amount = 4 },
	{ kind = "coins", amount = 60 },
	{ kind = "wood", amount = 8 },
	{ kind = "scarf" },
} :: { WeekReward }

function Balance.rollMaterial(): Material
	local r = math.random()
	local acc = 0
	for _, m in Balance.Materials do
		acc += Balance.ChestOdds[m]
		if r <= acc then
			return m
		end
	end
	return "Wood"
end

-- Most spare bullets a player can carry (QA B2).
Balance.AmmoMax = { Pistol = 120, Pump = 36 }

Balance.Ammo = {
	PistolAmmo = { price = 10, amount = 36, weapon = "Pistol" },
	PumpAmmo = { price = 70, amount = 12, weapon = "Pump" },
}

-- Wave mix. Waves 2 and 3 are the locked 2026-12-13 numbers.
-- Wave 1 was "mostly Zombie, some Lava": 90/10 is a guess.
Balance.WaveMix = {
	{ Zombie = 0.9, Lava = 0.1 },
	{ Zombie = 0.8, Lava = 0.2 },
	{ Zombie = 0.7, Lava = 0.2, King = 0.1 },
}

-- Zombies spawn on the roads around the school block, 110-170 studs of
-- walking from the players at the west door, so they arrive in 10-15 s
-- (Cleber, 2026-12-14).
Balance.EdgeSpawns = {
	{ id = "NorthWest", x = -96, z = -150 },
	{ id = "SouthWest", x = -96, z = 150 },
	{ id = "WestNorth", x = -150, z = -96 },
	{ id = "WestSouth", x = -150, z = 96 },
	{ id = "North", x = 40, z = -96 },
	{ id = "South", x = 40, z = 96 },
	{ id = "CornerNorth", x = -96, z = -96 },
	{ id = "CornerSouth", x = -96, z = 96 },
}

local TYPE_ORDER: { ZombieType } = { "Zombie", "Lava", "King", "Yard" }

-- Second night on the same school yard. Longer, one extra zombie, pays more.
Balance.Yard = {
	Clock = {
		Opening = 40,
		Wave = { 90, 140, 210 },
		Break = 50,
	},
	WaveMultiplier = { 4, 12, 22 },
	WavePay = { 50, 100, 180 },
	PlacePay = 280,
	WaveMix = {
		{ Zombie = 0.8, Yard = 0.2 },
		{ Zombie = 0.6, Lava = 0.2, Yard = 0.2 },
		{ Zombie = 0.55, Lava = 0.15, Yard = 0.15, King = 0.15 },
	},
}

-- Campaign items (scope §7.2, "Inicial" values; E6). The shop reads these
-- prices on both sides; the server applies the effects. One throwable kind
-- at a time. Medic heals more with the kit (stand-in for Lia until E8).
Balance.CampaignItems = {
	Kit = { price = 60, max = 1, heal = 60, healMedic = 80, hold = 3, range = 6 },
	Suco = { price = 25, max = 2, heal = 20, hold = 1 },
	Apito = { price = 30, max = 2, throw = true, radius = 30, seconds = 6 },
	Gosma = { price = 35, max = 2, throw = true, radius = 30, seconds = 6 },
	Espuma = { price = 45, max = 1, throw = true, radius = 12, seconds = 8, slow = 0.4 },
	Despertador = { price = 80, max = 1, hold = 3, energy = 50, range = 7 },
}
Balance.CampaignItemOrder = { "Kit", "Suco", "Apito", "Gosma", "Espuma", "Despertador" }
-- Throws land at most this far from the bear (server clamps the target).
Balance.ThrowRange = 40

-- Generic neighborhood church. Three waves, only after the school is held.
Balance.ChurchOrigin = Vector3.new(360, 0, 0)
Balance.Church = {
	Clock = {
		Opening = 45,
		Wave = { 60, 90, 130 },
		Break = 40,
	},
	WaveMultiplier = { 3, 8, 16 },
	WavePay = { 50, 90, 150 },
	PlacePay = 240,
	WaveMix = {
		{ Zombie = 0.85, Yard = 0.15 },
		{ Zombie = 0.7, Lava = 0.15, Yard = 0.15 },
		{ Zombie = 0.6, Lava = 0.15, Yard = 0.1, King = 0.15 },
	},
}

-- Earned R$ only. Weights are the odds and sum to 100. No Robux.
Balance.MysteryCrate = {
	price = 40,
	outcomes = {
		{ id = "wood", weight = 50, material = "Wood", amount = 4 },
		{ id = "stone", weight = 25, material = "Stone", amount = 2 },
		{ id = "coins", weight = 15, amount = 20 },
		{ id = "scarf", weight = 10 },
	},
}

function Balance.quota(playerCount: number, wave: number): number
	local capped = math.clamp(playerCount, 1, Balance.PlayerCapForQuota)
	local mult = Balance.WaveMultiplier[wave] or 5
	return mult * capped
end

function Balance.damageFor(typeName: ZombieType, wave: number): number
	local row = Balance.Damage[typeName]
	return row[wave] or row[1]
end

function Balance.allocate(quota: number, weights: { [string]: number }): { [ZombieType]: number }
	local counts: { [ZombieType]: number } = {
		Zombie = 0,
		Lava = 0,
		King = 0,
		Yard = 0,
	}
	local sum = 0
	for _, name in TYPE_ORDER do
		local weight = weights[name] or 0
		local n = math.floor(quota * weight + 0.5)
		counts[name] = n
		sum += n
	end
	counts.Zombie = math.max(0, counts.Zombie + (quota - sum))
	return counts
end

function Balance.rollCallWeights(quota: number, weights: { [string]: number }): { ZombieType }
	local counts = Balance.allocate(quota, weights)
	local list: { ZombieType } = {}
	for _, name in TYPE_ORDER do
		for _ = 1, counts[name] or 0 do
			table.insert(list, name)
		end
	end
	for i = #list, 2, -1 do
		local j = math.random(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

function Balance.rollCall(quota: number, wave: number): { ZombieType }
	local weights = Balance.WaveMix[wave] or Balance.WaveMix[1]
	return Balance.rollCallWeights(quota, weights)
end

function Balance.entranceFor(_typeName: ZombieType, _wave: number): string
	local pick = Balance.EdgeSpawns[math.random(1, #Balance.EdgeSpawns)]
	return pick.id
end

function Balance.nextWeapon(owned: { [string]: boolean }): WeaponId?
	for _, id in Balance.WeaponOrder do
		if id ~= "Knife" and not owned[id] then
			return id :: WeaponId
		end
	end
	return nil
end

function Balance.previousWeapon(id: string): string?
	for index, name in Balance.WeaponOrder do
		if name == id then
			return Balance.WeaponOrder[index - 1]
		end
	end
	return nil
end

return Balance
