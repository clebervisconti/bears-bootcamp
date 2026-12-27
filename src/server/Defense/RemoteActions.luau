--!strict
--[[
	One remote, server-known actions. Debug actions only run from the Studio bindable.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Names =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Defense"):WaitForChild("Names"))
local ToastGate = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Defense"):WaitForChild("ToastGate")
)

local BuildService = require(script.Parent.BuildService)
local CombatService = require(script.Parent.CombatService)
local PauseService = require(script.Parent.PauseService)
local PlayerState = require(script.Parent.PlayerState)
local ShopService = require(script.Parent.ShopService)
local Toast = require(script.Parent.Toast)
local WaveService = require(script.Parent.WaveService)
local WeekService = require(script.Parent.WeekService)
local ZombieService = require(script.Parent.ZombieService)
local TowerService = require(script.Parent.TowerService)
local CrateService = require(script.Parent.CrateService)

local RemoteActions = {}

-- Campaign mode claims some actions (ready, skip, retry, restartAct) and blocks
-- defense-only ones. Returns handled, reason. Nil in "defesa".
export type CampaignHandler = (Player, string, any, any) -> (boolean, string?)
local campaignHandler: CampaignHandler? = nil

function RemoteActions.useCampaign(fn: CampaignHandler)
	campaignHandler = fn
end

local lastAt: { [string]: number } = {}
-- Cycle 7c item 5: when each refused-buy toast was last sent (per bear and reason).
local refusedAt: { [string]: number } = {}
local MIN = {
	ready = 0.2,
	pause = 0.1,
	buy = 0.25,
	equip = 0.15,
	swing = 0.05,
	reload = 0.15,
	place = 0.2,
	retry = 1,
	restartAct = 1,
	teleport = 3,
	role = 0.4,
	challenge = 0.4,
	hat = 0.4,
	skip = 0.1,
	signal = 1.2,
	claim = 0.4,
	sawShop = 0.4,
	night = 2,
	upgrade = 0.4,
	crate = 0.6,
	-- Campaign items (E6).
	item = 0.25,
	-- Campaign bear switch (E8, cycle 4).
	bear = 0.5,
	itemCancel = 0.1,
}

local function finiteVector(v: any): Vector3?
	if typeof(v) ~= "Vector3" then
		return nil
	end
	if v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z then
		return nil
	end
	if math.abs(v.X) > 2000 or math.abs(v.Y) > 2000 or math.abs(v.Z) > 2000 then
		return nil
	end
	return v
end

function RemoteActions.handle(
	player: Player,
	action: any,
	a: any,
	b: any,
	fromStudio: boolean?,
	c: any?
): string?
	if typeof(action) ~= "string" or not player or not player.Parent then
		return nil
	end
	if
		action == "debugHurt"
		or action == "debugCoins"
		or action == "debugKill"
		or action == "debugMaterials"
		or action == "debugSpawn"
		or action == "debugNight"
	then
		if not fromStudio or not RunService:IsStudio() then
			return nil
		end
		if action == "debugMaterials" and typeof(a) == "number" and a > 0 and a <= 100 then
			for _, m in { "Wood", "Stone", "Metal", "Trap" } do
				PlayerState.addMaterial(player, m, a)
			end
			return "materials"
		end
		if action == "debugHurt" and typeof(a) == "number" then
			PlayerState.hurt(player, a, nil)
			return "hurt"
		end
		if
			action == "debugSpawn" and (a == "Zombie" or a == "Lava" or a == "King" or a == "Yard")
		then
			ZombieService.enqueue(a, 1)
			return "spawn"
		end
		if action == "debugNight" and (a == "yard" or a == "church") then
			return if WaveService.debugOpen(a) then "night" else "locked"
		end
		if action == "debugCoins" and typeof(a) == "number" and a > 0 and a <= 5000 then
			PlayerState.addCoins(player, a)
			return "coins"
		end
		if action == "debugKill" then
			local Workspace = game:GetService("Workspace")
			local folder = Workspace:FindFirstChild("Zombies")
			if not folder then
				return "none"
			end
			for _, child in folder:GetChildren() do
				if child:IsA("Model") and child:GetAttribute("Alive") == true then
					ZombieService.hurt(child, 10000, player, false)
					return "killed"
				end
			end
			return "none"
		end
		return nil
	end
	local waitFor = MIN[action]
	if not waitFor then
		return nil
	end
	local stamp = tostring(player.UserId) .. action
	local now = os.clock()
	if lastAt[stamp] and now - lastAt[stamp] < waitFor then
		return nil
	end
	lastAt[stamp] = now
	if campaignHandler then
		local handled, reason = campaignHandler(player, action, a, b)
		if handled then
			return reason
		end
	end
	if action == "restartAct" then
		return nil
	end
	if action == "pause" then
		PauseService.set(player, a == true)
		return nil
	end
	if action == "ready" then
		WaveService.ready(player)
		return nil
	end
	if action == "skip" then
		WaveService.hold(player, a == true)
		return nil
	end
	if action == "signal" and (a == "here" or a == "care" or a == "skip") then
		WaveService.signal(player, a)
		return nil
	end
	if action == "claim" then
		local reason = WeekService.claim(player)
		if reason then
			Toast.send(player, reason)
		end
		return reason
	end
	if action == "sawShop" then
		player:SetAttribute("OpenedShop", true)
		return nil
	end
	if action == "teleport" and typeof(a) == "string" then
		-- Buttons at the top: the school door or the gun shop counter.
		local rec = PlayerState.get(player)
		local character = player.Character
		if not rec or rec.downed or not character or not character.PrimaryPart then
			return "Blocked"
		end
		local where: Vector3? = nil
		if a == "school" then
			where = Vector3.new(6, 4, 16)
		elseif a == "gunshop" then
			for _, inst in CollectionService:GetTagged(Names.Tags.Shop) do
				if inst:IsA("BasePart") and inst.Name == "ShopCounter" then
					-- In front of the counter, facing it.
					where = inst.Position + inst.CFrame.LookVector * 5 + Vector3.new(0, 1.5, 0)
					break
				end
			end
		end
		if not where then
			return "Blocked"
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.SeatPart then
			humanoid.Sit = false
			task.wait()
		end
		character:PivotTo(CFrame.new(where))
		return nil
	end
	if action == "role" and (a == "Builder" or a == "Medic" or a == "Shooter") then
		player:SetAttribute("Role", a)
		return nil
	end
	if action == "challenge" and a == "Knife" then
		player:SetAttribute("Challenge", "Knife")
		local rec = PlayerState.get(player)
		if rec then
			rec.gun = ""
			PlayerState.mirror(player)
			CombatService.sync(player)
		end
		return nil
	end
	if action == "hat" then
		if player:GetAttribute("BearHat") == true then
			return "Owned"
		end
		if not PlayerState.trySpend(player, 30) then
			Toast.send(player, "NeedCoins")
			return "NeedCoins"
		end
		player:SetAttribute("BearHat", true)
		Toast.send(player, "Bought")
		return nil
	end
	if action == "retry" then
		WaveService.retry()
		return nil
	end
	if action == "night" and (a == "yard" or a == "church") then
		local opened = if a == "yard" then WaveService.startYard() else WaveService.startChurch()
		if not opened then
			Toast.send(player, "ChurchLocked")
			return "Locked"
		end
		return nil
	end
	if action == "upgrade" then
		local reason = TowerService.upgrade(player)
		Toast.send(player, if reason then reason else "TowerUp")
		return reason
	end
	if action == "crate" then
		local reason = CrateService.buy(player, nil)
		if reason then
			Toast.send(player, reason)
		end
		return reason
	end
	if action == "buy" and typeof(a) == "string" then
		local reason = ShopService.buy(player, a)
		if reason then
			local key = ToastGate.key(player.UserId, reason)
			local t = os.clock()
			if ToastGate.allow(refusedAt[key], t) then
				refusedAt[key] = t
				Toast.send(player, reason)
			end
		else
			Toast.send(player, "Bought")
			CombatService.sync(player)
			if a == "Hammer" or a == "Bat" or a == "Pistol" or a == "Pump" then
				CombatService.prefer(player, a)
				player:SetAttribute("BuyFlash", os.clock())
			end
		end
		return reason
	end
	if action == "equip" and typeof(a) == "string" then
		if PlayerState.equip(player, a) then
			CombatService.prefer(player, a)
		end
		return nil
	end
	if action == "swing" then
		local dir = finiteVector(a)
		if not dir then
			return nil
		end
		local reason = CombatService.swing(player, dir)
		if reason then
			Toast.send(player, reason)
		end
		return reason
	end
	if action == "reload" then
		local reason = CombatService.reload(player)
		if reason then
			Toast.send(player, reason)
		end
		return reason
	end
	if action == "place" and typeof(a) == "string" then
		local where = finiteVector(b)
		if not where then
			Toast.send(player, "Blocked")
			return "Blocked"
		end
		-- c: quarter turns the player picked (R key / rotate button), or nil for "face me".
		local turn = if typeof(c) == "number" and c == c
			then math.clamp(math.floor(c), 0, 3)
			else nil
		local reason = BuildService.place(player, a, where, turn)
		if reason then
			Toast.send(player, reason)
		end
		return reason
	end
	return nil
end

function RemoteActions.forget(player: Player)
	CombatService.clearPlayer(player)
end

return RemoteActions
