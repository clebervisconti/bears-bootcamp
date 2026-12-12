--!strict
--[[
	School night numbers from the 2026-12-12 defense scope.
	Brute exists here as data. The school mix never spawns one.
]]

export type ZombieType = "Shambler" | "Runner" | "Batter" | "Breaker" | "Brute"
export type WeaponId = "Knife" | "Hammer" | "Bat" | "Pistol" | "Pump"
export type PieceId = "Block" | "Fence" | "Barricade" | "Wall"
export type ShopId = WeaponId | "PistolAmmo" | "PumpAmmo" | "Pieces"

local Balance = {}

Balance.Health = 100
Balance.WalkSpeed = 16
Balance.HitGate = 0.4
Balance.ReviveHold = 2.5
Balance.ReviveHealth = 50
Balance.DownedDamage = 30
Balance.ActiveCap = 30
Balance.PopPerSecond = 2
Balance.PlayerCapForQuota = 5

Balance.Clock = {
	Opening = 60,
	Wave = { 70, 100, 160 },
	Break = 45,
}

Balance.WaveMultiplier = { 5, 10, 30 }

Balance.WavePay = { 40, 80, 140 }
Balance.PlacePay = 200
Balance.CampaignPay = 1000

Balance.CoverHealth = 80
Balance.ShopPiecePack = 8
Balance.ShopPiecePrice = 60
Balance.CratePieces = 4
Balance.CrateCount = 10

Balance.Zombies = {
	Shambler = {
		speed = 9,
		health = 40,
		swing = 1.1,
		reach = 5,
		weapon = "Knife",
		cover = 10,
		coins = 8,
		scale = 1,
	},
	Runner = {
		speed = 16,
		health = 28,
		swing = 0.7,
		reach = 5,
		weapon = "Knife",
		cover = 10,
		coins = 12,
		scale = 1,
	},
	Batter = {
		speed = 11,
		health = 64,
		swing = 1.2,
		reach = 6,
		weapon = "Bat",
		cover = 14,
		coins = 16,
		scale = 1,
	},
	Breaker = {
		speed = 8,
		health = 72,
		swing = 1.0,
		reach = 5,
		weapon = "Bat",
		cover = 25,
		coins = 18,
		scale = 1,
		coverSwing = 0.5,
	},
	Brute = {
		speed = 7,
		health = 140,
		swing = 1.4,
		reach = 7,
		weapon = "Bat",
		cover = 36,
		coins = 40,
		scale = 1.3,
	},
}

-- Wave 1 damage. Wave 2 = x1.5, wave 3 = x2. Integers are the script values.
Balance.Damage = {
	Shambler = { 6, 9, 12 },
	Runner = { 8, 12, 16 },
	Breaker = { 10, 15, 20 },
	Batter = { 14, 21, 28 },
	Brute = { 18, 27, 36 },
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

Balance.Pieces = {
	Block = { cost = 1, size = Vector3.new(4, 4, 4) },
	Fence = { cost = 2, size = Vector3.new(6, 3, 1) },
	Barricade = { cost = 2, size = Vector3.new(6, 8, 1) },
	Wall = { cost = 3, size = Vector3.new(6, 8, 1) },
}

Balance.Ammo = {
	PistolAmmo = { price = 40, amount = 36, weapon = "Pistol" },
	PumpAmmo = { price = 70, amount = 12, weapon = "Pump" },
}

-- School teaches. Brute weight is 0. Later places can read ChurchMix.
Balance.SchoolMix = {
	{ Shambler = 1 },
	{ Shambler = 0.7, Runner = 0.3 },
	{ Shambler = 0.5, Runner = 0.3, Batter = 0.15, Breaker = 0.05 },
}

Balance.ChurchMix = {
	{ Shambler = 0.7, Runner = 0.3 },
	{ Shambler = 0.4, Runner = 0.25, Batter = 0.2, Breaker = 0.15 },
	{ Shambler = 0.35, Runner = 0.25, Batter = 0.15, Breaker = 0.15, Brute = 0.1 },
}

local TYPE_ORDER: { ZombieType } = { "Shambler", "Runner", "Batter", "Breaker", "Brute" }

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
		Shambler = 0,
		Runner = 0,
		Batter = 0,
		Breaker = 0,
		Brute = 0,
	}
	local sum = 0
	for _, name in TYPE_ORDER do
		local weight = weights[name] or 0
		local n = math.floor(quota * weight + 0.5)
		counts[name] = n
		sum += n
	end
	counts.Shambler = math.max(0, counts.Shambler + (quota - sum))
	return counts
end

function Balance.rollCall(quota: number, wave: number): { ZombieType }
	local weights = Balance.SchoolMix[wave] or Balance.SchoolMix[1]
	local counts = Balance.allocate(quota, weights)
	local list: { ZombieType } = {}
	for _, name in TYPE_ORDER do
		for _ = 1, counts[name] do
			table.insert(list, name)
		end
	end
	for i = #list, 2, -1 do
		local j = math.random(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

function Balance.entranceFor(typeName: ZombieType, wave: number): string
	if wave == 1 then
		return "Front"
	end
	if typeName == "Runner" then
		return "Court"
	end
	if typeName == "Breaker" or typeName == "Brute" then
		return "Back"
	end
	return "Front"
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
