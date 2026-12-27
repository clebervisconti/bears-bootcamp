--!strict
--[[
	Server swings and shots. Friendly characters are excluded from the ray.
	Client direction is a unit vector, not a damage number.
]]

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Config = require(Shared:WaitForChild("Config"))

local AmmoRule = require(Shared:WaitForChild("Campaign"):WaitForChild("AmmoRule"))
local Mode = require(Shared:WaitForChild("Campaign"):WaitForChild("Mode"))
local PlayerState = require(script.Parent.PlayerState)

-- Campaign-only ammo rules (cycle 5 item 4); defense unchanged.
local CAMPAIGN = Mode.resolve() == "campanha"
local Toast = require(script.Parent.Toast)
local ZombieService = require(script.Parent.ZombieService)

local CombatService = {}

local lastSwing: { [Player]: number } = {}
local lastMiss: { [Player]: number } = {}
local reloadToken: { [Player]: {} } = {}

local function unit(v: Vector3): Vector3?
	if typeof(v) ~= "Vector3" then
		return nil
	end
	if v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z then
		return nil
	end
	local mag = v.Magnitude
	if mag < 0.4 or mag > 1.6 then
		return nil
	end
	return v.Unit
end

-- Cleber's library handgun is the pistol's look. Its own scripts were stripped.
local function templateTool(id: string): Tool?
	if id ~= "Pistol" then
		return nil
	end
	local folder = ServerStorage:FindFirstChild("PropTemplates")
	local template = folder and folder:FindFirstChild("Pistol")
	if not template or not template:IsA("Tool") then
		return nil
	end
	local tool = template:Clone()
	tool.Name = id
	tool.ToolTip = id
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("WeaponId", id)
	local handle = tool:FindFirstChild("Handle")
	local grip = handle and handle:FindFirstChild("HandleAttachment")
	if grip and grip:IsA("Attachment") then
		tool.Grip = grip.CFrame
	end
	for _, d in tool:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("WeldConstraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.Massless = true
		elseif d:IsA("PointLight") or d:IsA("Smoke") then
			d.Enabled = false
		end
	end
	return tool
end

local function makeTool(id: string): Tool
	local fromTemplate = templateTool(id)
	if fromTemplate then
		return fromTemplate
	end
	local tool = Instance.new("Tool")
	tool.Name = id
	tool.ToolTip = id
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("WeaponId", id)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.Color = Config.Colors.SchoolWhite
	if id == "Knife" then
		handle.Size = Vector3.new(0.25, 1.2, 0.4)
		handle.Color = Config.Colors.SchoolBlack
	elseif id == "Hammer" then
		handle.Size = Vector3.new(0.4, 1.4, 0.8)
		handle.Color = Config.Colors.SchoolRed
	elseif id == "Bat" then
		handle.Size = Vector3.new(0.35, 2.4, 0.35)
		handle.Color = Config.Colors.SchoolWhite
	elseif id == "Pistol" then
		handle.Size = Vector3.new(0.45, 0.7, 1.3)
		handle.Color = Config.Colors.SchoolRed
	else
		handle.Size = Vector3.new(0.55, 0.7, 2.2)
		handle.Color = Config.Colors.SchoolBlack
	end
	handle.Parent = tool
	return tool
end

local function strip(player: Player)
	local function scan(container: Instance?)
		if not container then
			return
		end
		for _, child in container:GetChildren() do
			if child:IsA("Tool") and child:GetAttribute("WeaponId") then
				child:Destroy()
			end
		end
	end
	scan(player:FindFirstChild("Backpack"))
	scan(player.Character)
end

function CombatService.sync(player: Player)
	local rec = PlayerState.get(player)
	local backpack = player:FindFirstChild("Backpack")
	if not rec or not backpack or rec.downed or rec.finished then
		if rec and (rec.downed or rec.finished) then
			strip(player)
		end
		return
	end
	strip(player)
	if player:GetAttribute("Challenge") == "Knife" then
		rec.gun = ""
	end
	-- Fixed order: gun in slot 1, melee in slot 2. Spawn with the gun in hand (QA B1).
	local gun: Tool? = nil
	if rec.gun ~= "" then
		gun = makeTool(rec.gun)
		gun.Parent = backpack
	end
	local melee = makeTool(rec.melee)
	melee.Parent = backpack
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:EquipTool(gun or melee)
	end
end

function CombatService.prefer(player: Player, id: string)
	CombatService.sync(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local function find(container: Instance?): Tool?
		if not container then
			return nil
		end
		for _, child in container:GetChildren() do
			if child:IsA("Tool") and child:GetAttribute("WeaponId") == id then
				return child
			end
		end
		return nil
	end
	local tool = find(player.Character) or find(player:FindFirstChild("Backpack"))
	if tool then
		humanoid:EquipTool(tool)
	end
end

function CombatService.onCharacter(player: Player, _character: Model)
	task.spawn(function()
		player:WaitForChild("Backpack", 5)
		CombatService.sync(player)
	end)
end

local function excludePlayers(extra: Instance?): { Instance }
	local list = {}
	if extra then
		table.insert(list, extra)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	return list
end

local function puff(position: Vector3)
	local puffPart = Instance.new("Part")
	puffPart.Name = "MuzzlePuff"
	puffPart.Shape = Enum.PartType.Ball
	puffPart.Size = Vector3.new(0.7, 0.7, 0.7)
	puffPart.Color = Color3.fromRGB(255, 190, 80)
	puffPart.Material = Enum.Material.Neon
	puffPart.Anchored = true
	puffPart.CanCollide = false
	puffPart.CanQuery = false
	puffPart.CFrame = CFrame.new(position)
	puffPart.Parent = Workspace
	task.delay(0.12, function()
		if puffPart.Parent then
			puffPart:Destroy()
		end
	end)
end

-- A short bright streak from the gun to where the shot landed, so every
-- shot is visible.
local function tracer(from: Vector3, to: Vector3, hit: boolean)
	local length = (to - from).Magnitude
	if length < 0.2 then
		return
	end
	local streak = Instance.new("Part")
	streak.Name = "ShotTracer"
	streak.Size = Vector3.new(0.18, 0.18, length)
	streak.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	streak.Color = if hit then Color3.fromRGB(80, 220, 120) else Color3.fromRGB(180, 180, 190)
	streak.Material = Enum.Material.Neon
	streak.Anchored = true
	streak.CanCollide = false
	streak.CanQuery = false
	streak.CanTouch = false
	streak.CastShadow = false
	streak.Parent = Workspace
	task.delay(0.08, function()
		streak:Destroy()
	end)
end

local function showHitMark(model: Model, root: BasePart, damage: number)
	local board = Instance.new("BillboardGui")
	board.Name = "HitMark"
	board.Size = UDim2.fromOffset(72, 32)
	board.StudsOffset = Vector3.new(0, 3.2, 0)
	board.AlwaysOnTop = true
	board.MaxDistance = 120
	board.Parent = root
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "-" .. tostring(math.floor(damage + 0.5))
	label.TextColor3 = Color3.fromRGB(255, 70, 70)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 22
	label.Parent = board
	local mark = Instance.new("Highlight")
	mark.FillColor = Color3.fromRGB(255, 240, 160)
	mark.FillTransparency = 0.35
	mark.OutlineTransparency = 0.2
	mark.Parent = model
	task.delay(0.4, function()
		board:Destroy()
		mark:Destroy()
	end)
end

local function applyGunDamage(
	player: Player,
	model: Model,
	origin: Vector3,
	range: number,
	damage: number,
	knock: boolean?
)
	local root = model.PrimaryPart
	local dist = if root then (root.Position - origin).Magnitude else 0
	local scaled = damage
	if player:GetAttribute("Role") == "Shooter" then
		scaled *= 1.1
	end
	if range >= 30 and dist > 12 then
		scaled = scaled * math.clamp(1 - (dist - 12) / 28, 0.35, 1)
	end
	ZombieService.hurt(model, scaled, player, knock)
	if root then
		showHitMark(model, root, scaled)
	end
end

-- A spherecast that starts inside a zombie reports nothing. Point-blank
-- shots (playtest BB-002) look for a zombie already around the muzzle.
local function closeZombie(player: Player, origin: Vector3, direction: Vector3): Model?
	local folder = Workspace:FindFirstChild("Zombies")
	if not folder then
		return nil
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local parts = Workspace:GetPartBoundsInRadius(origin + direction * 1.5, 2.5, params)
	local best: Model? = nil
	local bestDist = math.huge
	for _, part in parts do
		local model = ZombieService.modelFromHit(part)
		local root = model and model.PrimaryPart
		if model and root then
			local offset = root.Position - origin
			local dist = offset.Magnitude
			local facing = if dist < 4 then -1 else 0.5
			if dist > 0.05 and dist < bestDist and offset.Unit:Dot(direction) > facing then
				local block = RaycastParams.new()
				block.FilterType = Enum.RaycastFilterType.Exclude
				local list = excludePlayers(player.Character)
				table.insert(list, model)
				block.FilterDescendantsInstances = list
				block.RespectCanCollide = true
				local wall = Workspace:Raycast(origin, offset, block)
				if not wall or wall.Distance > dist - 1 then
					best = model
					bestDist = dist
				end
			end
		end
	end
	return best
end

local function rayHit(
	player: Player,
	origin: Vector3,
	direction: Vector3,
	range: number,
	damage: number,
	knock: boolean?
)
	local close = closeZombie(player, origin, direction)
	if close then
		local root = close.PrimaryPart
		tracer(origin, if root then root.Position else origin + direction * 3, true)
		applyGunDamage(player, close, origin, range, damage, knock)
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = excludePlayers(player.Character)
	params.RespectCanCollide = true
	-- Start behind the chest so a zombie overlapping the player is not the cast origin.
	local pulled = origin - direction * 1.5
	local hit = Workspace:Spherecast(pulled, 0.6, direction * (range + 1.5), params)
	local direct = if hit then ZombieService.modelFromHit(hit.Instance) else nil
	tracer(origin, if hit then hit.Position else origin + direction * range, direct ~= nil)
	if direct then
		applyGunDamage(player, direct, origin, range, damage, knock)
		return true
	end
	-- A doorway frame sits in front of the zombie. A shot aimed at it still counts
	-- when the zombie is in that cone and the wall is only a few studs in front.
	local folder = Workspace:FindFirstChild("Zombies")
	local best: Model? = nil
	local bestDist = range
	if folder then
		for _, inst in folder:GetChildren() do
			if inst:IsA("Model") and inst:GetAttribute("Alive") == true and inst.PrimaryPart then
				local zroot = inst.PrimaryPart
				local offset = zroot.Position - origin
				local dist = offset.Magnitude
				if dist > 0.5 and dist < bestDist and offset.Unit:Dot(direction) > 0.82 then
					local block = RaycastParams.new()
					block.FilterType = Enum.RaycastFilterType.Exclude
					local list = excludePlayers(player.Character)
					table.insert(list, inst)
					block.FilterDescendantsInstances = list
					block.RespectCanCollide = true
					local wall = Workspace:Raycast(origin, offset, block)
					if not wall or wall.Distance + 8 >= dist then
						best = inst
						bestDist = dist
					end
				end
			end
		end
	end
	if best and best.PrimaryPart then
		tracer(origin, best.PrimaryPart.Position, true)
		applyGunDamage(player, best, origin, range, damage, knock)
		return true
	end
	return false
end

local function melee(player: Player, dir: Vector3, id: string): string?
	local spec = Balance.Weapons[id :: any]
	local rec = PlayerState.get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not spec or not rec or not root or not root:IsA("BasePart") then
		return "CantNow"
	end
	local now = os.clock()
	local previous = lastSwing[player] or 0
	if now - previous < spec.swing * 0.85 then
		return nil
	end
	lastSwing[player] = now
	reloadToken[player] = {}
	rec.reloading = false
	local origin = root.Position + Vector3.new(0, 1, 0)
	local bestModel: Model? = nil
	local bestDist = spec.reach
	local zombies = Workspace:FindFirstChild("Zombies")
	local bodies = if zombies then zombies:GetChildren() else {}
	for _, inst in bodies do
		if inst:IsA("Model") and inst:GetAttribute("Alive") == true then
			local zroot = inst.PrimaryPart
			if zroot then
				local offset = zroot.Position - origin
				local dist = offset.Magnitude
				local facing = if dist <= 3.5 then -1 else 0.2
				if
					dist <= spec.reach
					and dist > 0.05
					and offset.Unit:Dot(dir) > facing
					and dist < bestDist
				then
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = { character, inst }
					params.RespectCanCollide = true
					local blocked = Workspace:Raycast(origin, offset, params)
					if not blocked or blocked.Distance > dist - 1.5 then
						bestModel = inst
						bestDist = dist
					end
				end
			end
		end
	end
	if bestModel then
		ZombieService.hurt(bestModel, spec.damage, player, spec.knock == true)
		local zroot = bestModel.PrimaryPart
		if zroot then
			showHitMark(bestModel, zroot, spec.damage)
		end
		if id == "Hammer" then
			ZombieService.stun(bestModel, spec.stun or 0.3)
		end
	end
	return nil
end

local function spendMag(player: Player, id: string): boolean
	local rec = PlayerState.get(player)
	if not rec then
		return false
	end
	if id == "Pistol" then
		if rec.pistolMag <= 0 then
			return false
		end
		rec.pistolMag -= 1
		PlayerState.mirror(player)
		return true
	end
	if id == "Pump" then
		if rec.pumpMag <= 0 then
			return false
		end
		rec.pumpMag -= 1
		PlayerState.mirror(player)
		return true
	end
	return true
end

function CombatService.reload(player: Player): string?
	local rec = PlayerState.get(player)
	if not rec or rec.downed or rec.finished or rec.gun == "" then
		return "CantNow"
	end
	local id = rec.gun
	local spec = Balance.Weapons[id :: any]
	if not spec or spec.kind ~= "gun" then
		return "CantNow"
	end
	if CAMPAIGN then
		-- Never "Recarregando" with nothing to load.
		local mag = if id == "Pistol" then rec.pistolMag else rec.pumpMag
		local reserve = if id == "Pistol" then rec.pistolReserve else rec.pumpReserve
		if not AmmoRule.canReload(mag, spec.mag :: number, reserve) then
			if reserve <= 0 and mag <= 0 then
				rec.gun = ""
				rec.reloading = false
				PlayerState.mirror(player)
				CombatService.sync(player)
				return "NoAmmoKnife"
			end
			return if reserve <= 0 then "NoAmmo" else nil
		end
	end
	local token = {}
	reloadToken[player] = token
	rec.reloading = true
	PlayerState.mirror(player)
	task.spawn(function()
		if id == "Pistol" then
			task.wait(spec.reload)
			if reloadToken[player] ~= token then
				return
			end
			local live = PlayerState.get(player)
			if not live then
				return
			end
			local need = (spec.mag :: number) - live.pistolMag
			local take = math.min(need, live.pistolReserve)
			live.pistolMag += take
			live.pistolReserve -= take
			live.reloading = false
			PlayerState.mirror(player)
		else
			while reloadToken[player] == token do
				local live = PlayerState.get(player)
				if not live or live.pumpMag >= (spec.mag :: number) or live.pumpReserve <= 0 then
					break
				end
				task.wait(spec.reload)
				if reloadToken[player] ~= token then
					return
				end
				live = PlayerState.get(player)
				if not live then
					return
				end
				if live.pumpReserve > 0 and live.pumpMag < (spec.mag :: number) then
					live.pumpMag += 1
					live.pumpReserve -= 1
					PlayerState.mirror(player)
				end
			end
			local live = PlayerState.get(player)
			if live and reloadToken[player] == token then
				live.reloading = false
				PlayerState.mirror(player)
			end
		end
	end)
	return "Reloading"
end

function CombatService.swing(player: Player, direction: Vector3): string?
	local dir = unit(direction)
	local rec = PlayerState.get(player)
	if not dir or not rec or rec.downed or rec.finished then
		return "CantNow"
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local id = tool and tool:GetAttribute("WeaponId")
	if typeof(id) ~= "string" or not rec.owned[id] then
		id = rec.melee
	end
	local spec = Balance.Weapons[id :: any]
	if not spec then
		return "CantNow"
	end
	if spec.kind == "melee" then
		return melee(player, dir, id)
	end
	if rec.reloading and id == "Pistol" then
		return "Reloading"
	end
	local now = os.clock()
	if now - (lastSwing[player] or 0) < spec.swing * 0.85 then
		return nil
	end
	if not spendMag(player, id) then
		local reserve = if id == "Pistol" then rec.pistolReserve else rec.pumpReserve
		if reserve <= 0 then
			rec.gun = ""
			rec.reloading = false
			PlayerState.mirror(player)
			CombatService.sync(player)
			return if CAMPAIGN then "NoAmmoKnife" else "EmptyMelee"
		end
		CombatService.reload(player)
		return "NoAmmo"
	end
	lastSwing[player] = now
	if CAMPAIGN then
		-- Last bullet and no reserve: melee at once, said on the edge.
		local mag = if id == "Pistol" then rec.pistolMag else rec.pumpMag
		local reserve = if id == "Pistol" then rec.pistolReserve else rec.pumpReserve
		if AmmoRule.afterShot(mag, reserve) == "melee" then
			task.defer(function()
				local live = PlayerState.get(player)
				if live and live.gun == id then
					live.gun = ""
					live.reloading = false
					PlayerState.mirror(player)
					CombatService.sync(player)
					Toast.send(player, "NoAmmoKnife")
				end
			end)
		end
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return "CantNow"
	end
	-- Start at the chest, not in front of it: a ray that starts inside a
	-- zombie standing right next to the player would miss it.
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local tip = tool and tool:FindFirstChild("Handle")
	puff(if tip and tip:IsA("BasePart") then tip.Position else origin + dir * 2)
	local landed = false
	if id == "Pump" then
		for _ = 1, spec.pellets :: number do
			local rx = math.rad((math.random() - 0.5) * 10)
			local ry = math.rad((math.random() - 0.5) * 10)
			local shot = (CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(rx, ry, 0)).LookVector
			if rayHit(player, origin, shot, spec.reach, spec.damage, false) then
				landed = true
			end
		end
	else
		landed = rayHit(player, origin, dir, spec.reach, spec.damage, false)
	end
	if not landed and os.clock() - (lastMiss[player] or 0) > 1.4 then
		lastMiss[player] = os.clock()
		Toast.send(player, "ShotMiss")
	end
	return nil
end

function CombatService.clearPlayer(player: Player)
	lastSwing[player] = nil
	reloadToken[player] = nil
end

return CombatService
