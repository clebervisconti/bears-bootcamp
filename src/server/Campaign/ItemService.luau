--!strict
--[[
	Campaign items (E6). Server-authoritative: the inventory lives here, the
	client only asks to use a slot. Every request is checked for type, state,
	distance and count before anything happens (roblox-security).

	Slots: kit (hold 3 s still, self or a teammate within 6 studs), suco
	(1 s, can walk), throw (Apito lures, Gosma marks a zombie others follow,
	Espuma slows zombies in a circle), alarm (Despertador, used through the
	world prompt on a sleeping teammate; see CampaignService).

	Mirror on player attributes for the HUD:
	  ItemKit, ItemSuco, ItemThrow (id or ""), ItemThrowN, ItemAlarm,
	  ItemUse (slot being used or ""), ItemUseEnd (server time it finishes).

	Remote actions (through DefenseAction -> RemoteActions -> CampaignService):
	  "item", slot, target   slot = "kit" | "suco" | "throw"
	                         target = Player (kit) or Vector3 (throw)
	  "itemCancel"
	Shop ids (ShopService hook): Kit, Suco, Apito, Gosma, Espuma, Despertador.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local ItemRule = require(Shared:WaitForChild("Campaign"):WaitForChild("ItemRule"))

local Defense = script.Parent.Parent.Defense
local PlayerState = require(Defense.PlayerState)
local Toast = require(Defense.Toast)
local ZombieService = require(Defense.ZombieService)

local ItemService = {}

export type Context = {
	standing: (Player) -> boolean,
	-- Items work only while a chapter is being played or prepared.
	active: () -> boolean,
}

type Use = {
	slot: ItemRule.Slot,
	id: string,
	endAt: number,
	sx: number,
	sz: number,
	target: Player,
}

local ITEMS = Balance.CampaignItems :: ItemRule.Items
local STILL = 2 -- studs a kit user may drift during the 3 s hold

local ctx: Context? = nil
local inventories: { [Player]: ItemRule.Inv } = {}
local uses: { [Player]: Use } = {}
local checkpoints: { [number]: { [number]: ItemRule.Inv } } = {}
local effects: Folder? = nil
local started = false

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function effectsFolder(): Folder
	if effects and effects.Parent then
		return effects
	end
	local f = Instance.new("Folder")
	f.Name = "Arremessos"
	f.Parent = Workspace
	effects = f
	return f
end

local function mirror(player: Player)
	local inv = inventories[player]
	if not inv then
		return
	end
	player:SetAttribute("ItemKit", inv.kit)
	player:SetAttribute("ItemSuco", inv.suco)
	player:SetAttribute("ItemThrow", inv.throw)
	player:SetAttribute("ItemThrowN", inv.throwN)
	player:SetAttribute("ItemAlarm", inv.alarm)
	local use = uses[player]
	player:SetAttribute("ItemUse", if use then use.slot else "")
	player:SetAttribute("ItemUseEnd", if use then use.endAt else 0)
end

local function standing(player: Player): boolean
	local c = ctx
	return c ~= nil and c.standing(player)
end

local function active(): boolean
	local c = ctx
	return c ~= nil and c.active()
end

local function energyOf(player: Player): number
	local rec = PlayerState.get(player)
	return if rec then rec.health else 0
end

local function cancel(player: Player, toast: string?)
	if uses[player] then
		uses[player] = nil
		mirror(player)
		if toast then
			Toast.send(player, toast)
		end
	end
end

-- Public API -------------------------------------------------------------

function ItemService.join(player: Player)
	if not inventories[player] then
		inventories[player] = ItemRule.new()
	end
	mirror(player)
end

function ItemService.leave(player: Player)
	inventories[player] = nil
	uses[player] = nil
end

function ItemService.inventory(player: Player): ItemRule.Inv?
	return inventories[player]
end

-- Pickups and the rest-room cabinet. Returns ok and a toast reason.
function ItemService.grant(player: Player, id: string): (boolean, string?)
	local inv = inventories[player]
	if not inv then
		return false, "CantNow"
	end
	local ok, reason = ItemRule.add(inv, ITEMS, id)
	if ok then
		mirror(player)
	end
	return ok, reason
end

-- Shop hook: returns nil on success or a toast reason (ShopService contract).
function ItemService.buy(player: Player, id: string): string?
	local spec = ITEMS[id]
	local inv = inventories[player]
	if not spec or not inv then
		return "CantNow"
	end
	local ok, reason = ItemRule.canAdd(inv, ITEMS, id)
	if not ok then
		return reason or "CantNow"
	end
	if not PlayerState.trySpend(player, spec.price) then
		return "NeedCoins"
	end
	ItemRule.add(inv, ITEMS, id)
	mirror(player)
	return nil
end

function ItemService.isItem(id: any): boolean
	return typeof(id) == "string" and ITEMS[id] ~= nil
end

-- Despertador: CampaignService wakes the bear; this only spends the item.
function ItemService.takeAlarm(player: Player): boolean
	local inv = inventories[player]
	if not inv or ItemRule.take(inv, "alarm") == nil then
		return false
	end
	mirror(player)
	return true
end

-- Checkpoints: the inventory goes back with the R$ and weapons on retry.
function ItemService.checkpoint(chapter: number)
	local snap: { [number]: ItemRule.Inv } = {}
	for player, inv in inventories do
		snap[player.UserId] = ItemRule.copy(inv)
	end
	checkpoints[chapter] = snap
end

function ItemService.restore(chapter: number)
	local snap = checkpoints[chapter]
	for player in inventories do
		local saved = snap and snap[player.UserId]
		inventories[player] = if saved then ItemRule.copy(saved) else ItemRule.new()
		uses[player] = nil
		mirror(player)
	end
end

function ItemService.resetAll()
	table.clear(checkpoints)
	for player in inventories do
		inventories[player] = ItemRule.new()
		uses[player] = nil
		mirror(player)
	end
	local f = effects
	if f then
		f:ClearAllChildren()
	end
end

-- For CampaignStore (save): a plain copy.
function ItemService.export(player: Player): ItemRule.Inv?
	local inv = inventories[player]
	return if inv then ItemRule.copy(inv) else nil
end

function ItemService.import(player: Player, inv: ItemRule.Inv)
	inventories[player] = ItemRule.copy(inv)
	mirror(player)
end

-- Throw effects -----------------------------------------------------------

local function sound(parent: Instance, id: string, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.RollOffMaxDistance = 80
	s.Parent = parent
	s:Play()
end

local function landingPoint(player: Player, from: Vector3, target: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { effectsFolder() }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(from, target - from, params)
	local land = if hit then hit.Position + hit.Normal * 0.3 else target
	-- Drop to the floor below so the effect sits on the ground.
	local down = Workspace:Raycast(land + Vector3.new(0, 1, 0), Vector3.new(0, -40, 0), params)
	return if down then down.Position else land
end

local function projectile(from: Vector3, to: Vector3, color: Color3): number
	local ball = Instance.new("Part")
	ball.Name = "Arremesso"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(0.8, 0.8, 0.8)
	ball.Color = color
	ball.Material = Enum.Material.Neon
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CFrame = CFrame.new(from)
	ball.Parent = effectsFolder()
	local flight = math.clamp((to - from).Magnitude / 45, 0.25, 0.8)
	-- Two tweens make a small arc: up to the middle, then down to the target.
	local mid = (from + to) / 2 + Vector3.new(0, math.min(8, (to - from).Magnitude * 0.25), 0)
	local up = TweenService:Create(
		ball,
		TweenInfo.new(flight / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = CFrame.new(mid) }
	)
	up.Completed:Connect(function()
		TweenService:Create(
			ball,
			TweenInfo.new(flight / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = CFrame.new(to) }
		):Play()
	end)
	up:Play()
	task.delay(flight + 0.05, function()
		ball:Destroy()
	end)
	return flight
end

local function marker(at: Vector3, radius: number, color: Color3, seconds: number): Part
	local disc = Instance.new("Part")
	disc.Name = "Efeito"
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.3, radius * 2, radius * 2)
	disc.CFrame = CFrame.new(at + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Color = color
	disc.Material = Enum.Material.SmoothPlastic
	disc.Transparency = 0.45
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Parent = effectsFolder()
	task.delay(seconds, function()
		disc:Destroy()
	end)
	return disc
end

local function applyThrow(id: string, at: Vector3)
	local spec = ITEMS[id]
	local radius = spec.radius or 12
	local seconds = spec.seconds or 6
	if id == "Apito" then
		-- A glowing whistle that chirps: common zombies walk to it.
		local whistle = marker(at, 1.2, Color3.fromRGB(255, 214, 70), seconds)
		whistle.Transparency = 0
		whistle.Material = Enum.Material.Neon
		local light = Instance.new("PointLight")
		light.Range = 14
		light.Color = Color3.fromRGB(255, 220, 120)
		light.Parent = whistle
		for i = 0, math.floor(seconds) - 1 do
			task.delay(i, function()
				if whistle.Parent then
					sound(whistle, "rbxasset://sounds/electronicpingshort.wav", 0.5)
				end
			end)
		end
		ZombieService.lure(at, radius, seconds)
	elseif id == "Gosma" then
		-- Blue goo marks the nearest zombie; the others follow it. With no
		-- zombie near, the puddle itself works like a short lure.
		local marked = ZombieService.nearest(at, 8, true)
		if marked then
			local glow = Instance.new("Highlight")
			glow.Name = "Gosma"
			glow.FillColor = Color3.fromRGB(70, 150, 255)
			glow.OutlineColor = Color3.fromRGB(160, 210, 255)
			glow.FillTransparency = 0.35
			glow.Parent = marked
			task.delay(seconds, function()
				glow:Destroy()
			end)
			ZombieService.follow(marked, radius, seconds)
		else
			marker(at, 3, Color3.fromRGB(70, 150, 255), seconds)
			ZombieService.lure(at, radius, seconds)
		end
	elseif id == "Espuma" then
		-- Soft foam circle: zombies inside walk slowly. No fire, no blast.
		local foam = marker(at, radius, Color3.fromRGB(225, 240, 255), seconds)
		foam.Material = Enum.Material.Foil
		sound(foam, "rbxasset://sounds/swoosh.wav", 0.5)
		ZombieService.slowZone(at, radius, seconds, spec.slow or 0.4)
	end
end

local function throw(player: Player, target: any)
	local inv = inventories[player]
	local root = rootOf(player)
	if not inv or not root or inv.throwN <= 0 then
		Toast.send(player, "ItemNone")
		return
	end
	if typeof(target) ~= "Vector3" then
		-- No target from the client: throw 20 studs ahead.
		target = root.Position + root.CFrame.LookVector * 20
	end
	local from = root.Position + Vector3.new(0, 1.5, 0)
	local x, y, z = ItemRule.throwTarget(
		from.X,
		from.Y,
		from.Z,
		target.X,
		target.Y,
		target.Z,
		Balance.ThrowRange
	)
	if not x or not y or not z then
		return
	end
	local id = ItemRule.take(inv, "throw")
	if not id then
		return
	end
	mirror(player)
	local land = landingPoint(player, from, Vector3.new(x, y, z))
	local spec = ITEMS[id]
	local color = if id == "Apito"
		then Color3.fromRGB(255, 214, 70)
		elseif id == "Gosma" then Color3.fromRGB(70, 150, 255)
		else Color3.fromRGB(225, 240, 255)
	local flight = projectile(from, land, color)
	task.delay(flight, applyThrow, id, land)
	if spec then
		Toast.send(player, "ItemThrown")
	end
end

-- Kit target: a standing teammate within range who needs energy, else self.
local function kitTarget(player: Player, asked: any): Player?
	local root = rootOf(player)
	local spec = ITEMS.Kit
	local range = (spec.range or 6) + 1.5
	local other: Player? = nil
	if typeof(asked) == "Instance" and (asked :: Instance):IsA("Player") then
		other = asked :: Player
	end
	if other and other ~= player then
		local theirs = rootOf(other)
		if
			root
			and theirs
			and inventories[other]
			and standing(other)
			and (theirs.Position - root.Position).Magnitude <= range
			and ItemRule.wouldHeal(energyOf(other), Balance.Health)
		then
			return other
		end
	end
	if ItemRule.wouldHeal(energyOf(player), Balance.Health) then
		return player
	end
	return nil
end

local function startUse(player: Player, slot: ItemRule.Slot, target: any)
	local inv = inventories[player]
	local root = rootOf(player)
	if not inv or not root or uses[player] then
		return
	end
	if ItemRule.count(inv, slot) <= 0 then
		Toast.send(player, "ItemNone")
		return
	end
	local id = if slot == "kit" then "Kit" else "Suco"
	local who: Player? = if slot == "kit"
		then kitTarget(player, target)
		elseif ItemRule.wouldHeal(energyOf(player), Balance.Health) then player
		else nil
	if not who then
		Toast.send(player, "EnergyFull")
		return
	end
	local spec = ITEMS[id]
	uses[player] = {
		slot = slot,
		id = id,
		endAt = Workspace:GetServerTimeNow() + (spec.hold or 1),
		sx = root.Position.X,
		sz = root.Position.Z,
		target = who,
	}
	mirror(player)
end

local function finishUse(player: Player, use: Use)
	uses[player] = nil
	local inv = inventories[player]
	if not inv or ItemRule.take(inv, use.slot) == nil then
		mirror(player)
		return
	end
	local who = use.target
	local amount = ItemRule.healAmount(ITEMS, use.id, player:GetAttribute("Role") :: any)
	if who.Parent and standing(who) then
		PlayerState.setHealth(who, energyOf(who) + amount)
		if who ~= player then
			Toast.send(who, "ItemHealed", amount)
		end
	end
	Toast.send(player, if use.id == "Kit" then "ItemKitUsed" else "ItemJuice", amount)
	mirror(player)
end

local function step()
	local now = Workspace:GetServerTimeNow()
	for player, use in uses do
		local root = rootOf(player)
		if not player.Parent or not root or not standing(player) or not active() then
			cancel(player, nil)
		elseif
			use.slot == "kit"
			and not ItemRule.stillOk(use.sx, use.sz, root.Position.X, root.Position.Z, STILL)
		then
			cancel(player, "ItemMoved")
		elseif use.target ~= player and (not use.target.Parent or not standing(use.target)) then
			cancel(player, "ItemCancelled")
		elseif now >= use.endAt then
			finishUse(player, use)
		end
	end
end

-- Remote entry (already rate-limited by RemoteActions). Returns handled.
function ItemService.handle(player: Player, action: string, a: any, b: any): boolean
	if action == "itemCancel" then
		cancel(player, nil)
		return true
	end
	if action ~= "item" then
		return false
	end
	if typeof(a) ~= "string" or not inventories[player] then
		return true
	end
	if not active() or not standing(player) then
		Toast.send(player, "CantNow")
		return true
	end
	if a == "kit" or a == "suco" then
		startUse(player, a :: ItemRule.Slot, b)
	elseif a == "throw" then
		throw(player, b)
	end
	return true
end

function ItemService.start(context: Context)
	if started then
		return
	end
	started = true
	ctx = context
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.1 then
			acc = 0
			if next(uses) then
				step()
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		ItemService.leave(player)
	end)
end

return ItemService
