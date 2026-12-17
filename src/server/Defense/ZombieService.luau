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

local BuildService = require(script.Parent.BuildService)
local CollisionGroups = require(script.Parent.CollisionGroups)
local PlayerState = require(script.Parent.PlayerState)

type ZombieType = "Zombie" | "Lava" | "King" | "Yard"
type Queued = { typeName: ZombieType, wave: number }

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
local activeSite = "school"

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
		head.Color = if typeName == "Lava" then Color3.fromRGB(60, 30, 24) else Config.Colors.ZombieSkin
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
	CollisionGroups.apply(model, CollisionGroups.Zombies)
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

local function dropAgent(agent: Agent)
	agent.alive = false
	if agent.blockConn then
		agent.blockConn:Disconnect()
		agent.blockConn = nil
	end
	agent.humanoid.WalkSpeed = 0
	local pos = agent.root.Position
	local look = agent.root.CFrame.LookVector
	agent.model.Parent = poolFolder()
	for _, p in agent.model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	local list = pool[agent.typeName] or {}
	pool[agent.typeName] = list
	table.insert(list, agent.model)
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
	for _, agent in agents do
		if agent.blockConn then
			agent.blockConn:Disconnect()
		end
		agent.alive = false
		agent.model.Parent = poolFolder()
	end
	table.clear(agents)
	local folder = Workspace:FindFirstChild(Names.Zombies)
	if folder then
		folder:ClearAllChildren()
	end
end

local function spawnOne(item: Queued)
	local spec = Balance.Zombies[item.typeName]
	local list = pool[item.typeName]
	local model = if list then table.remove(list) else nil
	if not model then
		model = makeRig(item.typeName)
	else
		model.Name = item.typeName
	end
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
	local entranceId = Balance.entranceFor(item.typeName, item.wave)
	if activeSite == "church" then
		entranceId = if math.random() < 0.5 then "ChurchWest" else "ChurchEast"
	end
	model:PivotTo(entranceCFrame(entranceId))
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
	}
	table.insert(agents, agent)
end

function ZombieService.enqueue(typeName: ZombieType, wave: number)
	table.insert(queue, { typeName = typeName, wave = wave })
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
		local item = table.remove(queue, 1)
		if item then
			spawnOne(item)
			popsThisSecond += 1
			lastPop = now
		end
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
		local ok = pcall(function()
			path:ComputeAsync(rootPos, target)
		end)
		if agent.alive and ok and path.Status == Enum.PathStatus.Success then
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
		and CollectionService:HasTag(inst, Names.Tags.Cover)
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
	local player, target = nearestPlayer(agent.root.Position)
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
			local wall = stand and coverBlocking(agent.root.Position, stand.Position, { agent.model, stand })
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
		dropAgent(agent)
		PlayerState.splitPot(spec.coins)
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
		pop()
		local now = os.clock()
		local near = false
		local trophy = trophyPosition()
		for _, agent in agents do
			if agent.alive and trophy and (agent.root.Position - trophy).Magnitude <= Balance.TrophyAlarm then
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
