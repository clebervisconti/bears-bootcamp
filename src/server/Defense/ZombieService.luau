--!strict
--[[
	At most 30 bodies. The rest of a wave is data.
	MoveTo is reissued so the 8 second timeout does not strand them.
	Death is a short slide and gray cubes, not a ragdoll.
]]

local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Config = require(Shared:WaitForChild("Config"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local ItemRule = require(Shared:WaitForChild("Campaign"):WaitForChild("ItemRule"))
local BodyCheck = require(Shared:WaitForChild("Defense"):WaitForChild("BodyCheck"))
local SpawnSlots = require(Shared:WaitForChild("Defense"):WaitForChild("SpawnSlots"))

local BuildService = require(script.Parent.BuildService)
local CollisionGroups = require(script.Parent.CollisionGroups)
local PauseService = require(script.Parent.PauseService)
local PlayerState = require(script.Parent.PlayerState)

type ZombieType = "Zombie" | "Lava" | "King" | "Yard"
-- at/wander are campaign-only (director spawns). Nil keeps the defense entrances.
-- returns: times this body was already put back (cycle 6 lost/stuck rule).
-- waitSince: first time it found no free spawn slot.
type Queued = {
	typeName: ZombieType,
	wave: number,
	at: CFrame?,
	wander: boolean?,
	returns: number?,
	waitSince: number?,
}

type Agent = {
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	typeName: ZombieType,
	wave: number,
	health: number,
	nextSwing: number,
	nextMove: number,
	lastGoal: Vector3?,
	nextRepath: number,
	computing: boolean,
	waypoints: { PathWaypoint },
	wpIndex: number,
	blockConn: RBXScriptConnection?,
	stunUntil: number,
	alive: boolean,
	id: number,
	cut: boolean,
	wander: boolean,
	-- Campaign map spawn (enqueueAt) and consecutive NoPath results.
	placed: boolean,
	pathFails: number,
	-- Campaign throwables (E6): walk to a point or follow a marked zombie.
	lureUntil: number,
	lureAt: Vector3?,
	lureModel: Model?,
	-- Cycle 6 item 1: lost/stuck bodies.
	returns: number,
	origin: CFrame?,
	track: BodyCheck.Track,
}

local ZombieService = {}

local queue: { Queued } = {}
local agents: { Agent } = {}
local pool: { [string]: { Model } } = {}
local nextId = 0
local lastPop = 0
local popsThisSecond = 0
local popWindow = 0
local started = false
local trophyHandler: (() -> ())? = nil
local trophyHurt: ((number) -> ())? = nil
local alarmHandler: ((boolean) -> ())? = nil
local killedHandler: ((Vector3, string, Player?) -> ())? = nil
local killPay: ((Player?, number, string) -> ())? = nil
-- A campaign zombie with this many NoPath results in a row is stuck (for
-- example behind a locked door) and is removed without a reward.
local STUCK_FAILS = 8
-- Foam zones (campaign Espuma). Empty in "defesa".
local slowZones: { { x: number, z: number, radius: number, untilAt: number, factor: number } } = {}
local activeSite = "school"
-- Campaign wanderers stand around until a bear comes this close (scope §6.3).
local WANDER_NOTICE = 30
-- Cycle 6 item 1 (campaign hooks; nil in "defesa", which keeps its entrances).
-- areaLookup: room rectangle (world x/z) around a spawn point, for free slots.
-- replaceHook: an out-of-sight spawn point of the current chapter.
local areaLookup: ((Vector3) -> SpawnSlots.Area?)? = nil
local replaceHook: ((Vector3) -> CFrame?)? = nil
local lostCount = 0
local stuckCount = 0
local nextSweep = 0
local SWEEP_EVERY = 0.5

local function trophyMatches(inst: Instance): boolean
	local mark = inst:GetAttribute("Site")
	if activeSite == "church" then
		return mark == "church"
	end
	return mark ~= "church"
end

function ZombieService.setSite(nextSite: string)
	activeSite = if nextSite == "church" then "church" else "school"
end

local function trophyPosition(): Vector3?
	for _, inst in CollectionService:GetTagged(Names.Tags.Trophy) do
		if inst:IsA("BasePart") and trophyMatches(inst) then
			-- Aim at the floor in front of the stand, so a path can reach it.
			local approach = inst:GetAttribute("Approach")
			if typeof(approach) == "Vector3" then
				return approach
			end
			local p = inst.Position
			return Vector3.new(p.X, 1, p.Z + 4)
		end
	end
	return nil
end

local function trophyPart(): BasePart?
	for _, inst in CollectionService:GetTagged(Names.Tags.Trophy) do
		if inst:IsA("BasePart") and trophyMatches(inst) then
			return inst
		end
	end
	return nil
end

function ZombieService.onTrophy(fn: () -> ())
	trophyHandler = fn
end

function ZombieService.onTrophyHurt(fn: (number) -> ())
	trophyHurt = fn
end

function ZombieService.onAlarm(fn: (boolean) -> ())
	alarmHandler = fn
end

local function pruneZones(now: number)
	for i = #slowZones, 1, -1 do
		if slowZones[i].untilAt <= now then
			table.remove(slowZones, i)
		end
	end
end

-- Campaign Apito: common zombies within radius walk to `at` for `seconds`.
function ZombieService.lure(at: Vector3, radius: number, seconds: number): number
	local now = os.clock()
	local n = 0
	for _, agent in agents do
		if
			agent.alive
			and agent.typeName ~= "King"
			and (agent.root.Position - at).Magnitude <= radius
		then
			agent.lureUntil = now + seconds
			agent.lureAt = at
			agent.lureModel = nil
			n += 1
		end
	end
	return n
end

-- Campaign Gosma: common zombies within radius of the marked one follow it.
function ZombieService.follow(marked: Model, radius: number, seconds: number): number
	local root = marked:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return 0
	end
	local now = os.clock()
	local n = 0
	for _, agent in agents do
		if
			agent.alive
			and agent.model ~= marked
			and agent.typeName ~= "King"
			and (agent.root.Position - root.Position).Magnitude <= radius
		then
			agent.lureUntil = now + seconds
			agent.lureAt = nil
			agent.lureModel = marked
			n += 1
		end
	end
	return n
end

-- Nearest live zombie model within radius (optionally skipping the King).
function ZombieService.nearest(at: Vector3, radius: number, skipKing: boolean): Model?
	local best: Model? = nil
	local bestD = radius
	for _, agent in agents do
		if agent.alive and not (skipKing and agent.typeName == "King") then
			local d = (agent.root.Position - at).Magnitude
			if d <= bestD then
				best = agent.model
				bestD = d
			end
		end
	end
	return best
end

-- Campaign Espuma: zombies inside the circle walk at `factor` of their speed.
function ZombieService.slowZone(at: Vector3, radius: number, seconds: number, factor: number)
	local now = os.clock()
	pruneZones(now)
	table.insert(
		slowZones,
		{ x = at.X, z = at.Z, radius = radius, untilAt = now + seconds, factor = factor }
	)
	task.delay(seconds + 0.1, function()
		pruneZones(os.clock())
		-- Back to full speed for anyone who was slowed.
		if #slowZones == 0 then
			for _, agent in agents do
				if agent.alive and os.clock() >= agent.stunUntil then
					agent.humanoid.WalkSpeed = (Balance.Zombies :: any)[agent.typeName].speed
				end
			end
		end
	end)
end

-- Campaign: who gets the kill coins. Unset in "defesa", which keeps splitPot.
function ZombieService.setKillPay(fn: (Player?, number, string) -> ())
	killPay = fn
end

-- Campaign: replaces the grey dissolve cubes with another effect (E12-S6,
-- light-blue mist). Unset in "defesa", which keeps the cubes.
local dissolveHook: ((Vector3, Vector3) -> ())? = nil
function ZombieService.setDissolve(fn: (Vector3, Vector3) -> ())
	dissolveHook = fn
end

-- Campaign: told about every defeated zombie (director intensity, act stats).
function ZombieService.onKilled(fn: (Vector3, string, Player?) -> ())
	killedHandler = fn
end

local function poolFolder(): Folder
	local existing = ServerStorage:FindFirstChild("ZombiePool")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "ZombiePool"
	folder.Parent = ServerStorage
	return folder
end

local function liveFolder(): Folder
	local existing = Workspace:FindFirstChild(Names.Zombies)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = Names.Zombies
	folder.Parent = Workspace
	return folder
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function attachWeapon(model: Model, root: BasePart, typeName: ZombieType)
	if model:FindFirstChild("Weapon") then
		return
	end
	local spec = Balance.Zombies[typeName]
	local scale = spec.scale
	local weapon = Instance.new("Part")
	weapon.Name = "Weapon"
	weapon.CanCollide = false
	weapon.CanQuery = false
	weapon.Massless = true
	weapon.Color = Config.Colors.SchoolBlack
	if spec.weapon == "Bat" then
		weapon.Size = Vector3.new(0.35, 2.6 * scale, 0.35)
		weapon.CFrame = root.CFrame * CFrame.new(1.1 * scale, 0.2, -0.4)
	else
		weapon.Size = Vector3.new(0.2, 1.1, 0.45)
		weapon.CFrame = root.CFrame * CFrame.new(1 * scale, 0, -0.6)
	end
	weapon.Parent = model
	weld(root, weapon)
end

-- Cleber's three models (ServerStorage.ZombieTemplates) are the zombies' looks.
-- Their own scripts were stripped; this service moves them. The model is welded,
-- massless and non-colliding, on top of the invisible root that walks.
local SKIN_HEIGHT: { [string]: number } = { Zombie = 5.4, Lava = 5.8, King = 11 }

local function attachSkin(model: Model, root: BasePart, typeName: ZombieType): boolean
	local folder = ServerStorage:FindFirstChild("ZombieTemplates")
	local template = folder and folder:FindFirstChild(typeName)
	if not template or not template:IsA("Model") then
		return false
	end
	local skin = template:Clone()
	skin.Name = "Skin"
	for _, d in skin:GetDescendants() do
		if
			d:IsA("Humanoid")
			or d:IsA("JointInstance")
			or d:IsA("WeldConstraint")
			or d:IsA("Constraint")
			or d:IsA("BodyMover")
			or d:IsA("LuaSourceContainer")
			or d:IsA("Sound")
		then
			d:Destroy()
		end
	end
	local ref = skin:FindFirstChild("HumanoidRootPart")
		or skin:FindFirstChild("Torso")
		or skin:FindFirstChild("UpperTorso")
	local refCF = if ref and ref:IsA("BasePart") then ref.CFrame else skin:GetPivot()
	local look = Vector3.new(refCF.LookVector.X, 0, refCF.LookVector.Z)
	if look.Magnitude < 0.01 then
		look = Vector3.new(0, 0, -1)
	end
	skin.PrimaryPart = nil
	skin.WorldPivot = CFrame.lookAt(refCF.Position, refCF.Position + look)
	skin:PivotTo(CFrame.new())
	skin.WorldPivot = CFrame.new()
	local box, size = skin:GetBoundingBox()
	skin.WorldPivot = CFrame.new(box.Position - Vector3.new(0, size.Y / 2, 0))
	local target = SKIN_HEIGHT[typeName] or 5.5
	if size.Y > 0.1 then
		skin:ScaleTo(skin:GetScale() * target / size.Y)
	end
	local hip = Balance.Zombies[typeName].scale * 1.9
	skin:PivotTo(root.CFrame * CFrame.new(0, -(hip + root.Size.Y / 2), 0))
	for _, d in skin:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.Massless = true
			weld(root, d)
		end
	end
	skin.Parent = model
	attachWeapon(model, root, typeName)
	return true
end

local function makeRig(typeName: ZombieType): Model
	local spec = Balance.Zombies[typeName]
	local scale = spec.scale
	local model = Instance.new("Model")
	model.Name = typeName
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	-- Root floats on HipHeight so zombies step up curbs, lots and the school yard.
	root.Size = Vector3.new(2 * scale, 2.2 * scale, 1.2 * scale)
	root.Transparency = 1
	root.CanCollide = true
	root.Anchored = false
	root.Parent = model
	model.PrimaryPart = root
	local skinned = attachSkin(model, root, typeName)
	if typeName == "Lava" then
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromRGB(255, 110, 30)
		glow.Range = 12
		glow.Brightness = 1.5
		glow.Shadows = false
		glow.Parent = root
	end
	if not skinned then
		-- Fallback block body when a template is missing.
		local torso = Instance.new("Part")
		torso.Name = "Torso"
		torso.Size = Vector3.new(2 * scale, 2.2 * scale, 1 * scale)
		torso.Color = if typeName == "Lava"
			then Color3.fromRGB(255, 90, 20)
			elseif typeName == "King" then Color3.fromRGB(110, 40, 150)
			elseif typeName == "Yard" then Color3.fromRGB(230, 210, 140)
			else Config.Colors.ZombieShirt
		if typeName == "Lava" then
			torso.Material = Enum.Material.Neon
			local glow = Instance.new("PointLight")
			glow.Color = Color3.fromRGB(255, 110, 30)
			glow.Range = 12
			glow.Brightness = 1.5
			glow.Shadows = false
			glow.Parent = torso
		end
		torso.CanCollide = false
		torso.Massless = true
		torso.CFrame = root.CFrame
		torso.Parent = model
		weld(root, torso)
		local legs = Instance.new("Part")
		legs.Name = "Legs"
		legs.Size = Vector3.new(1.7 * scale, 1.9 * scale, 0.9 * scale)
		legs.Color = Color3.fromRGB(50, 50, 60)
		legs.CanCollide = false
		legs.Massless = true
		legs.CFrame = root.CFrame * CFrame.new(0, -2.05 * scale, 0)
		legs.Parent = model
		weld(root, legs)
		local head = Instance.new("Part")
		head.Name = "Head"
		head.Shape = Enum.PartType.Ball
		head.Size = Vector3.new(1.4, 1.4, 1.4) * scale
		head.Color = if typeName == "Lava"
			then Color3.fromRGB(60, 30, 24)
			else Config.Colors.ZombieSkin
		head.CanCollide = false
		head.Massless = true
		head.CFrame = root.CFrame * CFrame.new(0, 1.6 * scale, 0)
		head.Parent = model
		weld(root, head)
		for _, side in { -0.25, 0.25 } do
			local eye = Instance.new("Part")
			eye.Name = "Eye"
			eye.Shape = Enum.PartType.Ball
			eye.Size = Vector3.new(0.18, 0.18, 0.18)
			eye.Color = Config.Colors.SchoolBlack
			eye.CanCollide = false
			eye.CanQuery = false
			eye.Massless = true
			eye.CFrame = head.CFrame * CFrame.new(side, 0.05, -0.55)
			eye.Parent = model
			weld(head, eye)
		end
		if typeName == "King" then
			local crown = Instance.new("Part")
			crown.Name = "Crown"
			crown.Size = Vector3.new(1.3, 0.6, 1.3) * scale
			crown.Color = Color3.fromRGB(255, 200, 40)
			crown.Material = Enum.Material.Neon
			crown.CanCollide = false
			crown.CanQuery = false
			crown.Massless = true
			crown.CFrame = head.CFrame * CFrame.new(0, 0.85 * scale, 0)
			crown.Parent = model
			weld(head, crown)
		end
		local scarf = Instance.new("Part")
		scarf.Name = "Scarf"
		scarf.Size = Vector3.new(1.6 * scale, 0.28, 1.1 * scale)
		scarf.Color = Config.Colors.Scar
		scarf.CanCollide = false
		scarf.CanQuery = false
		scarf.Massless = true
		scarf.CFrame = root.CFrame * CFrame.new(0, 0.7 * scale, 0)
		scarf.Parent = model
		weld(root, scarf)
		local weapon = Instance.new("Part")
		weapon.Name = "Weapon"
		weapon.CanCollide = false
		weapon.CanQuery = false
		weapon.Massless = true
		weapon.Color = Config.Colors.SchoolBlack
		if spec.weapon == "Bat" then
			weapon.Size = Vector3.new(0.35, 2.6 * scale, 0.35)
			weapon.CFrame = root.CFrame * CFrame.new(1.1 * scale, 0.2, -0.4)
		else
			weapon.Size = Vector3.new(0.2, 1.1, 0.45)
			weapon.CFrame = root.CFrame * CFrame.new(1 * scale, 0, -0.6)
		end
		weapon.Parent = model
		weld(root, weapon)
		attachWeapon(model, root, typeName)
	end
	local hum = Instance.new("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.HipHeight = 1.9 * scale
	hum.WalkSpeed = spec.speed
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum.MaxHealth = spec.health
	hum.Health = spec.health
	hum.Parent = model
	for _, state in
		{
			Enum.HumanoidStateType.Climbing,
			Enum.HumanoidStateType.Swimming,
			Enum.HumanoidStateType.Seated,
			Enum.HumanoidStateType.Dead,
		}
	do
		hum:SetStateEnabled(state, false)
	end
	CollectionService:AddTag(model, Names.Tags.Zombie)
	if typeName == "Lava" then
		local embers = Instance.new("ParticleEmitter")
		embers.Name = "Embers"
		embers.Rate = 6
		embers.Lifetime = NumberRange.new(0.2, 0.45)
		embers.Speed = NumberRange.new(0.3, 1)
		embers.LightEmission = 0.3
		embers.Size = NumberSequence.new(0.35)
		embers.Color = ColorSequence.new(Color3.fromRGB(255, 140, 40))
		embers.Parent = root
		for _, d in model:GetDescendants() do
			if d:IsA("ParticleEmitter") and d ~= embers then
				d.Rate = math.min(d.Rate, 4)
				d.LightEmission = math.min(d.LightEmission, 0.3)
				d.Size = NumberSequence.new(0.4)
			end
		end
	end
	if typeName == "King" then
		local cape = Instance.new("Part")
		cape.Name = "Cape"
		cape.Size = Vector3.new(1.8 * scale, 2.2 * scale, 0.15)
		cape.Color = Color3.fromRGB(80, 20, 90)
		cape.CanCollide = false
		cape.CanQuery = false
		cape.Massless = true
		cape.CFrame = root.CFrame * CFrame.new(0, 0.2, 0.8 * scale)
		cape.Parent = model
		weld(root, cape)
	end
	-- Last, so the King's cape and any added part are in the Zombies group too.
	CollisionGroups.apply(model, CollisionGroups.Zombies)
	return model
end

local function entranceCFrame(id: string): CFrame
	local fallback = CFrame.new(0, 4, 60)
	for _, inst in CollectionService:GetTagged(Names.Tags.Entrance) do
		if
			inst:IsA("BasePart")
			and inst.Name:find("Spawn")
			and inst:GetAttribute("EntranceId") == id
		then
			local jitter = Vector3.new(math.random(-3, 3), 0, math.random(-3, 3))
			return inst.CFrame + jitter
		end
	end
	return fallback
end

local function dissolve(position: Vector3, look: Vector3)
	if dissolveHook then
		dissolveHook(position, look)
		return
	end
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then
		flat = Vector3.new(0, 0, 1)
	end
	local slide = position + flat.Unit * 6
	for i = 1, 5 do
		local cube = Instance.new("Part")
		cube.Name = "Dissolve"
		cube.Anchored = true
		cube.CanCollide = false
		cube.CanQuery = false
		cube.Size = Vector3.new(0.7, 0.7, 0.7)
		cube.Color = Color3.fromRGB(140, 140, 140)
		cube.CFrame = CFrame.new(slide + Vector3.new((i - 3) * 0.6, 0.6, 0))
		cube.Parent = Workspace
		task.delay(0.4, function()
			if cube.Parent then
				cube:Destroy()
			end
		end)
	end
end

-- A model is fit for the pool only with its root and humanoid inside it.
local function intact(model: Model): boolean
	local root = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	return root ~= nil and root:IsA("BasePart") and hum ~= nil and hum.Health > 0
end

-- Pool an intact model; destroy a broken one (never reuse it).
local function retire(model: Model, typeName: string)
	if not intact(model) then
		model:Destroy()
		return
	end
	model.Parent = poolFolder()
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	local list = pool[typeName] or {}
	pool[typeName] = list
	table.insert(list, model)
end

local function dropAgent(agent: Agent)
	agent.alive = false
	if agent.blockConn then
		agent.blockConn:Disconnect()
		agent.blockConn = nil
	end
	agent.humanoid.WalkSpeed = 0
	local pos = agent.root.Position
	local look = agent.root.CFrame.LookVector
	retire(agent.model, agent.typeName)
	dissolve(pos, look)
end

function ZombieService.remaining(): number
	local bodies = 0
	for _, agent in agents do
		if agent.alive then
			bodies += 1
		end
	end
	return bodies + #queue
end

function ZombieService.queued(): number
	return #queue
end

function ZombieService.active(): number
	local n = 0
	for _, agent in agents do
		if agent.alive then
			n += 1
		end
	end
	return n
end

function ZombieService.clear()
	table.clear(queue)
	table.clear(slowZones)
	for _, agent in agents do
		if agent.blockConn then
			agent.blockConn:Disconnect()
		end
		agent.alive = false
		retire(agent.model, agent.typeName)
	end
	table.clear(agents)
	local folder = Workspace:FindFirstChild(Names.Zombies)
	if folder then
		folder:ClearAllChildren()
	end
end

-- Campaign: defeats every live zombie through the normal kill path (so the
-- act stats and the director see them) and drops the ones still queued.
-- Used when a finale wave is skipped by the Studio driver. Returns the count.
function ZombieService.defeatAll(): number
	table.clear(queue)
	local live = {}
	for _, agent in agents do
		if agent.alive then
			table.insert(live, agent.model)
		end
	end
	local n = 0
	for _, model in live do
		if ZombieService.hurt(model, math.huge, nil, false) then
			n += 1
		end
	end
	return n
end

-- Cycle 6 item 1c: a free slot in the spawn room for a map spawn. Nil = wait.
local function slotFor(item: Queued, now: number): CFrame?
	local at = item.at :: CFrame
	local lookup = areaLookup
	local area = if lookup then lookup(at.Position) else nil
	if not area then
		return at
	end
	local occupied: { SpawnSlots.XZ } = {}
	for _, agent in agents do
		if agent.alive and agent.root.Parent then
			local p = agent.root.Position
			if (p - at.Position).Magnitude <= SpawnSlots.Radius + SpawnSlots.Spacing * 2 then
				table.insert(occupied, { x = p.X, z = p.Z })
			end
		end
	end
	local waited = item.waitSince ~= nil and now - (item.waitSince :: number) >= SpawnSlots.MaxWait
	local cands = SpawnSlots.candidates(area, at.Position.X, at.Position.Z)
	local slot = SpawnSlots.pick(cands, occupied, waited)
	if not slot then
		if item.waitSince == nil then
			item.waitSince = now
		end
		return nil
	end
	return CFrame.new(slot.x, at.Position.Y, slot.z)
end

local function spawnOne(item: Queued): boolean
	local spec = Balance.Zombies[item.typeName]
	local place: CFrame? = nil
	if item.at then
		place = slotFor(item, os.clock())
		if not place then
			return false
		end
	end
	local list = pool[item.typeName]
	local reused = if list then table.remove(list) else nil
	while reused and not intact(reused) do
		reused:Destroy()
		reused = table.remove(list :: { Model })
	end
	if reused then
		reused.Name = item.typeName
	end
	local model: Model = reused or makeRig(item.typeName)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.WalkSpeed = spec.speed
	hum.Health = spec.health
	model:SetAttribute("ZombieType", item.typeName)
	model:SetAttribute("Wave", item.wave)
	model:SetAttribute("Health", spec.health)
	model:SetAttribute("MaxHealth", spec.health)
	model:SetAttribute("Alive", true)
	if place then
		model:PivotTo(place)
	else
		local entranceId = Balance.entranceFor(item.typeName, item.wave)
		if activeSite == "church" then
			entranceId = if math.random() < 0.5 then "ChurchWest" else "ChurchEast"
		end
		model:PivotTo(entranceCFrame(entranceId))
	end
	model.Parent = liveFolder()
	nextId += 1
	local agent: Agent = {
		model = model,
		root = root,
		humanoid = hum,
		typeName = item.typeName,
		wave = item.wave,
		health = spec.health,
		nextSwing = 0,
		nextMove = 0,
		lastGoal = nil,
		nextRepath = os.clock() + (nextId % 5) * 0.15,
		computing = false,
		waypoints = {},
		wpIndex = 1,
		blockConn = nil,
		stunUntil = 0,
		alive = true,
		id = nextId,
		cut = false,
		wander = item.wander == true,
		placed = item.at ~= nil,
		pathFails = 0,
		lureUntil = 0,
		lureAt = nil,
		lureModel = nil,
		returns = item.returns or 0,
		origin = item.at,
		track = BodyCheck.newTrack(root.Position.X, root.Position.Z, os.clock()),
	}
	agent.model:SetAttribute("Wander", agent.wander)
	table.insert(agents, agent)
	return true
end

function ZombieService.enqueue(typeName: ZombieType, wave: number)
	table.insert(queue, { typeName = typeName, wave = wave })
end

-- Campaign: spawn at a map point. A wanderer waits until a bear is near.
function ZombieService.enqueueAt(typeName: ZombieType, wave: number, at: CFrame, wander: boolean?)
	table.insert(queue, { typeName = typeName, wave = wave, at = at, wander = wander })
end

-- Alive wanderers plus queued ones (director population count).
function ZombieService.wanderers(): number
	local n = 0
	for _, agent in agents do
		if agent.alive and agent.wander then
			n += 1
		end
	end
	for _, item in queue do
		if item.wander then
			n += 1
		end
	end
	return n
end

-- True when any live zombie is within `radius` of any of the points.
function ZombieService.anyNear(points: { Vector3 }, count: number, radius: number): boolean
	for _, agent in agents do
		if agent.alive then
			local pos = agent.root.Position
			for i = 1, count do
				if (points[i] - pos).Magnitude <= radius then
					return true
				end
			end
		end
	end
	return false
end

local function pop()
	local now = os.clock()
	if now - popWindow >= 1 then
		popWindow = now
		popsThisSecond = 0
	end
	while
		#queue > 0
		and ZombieService.active() < Balance.ActiveCap
		and popsThisSecond < Balance.PopPerSecond
	do
		local item = queue[1]
		if not spawnOne(item) then
			-- No free slot yet: try again next frame (small stagger).
			break
		end
		table.remove(queue, 1)
		popsThisSecond += 1
		lastPop = now
	end
end

local function nearestPlayer(position: Vector3): (Player?, Vector3?)
	local best: Player? = nil
	local bestPos: Vector3? = nil
	local bestDist = math.huge
	for _, player in PlayerState.targets() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local dist = (root.Position - position).Magnitude
			if dist < bestDist then
				best = player
				bestPos = root.Position
				bestDist = dist
			end
		end
	end
	return best, bestPos
end

-- Defined with the sweep below (stuck bodies); repath uses it too.
local replaceAgent: (agent: Agent, now: number, why: string?) -> ()

local function repath(agent: Agent, target: Vector3)
	if agent.computing then
		return
	end
	agent.computing = true
	local rootPos = agent.root.Position
	task.spawn(function()
		local path = PathfindingService:CreatePath({
			AgentRadius = 2,
			AgentHeight = 5,
			AgentCanJump = false,
			AgentCanClimb = false,
			WaypointSpacing = 4,
		})
		-- B17: a bear hugging a wall is closer than AgentRadius to it; try
		-- the nearest open points around it before calling it "no path".
		local ok = false
		local tries = 0
		for _, c in BodyCheck.pathTargets(target.X, target.Z, rootPos.X, rootPos.Z) do
			tries += 1
			if tries > 4 then
				break
			end
			local goal = Vector3.new(c[1], target.Y, c[2])
			ok = pcall(function()
				path:ComputeAsync(rootPos, goal)
			end)
			if ok and path.Status == Enum.PathStatus.Success then
				break
			end
		end
		if agent.alive and ok and path.Status ~= Enum.PathStatus.Success then
			agent.pathFails += 1
			if
				agent.placed
				and agent.pathFails >= STUCK_FAILS
				and replaceHook
				and not agent.wander
			then
				-- Cycle 7c item 2: campaign wave/horde bodies are still needed by
				-- the wave: re-placed once at an out-of-sight point (same
				-- once-then-remove rule as stuck bodies), never just dropped.
				agent.pathFails = 0
				replaceAgent(agent, os.clock(), "sem caminho")
			elseif agent.placed and agent.pathFails >= STUCK_FAILS then
				-- Safety net behind SpawnReach: never leave a zombie stuck forever.
				warn(
					string.format(
						"[Bears Bootcamp] zumbi sem caminho removido em (%.0f, %.0f, %.0f)",
						rootPos.X,
						rootPos.Y,
						rootPos.Z
					)
				)
				dropAgent(agent)
			end
		end
		if agent.alive and ok and path.Status == Enum.PathStatus.Success then
			agent.pathFails = 0
			agent.waypoints = path:GetWaypoints()
			agent.wpIndex = math.min(2, #agent.waypoints)
			if agent.blockConn then
				agent.blockConn:Disconnect()
			end
			agent.blockConn = path.Blocked:Connect(function(index)
				if index >= agent.wpIndex then
					agent.nextRepath = 0
				end
			end)
		end
		agent.computing = false
		agent.nextRepath = os.clock() + 1.2
	end)
end

local function coverBlocking(
	fromPos: Vector3,
	toPos: Vector3,
	ignore: { Instance }
): (BasePart?, number?)
	local delta = toPos - fromPos
	if delta.Magnitude < 0.2 then
		return nil, nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(fromPos, delta, params)
	if not hit then
		return nil, nil
	end
	local inst = hit.Instance
	if
		inst:IsA("BasePart")
		and inst.CanCollide
		and (
			CollectionService:HasTag(inst, Names.Tags.Cover)
			or CollectionService:HasTag(inst, Names.Tags.BearTower)
		)
	then
		return inst, hit.Distance
	end
	return nil, nil
end

local function stopWalking(agent: Agent)
	agent.humanoid:MoveTo(agent.root.Position)
end

local function stepAgent(agent: Agent)
	if not agent.alive or not agent.root.Parent then
		return
	end
	local now = os.clock()
	if now < agent.stunUntil then
		return
	end
	local spec = Balance.Zombies[agent.typeName]
	if agent.typeName ~= "King" then
		-- Campaign throwables. The Zumbi rei ignores them (behaviour unchanged).
		if #slowZones > 0 then
			local pos = agent.root.Position
			local want = spec.speed * ItemRule.slowFactor(slowZones, pos.X, pos.Z, now)
			if agent.humanoid.WalkSpeed ~= want then
				agent.humanoid.WalkSpeed = want
			end
		end
		if now < agent.lureUntil then
			local goal = agent.lureAt
			local marked = agent.lureModel
			if marked then
				local root = marked:FindFirstChild("HumanoidRootPart")
				if marked:GetAttribute("Alive") == true and root and root:IsA("BasePart") then
					goal = root.Position
				else
					goal = nil
					agent.lureUntil = 0
				end
			end
			if goal then
				agent.wander = false
				agent.model:SetAttribute("Wander", false)
				agent.humanoid:MoveTo(goal)
				return
			end
		end
	end
	local player, target = nearestPlayer(agent.root.Position)
	if agent.wander then
		if not target or (target - agent.root.Position).Magnitude > WANDER_NOTICE then
			return
		end
		agent.wander = false
		agent.model:SetAttribute("Wander", false)
	end
	-- Default goal is the trophy. A player close by pulls them off it.
	local trophy = trophyPosition()
	local chasing = player ~= nil
		and target ~= nil
		and (trophy == nil or (target - agent.root.Position).Magnitude <= Balance.Aggro)
	-- The king walks to the pedestal and ignores bears until it is close.
	if agent.typeName == "King" and trophy then
		local toTrophy = trophy - agent.root.Position
		if Vector3.new(toTrophy.X, 0, toTrophy.Z).Magnitude > Balance.KingNear then
			chasing = false
		end
	end
	if not chasing then
		if not trophy then
			return
		end
		player = nil
		target = trophy
		local flat = trophy - agent.root.Position
		if Vector3.new(flat.X, 0, flat.Z).Magnitude <= Balance.TrophyReach then
			-- Only with a clear line to the trophy itself: a closed ring of walls
			-- or doors keeps it safe until they break through (QA A3).
			local stand = trophyPart()
			local wall = stand
				and coverBlocking(agent.root.Position, stand.Position, { agent.model, stand })
			if not wall then
				stopWalking(agent)
				if now >= agent.nextSwing then
					agent.nextSwing = now + spec.swing
					if trophyHurt then
						trophyHurt(Balance.damageFor(agent.typeName, agent.wave))
					elseif trophyHandler then
						trophyHandler()
					end
				end
				return
			end
			-- Next to the trophy but walled off: break the wall.
			if wall and now >= agent.nextSwing then
				agent.nextSwing = now + spec.swing
				BuildService.damage(wall, Balance.damageFor(agent.typeName, agent.wave))
			end
			stopWalking(agent)
			return
		end
	end
	if agent.typeName == "Yard" and not agent.cut and trophy and not chasing then
		if math.abs(agent.root.Position.Z - trophy.Z) > 14 then
			target = Vector3.new(agent.root.Position.X, trophy.Y, trophy.Z)
		else
			agent.cut = true
		end
	end
	if not target then
		return
	end
	if now >= agent.nextRepath then
		repath(agent, target)
	end
	-- Defense bodies are not "placed". If the path is missing, keep walking
	-- toward the goal so the last zombie does not stand still forever.
	if #agent.waypoints == 0 then
		agent.humanoid:MoveTo(target)
	end
	local goal: Vector3? = nil
	local wp = agent.waypoints[agent.wpIndex]
	if wp then
		local throughCover = coverBlocking(agent.root.Position, wp.Position, { agent.model })
		if throughCover then
			agent.waypoints = {}
			agent.wpIndex = 1
			agent.nextRepath = 0
		else
			goal = wp.Position
			-- Flat distance: waypoints sit on the floor, the root is ~3 studs up.
			local flat = agent.root.Position - wp.Position
			if Vector3.new(flat.X, 0, flat.Z).Magnitude < 4 then
				agent.wpIndex += 1
				local nextWp = agent.waypoints[agent.wpIndex]
				if nextWp then
					goal = nextWp.Position
				end
			end
		end
	end
	local offset = target - agent.root.Position
	local dist = offset.Magnitude
	local lineCover, lineDist = coverBlocking(agent.root.Position, target, { agent.model })
	-- A zombie that runs into a wall hits it (king hardest, normal least).
	-- With no open waypoint it stays and keeps hitting; it never walks through.
	if lineCover and lineDist and lineDist <= spec.reach + 1 then
		if now >= agent.nextSwing then
			agent.nextSwing = now + spec.swing
			-- Same damage a player would take from this zombie (Cleber, 2026-12-14).
			BuildService.damage(lineCover, Balance.damageFor(agent.typeName, agent.wave))
		end
		if not goal then
			stopWalking(agent)
			return
		end
	end
	local lessonState = ReplicatedStorage:FindFirstChild(Names.State)
	local lessonMark = if lessonState then lessonState:GetAttribute("LessonUntil") else nil
	local teaching = typeof(lessonMark) == "number" and lessonMark > Workspace:GetServerTimeNow()
	if player and dist <= spec.reach and not lineCover and not teaching then
		if now >= agent.nextSwing then
			agent.nextSwing = now + spec.swing
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { agent.model, player.Character }
			params.RespectCanCollide = true
			local hit = Workspace:Raycast(agent.root.Position, offset, params)
			if not hit or hit.Distance > dist - 1 then
				PlayerState.hurt(
					player,
					Balance.damageFor(agent.typeName, agent.wave),
					agent.root.Position
				)
				if agent.typeName == "King" then
					local hum = player.Character
						and player.Character:FindFirstChildOfClass("Humanoid")
					local root = player.Character
						and player.Character:FindFirstChild("HumanoidRootPart")
					if hum and root and root:IsA("BasePart") then
						local away = Vector3.new(offset.X, 0, offset.Z)
						if away.Magnitude > 0.1 then
							task.defer(function()
								if root.Parent then
									local mass = root.AssemblyMass
									if mass == mass and mass > 0 and mass < 400 then
										root:ApplyImpulse(
											away.Unit * mass * 12 + Vector3.new(0, mass * 4, 0)
										)
									end
								end
							end)
						end
					end
				end
			end
		end
		return
	end
	if not goal then
		if lineCover and lineDist and offset.Magnitude > 0.1 then
			local step = math.max(0, lineDist - 2)
			goal = agent.root.Position + offset.Unit * step
		else
			goal = target
		end
	end
	local moveGoal = goal
	-- Reissue on a new waypoint too, or a long city path crawls one waypoint per 2 s.
	if moveGoal and (now >= agent.nextMove or agent.lastGoal ~= moveGoal) then
		agent.humanoid:MoveTo(moveGoal)
		agent.lastGoal = moveGoal
		agent.nextMove = now + 2
	end
end

-- Cycle 6 item 1: lost and stuck bodies -------------------------------

function ZombieService.setAreaLookup(fn: ((Vector3) -> SpawnSlots.Area?)?)
	areaLookup = fn
end

function ZombieService.setReplace(fn: ((Vector3) -> CFrame?)?)
	replaceHook = fn
end

function ZombieService.lostCount(): number
	return lostCount
end

function ZombieService.stuckCount(): number
	return stuckCount
end

-- Live agents whose body is gone or under the floor (should stay 0: the sweep
-- takes them out within SWEEP_EVERY). Playtest "no_lost_zombies".
function ZombieService.brokenAlive(): number
	local n = 0
	for _, agent in agents do
		if agent.alive then
			local ok = agent.root.Parent ~= nil
				and agent.humanoid.Parent ~= nil
				and agent.model:IsDescendantOf(Workspace)
				and agent.root.Position.Y >= BodyCheck.FloorY
			if not ok then
				n += 1
			end
		end
	end
	return n
end

-- Taken out at once, never a kill. Back in the queue once (at an
-- out-of-sight point in campaign, at an entrance in defense), then removed.
local function loseAgent(agent: Agent, why: string)
	local pos = agent.root.Position
	agent.alive = false
	if agent.blockConn then
		agent.blockConn:Disconnect()
		agent.blockConn = nil
	end
	agent.model:SetAttribute("Alive", false)
	agent.model:Destroy()
	lostCount += 1
	local verdict = BodyCheck.afterLoss(agent.returns)
	warn(
		string.format(
			"[Bears Bootcamp] zumbi perdido (%s, %s) em y=%.0f: %s",
			agent.typeName,
			why,
			pos.Y,
			if verdict == "requeue" then "volta para a fila" else "removido"
		)
	)
	if verdict == "requeue" then
		local at = agent.origin
		local hook = replaceHook
		if hook then
			at = hook(pos) or at
		end
		table.insert(queue, 1, {
			typeName = agent.typeName,
			wave = agent.wave,
			at = at,
			wander = false,
			returns = agent.returns + 1,
		})
	end
end

-- Campaign: a stuck body goes to an out-of-sight point once, then is removed.
function replaceAgent(agent: Agent, now: number, why: string?)
	local hook = replaceHook :: (Vector3) -> CFrame?
	local pos = agent.root.Position
	local tag = why or "preso"
	stuckCount += 1
	if BodyCheck.afterLoss(agent.returns) == "remove" then
		warn(string.format("[Bears Bootcamp] zumbi %s removido em (%.0f, %.0f)", tag, pos.X, pos.Z))
		dropAgent(agent)
		return
	end
	local at = hook(pos)
	if not at then
		agent.track.since = now
		return
	end
	agent.returns += 1
	local place = slotFor({ typeName = agent.typeName, wave = agent.wave, at = at }, now) or at
	agent.model:PivotTo(place)
	agent.root.AssemblyLinearVelocity = Vector3.zero
	table.clear(agent.waypoints)
	agent.wpIndex = 1
	agent.nextRepath = 0
	agent.pathFails = 0
	agent.lastGoal = nil
	agent.track = BodyCheck.newTrack(place.Position.X, place.Position.Z, now)
	warn(
		string.format(
			"[Bears Bootcamp] zumbi %s reposto: (%.0f, %.0f) -> (%.0f, %.0f)",
			tag,
			pos.X,
			pos.Z,
			place.Position.X,
			place.Position.Z
		)
	)
end

local function nearStandingBear(pos: Vector3): boolean
	local _, target = nearestPlayer(pos)
	return target ~= nil and (target - pos).Magnitude <= BodyCheck.NearBear
end

local function sweep(now: number)
	for _, agent in agents do
		if agent.alive then
			local model, root, hum = agent.model, agent.root, agent.humanoid
			local hasRoot = root.Parent ~= nil and root:IsDescendantOf(model)
			local hasHum = hum.Parent ~= nil and hum:GetState() ~= Enum.HumanoidStateType.Dead
			local inWorld = model:IsDescendantOf(Workspace)
			if BodyCheck.lost(hasRoot, hasHum, inWorld, root.Position.Y) then
				loseAgent(
					agent,
					if hasRoot and hasHum and inWorld then "abaixo do chao" else "sem corpo"
				)
			elseif replaceHook and not agent.wander then
				local pos = root.Position
				BodyCheck.move(agent.track, pos.X, pos.Z, now)
				local spec = Balance.Zombies[agent.typeName]
				local busy = now < agent.stunUntil
					or now < agent.lureUntil
					or BodyCheck.attacking(agent.nextSwing, spec.swing, now)
					or nearStandingBear(pos)
				if BodyCheck.stuck(agent.track, now, busy) then
					replaceAgent(agent, now)
				end
			end
		end
	end
end

-- Studio debug (CampaignDebug "PerderZumbi"): throws one live zombie under
-- the map, or cuts its root (what the engine does at FallenPartsDestroyHeight).
function ZombieService.debugLoseOne(cut: boolean): boolean
	-- Cycle 6 B7: never the same body twice (skip thrown / cut / below floor).
	local views: { BodyCheck.LossView } = {}
	for i, agent in agents do
		views[i] = {
			alive = agent.alive,
			hasRoot = agent.root.Parent ~= nil,
			y = if agent.root.Parent then agent.root.Position.Y else -1000,
			marked = agent.model:GetAttribute("DebugLost") == true,
		}
	end
	local i = BodyCheck.pickForLoss(views)
	local agent = if i then agents[i] else nil
	if not agent then
		return false
	end
	agent.model:SetAttribute("DebugLost", true)
	if cut then
		agent.root:Destroy()
	else
		agent.model:PivotTo(CFrame.new(agent.root.Position.X, -200, agent.root.Position.Z))
	end
	return true
end

function ZombieService.hurt(
	model: Model,
	amount: number,
	attacker: Player?,
	knock: boolean?
): boolean
	local agent: Agent? = nil
	for _, item in agents do
		if item.model == model and item.alive then
			agent = item
			break
		end
	end
	if not agent then
		return false
	end
	agent.health -= amount
	model:SetAttribute("Health", agent.health)
	model:SetAttribute("LastHurt", os.clock())
	-- B17: a wanderer shot or hurt from beyond WANDER_NOTICE wakes up.
	if agent.wander then
		agent.wander = false
		model:SetAttribute("Wander", false)
	end
	if knock and attacker and agent.typeName ~= "King" then
		local away = agent.root.Position
			- (attacker.Character and attacker.Character:GetPivot().Position or agent.root.Position)
		local flat = Vector3.new(away.X, 0, away.Z)
		if flat.Magnitude > 0.1 then
			agent.root.AssemblyLinearVelocity = flat.Unit * 16
			agent.stunUntil = os.clock() + 0.15
		end
	end
	if agent.health <= 0 then
		local spec = Balance.Zombies[agent.typeName]
		local at = agent.root.Position
		dropAgent(agent)
		if killPay then
			killPay(attacker, spec.coins, agent.typeName)
		else
			PlayerState.splitPot(spec.coins)
		end
		if killedHandler then
			killedHandler(at, agent.typeName, attacker)
		end
		return true
	end
	return false
end

function ZombieService.stun(model: Model, seconds: number)
	for _, agent in agents do
		if agent.model == model and agent.alive then
			if agent.typeName ~= "King" then
				agent.stunUntil = os.clock() + seconds
				agent.humanoid.WalkSpeed = 0
				task.delay(seconds, function()
					if agent.alive then
						agent.humanoid.WalkSpeed = Balance.Zombies[agent.typeName].speed
					end
				end)
			end
		end
	end
end

function ZombieService.modelFromHit(inst: Instance): Model?
	local model = if inst:IsA("Model") then inst else inst:FindFirstAncestorOfClass("Model")
	while model and not CollectionService:HasTag(model, Names.Tags.Zombie) do
		model = model:FindFirstAncestorOfClass("Model")
	end
	if model and model:GetAttribute("Alive") == true then
		return model
	end
	return nil
end

function ZombieService.init()
	if started then
		return
	end
	started = true
	RunService.Heartbeat:Connect(function()
		if PauseService.frozen() then
			return
		end
		pop()
		local now = os.clock()
		local near = false
		local trophy = trophyPosition()
		for _, agent in agents do
			if
				agent.alive
				and trophy
				and (agent.root.Position - trophy).Magnitude <= Balance.TrophyAlarm
			then
				near = true
			end
		end
		if alarmHandler then
			alarmHandler(near)
		end
		for _, agent in agents do
			if agent.alive and (now * 10 + agent.id) % 2 < 1 then
				stepAgent(agent)
			end
		end
		if now >= nextSweep then
			nextSweep = now + SWEEP_EVERY
			sweep(now)
		end
		local write = 1
		for read = 1, #agents do
			if agents[read].alive then
				agents[write] = agents[read]
				write += 1
			end
		end
		for i = write, #agents do
			agents[i] = nil
		end
	end)
end

return ZombieService
