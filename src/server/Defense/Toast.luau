--!strict
--[[
	Server toasts are i18n keys plus an optional number. Never raw player text.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local Toast = {}

local remote: RemoteEvent? = nil

local ALLOWED = {
	NeedCoins = true,
	Locked = true,
	Owned = true,
	TooFar = true,
	NoPieces = true,
	NoWood = true,
	NoTrap = true,
	ChestTrap = true,
	NoStone = true,
	NoMetal = true,
	ChestWood = true,
	ChestStone = true,
	ChestMetal = true,
	Blocked = true,
	NoAmmo = true,
	EmptyMelee = true,
	LowAmmo = true,
	ShotMiss = true,
	GetUp = true,
	FellBack = true,
	FellBackOne = true,
	KingComing = true,
	KingNext = true,
	Door = true,
	Trophy = true,
	Outside = true,
	KillPay = true,
	CleanWave = true,
	Reloading = true,
	CantNow = true,
	Bought = true,
	WavePay = true,
	PlacePay = true,
	Crate = true,
	ReadyWait = true,
	Downed = true,
	TowerCap = true,
	TowerMax = true,
	TowerUp = true,
	CrateWood = true,
	CrateStone = true,
	CrateCoins = true,
	CrateScarf = true,
	ChurchLocked = true,
	YardNight = true,
	ChurchNight = true,
	YardSafe = true,
	ChurchSafe = true,
	-- Campaign (Act 1)
	NeedCrank = true,
	WaitAll = true,
	WaitDowned = true,
	SoloGetUp = true,
	DownedHelp = true,
	OutHelp = true,
	Revived = true,
	Woke = true,
	ChapterPay = true,
	ActPay = true,
	ItemAmmo = true,
	ItemJuice = true,
	ItemWood = true,
	PickedLantern = true,
	PumpHint = true,
	PickedCrank = true,
	PickedFuel = true,
	PickedKey = true,
	PickedFuse = true,
	NeedFuel = true,
	DroppedItem = true,
	HelpHint = true,
	NotInCampaign = true,
	BearUnknown = true,
	BearOnlyRest = true,
	BearTaken = true,
	BearPicked = true,
	RoleFromBear = true,
	DoorOpened = true,
	EnergyFull = true,
	-- Campaign items (E6)
	ItemNone = true,
	ItemThrown = true,
	ItemHealed = true,
	ItemKitUsed = true,
	ItemMoved = true,
	ItemCancelled = true,
	ItemFull = true,
	ItemOneThrow = true,
	ItemTaken = true,
	KitTaken = true,
	NoAmmoKnife = true,
	AmmoBox = true,
	AmmoBoxUsed = true,
	AmmoBoxFull = true,
	NeedAlarm = true,
}

local function event(): RemoteEvent
	if remote and remote.Parent then
		return remote
	end
	local folder = ReplicatedStorage:WaitForChild(Remotes.Folder)
	local child = folder:WaitForChild(Remotes.DefenseToast)
	assert(child:IsA("RemoteEvent"))
	remote = child
	return child
end

function Toast.send(player: Player, key: string, amount: number?)
	if not ALLOWED[key] then
		return
	end
	if amount ~= nil and amount ~= amount then
		return
	end
	event():FireClient(player, key, amount)
end

function Toast.all(key: string, amount: number?)
	for _, player in Players:GetPlayers() do
		Toast.send(player, key, amount)
	end
end

return Toast
