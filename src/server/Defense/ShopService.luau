--!strict
--[[
	Secretariat shop. Prices and unlock order live on the server.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local PlayerState = require(script.Parent.PlayerState)

local ShopService = {}

local WEAPONS = { Hammer = true, Bat = true, Pistol = true, Pump = true }

local function nearShop(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	for _, inst in CollectionService:GetTagged(Names.Tags.Shop) do
		if inst:IsA("BasePart") and (inst.Position - root.Position).Magnitude <= 14 then
			return true
		end
	end
	return false
end

function ShopService.buy(player: Player, itemId: string): string?
	if typeof(itemId) ~= "string" then
		return "CantNow"
	end
	local rec = PlayerState.get(player)
	if not rec or rec.downed or rec.finished then
		return "CantNow"
	end
	if not nearShop(player) then
		return "TooFar"
	end
	if WEAPONS[itemId] then
		if rec.owned[itemId] then
			return "Owned"
		end
		local previous = Balance.previousWeapon(itemId :: any)
		if previous and not rec.owned[previous] then
			return "Locked"
		end
		local spec = Balance.Weapons[itemId :: any]
		if not spec then
			return "CantNow"
		end
		if not PlayerState.trySpend(player, spec.price) then
			return "NeedCoins"
		end
		PlayerState.grantWeapon(player, itemId)
		return nil
	end
	if itemId == "PistolAmmo" or itemId == "PumpAmmo" then
		local pack = Balance.Ammo[itemId]
		if not rec.owned[pack.weapon] then
			return "Locked"
		end
		if PlayerState.ammoFull(player, pack.weapon) then
			return "Full"
		end
		if not PlayerState.trySpend(player, pack.price) then
			return "NeedCoins"
		end
		PlayerState.addAmmo(player, pack.weapon, pack.amount)
		return nil
	end
	if itemId == "Trap" then
		if not PlayerState.trySpend(player, Balance.TrapPrice) then
			return "NeedCoins"
		end
		PlayerState.addMaterial(player, "Trap", 1)
		return nil
	end
	if itemId == "Pieces" then
		if not PlayerState.trySpend(player, Balance.ShopPiecePrice) then
			return "NeedCoins"
		end
		-- Reserve pile at the counter: 8 wood for the bear who paid.
		PlayerState.addMaterial(player, "Wood", Balance.ShopPiecePack)
		return nil
	end
	return "CantNow"
end

return ShopService
