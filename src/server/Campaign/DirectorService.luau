--!strict
--[[
	Pacing director service (ADR-002). Runs on Heartbeat at 4 Hz, builds a
	snapshot from the map tags and the bears, asks DirectorRule what to spawn,
	and spawns through ZombieService (30-body cap and 2/s pop-in kept there).

	Wanderers: PontoZumbi Tipo "errante", 40-120 studs from the nearest bear,
	no line of sight to any bear's head, never within 60 studs of an occupied
	rest room. Hordes: PontoZumbi Tipo "bando" behind the last bear (by Marco
	distance), 60-120 studs away, out of sight. Only Zumbi and Zumbi de lava;
	the Zumbi rei only shows up in the finale.

	Workspace attribute DebugDiretor = true prints phase changes and spawns.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CampaignShared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Campaign")
local DirectorRule = require(CampaignShared:WaitForChild("DirectorRule"))
local Layout = require(CampaignShared:WaitForChild("Act1Layout"))
local CNames = require(CampaignShared:WaitForChild("Names"))

local ZombieService = require(script.Parent.Parent.Defense.ZombieService)

export type Mode = "off" | "on" | "locked"

export type Context = {
	standing: (Player) -> boolean,
	bears: () -> { Player },
}

local DirectorService = {}

local TICK = 0.25
local ctx: Context? = nil
local mode: Mode = "off"
local chapter = 1
local settings = { maxWanderers = 6, hordes = false, area = 0, lava = 0 }
local state: DirectorRule.State = DirectorRule.new(0, function(a: number, _b: number)
	return a
end)
local requests: { DirectorRule.Request } = {}
-- Rooms a zombie may spawn in this chapter (SpawnReach). Nil = no filter yet.
local spawnable: { [string]: boolean }? = nil
local acc = 0
local started = false

-- Reused buffers (no per-tick tables).
local bearSnap: { DirectorRule.BearSnapshot } = {}
local rows: { DirectorRule.BearSnapshot } = {}
local heads: { Vector3 } = {}
local snapshot: DirectorRule.Snapshot = {
	now = 0,
	bears = bearSnap,
	zombieNear = false,
	wanderers = 0,
	bodies = 0,
	area = 0,
	maxWanderers = 0,
	hordes = false,
	locked = false,
}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true

local refreshBears: () -> number

local function rng(a: number, b: number): number
	return math.random(a, b)
end

local function debugOn(): boolean
	return RunService:IsStudio() and Workspace:GetAttribute(CNames.Studio.DebugDirector) == true
end

local function log(fmt: string, ...: any)
	if debugOn() then
		print("[Diretor] " .. string.format(fmt, ...))
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- Progress of a position = Distancia of the nearest marker of this chapter.
local function progressAt(pos: Vector3): number
	local best = math.huge
	local dist = 0
	for _, m in CollectionService:GetTagged(CNames.Tags.Marker) do
		if m:IsA("BasePart") and m:GetAttribute(CNames.Attr.Chapter) == chapter then
			local d = (m.Position - pos).Magnitude
			if d < best then
				best = d
				local v = m:GetAttribute(CNames.Attr.Distance)
				dist = if typeof(v) == "number" then v else 0
			end
		end
	end
	return dist
end

-- Distance from a point to a rest room volume's footprint (0 inside).
local function edgeDistance(vol: BasePart, pos: Vector3): number
	local p = vol.CFrame:PointToObjectSpace(pos)
	local dx = math.max(0, math.abs(p.X) - vol.Size.X / 2)
	local dz = math.max(0, math.abs(p.Z) - vol.Size.Z / 2)
	return math.sqrt(dx * dx + dz * dz)
end

-- Nothing spawns near a rest room with a bear inside (DirectorRule RestClear).
local function occupiedRest(pos: Vector3, clear: number?): boolean
	local limit = clear or DirectorRule.Config.RestClear
	for _, vol in CollectionService:GetTagged(CNames.Tags.RestRoom) do
		if vol:IsA("BasePart") and edgeDistance(vol, pos) < limit then
			for _, head in heads do
				if edgeDistance(vol, head) == 0 then
					return true
				end
			end
		end
	end
	return false
end

local exclude: { Instance } = {}

local function refreshExclude()
	table.clear(exclude)
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	local zombies = Workspace:FindFirstChild("Zombies")
	if zombies then
		table.insert(exclude, zombies)
	end
	rayParams.FilterDescendantsInstances = exclude
end

local function hidden(from: Vector3): boolean
	for _, head in heads do
		local delta = head - from
		if Workspace:Raycast(from, delta, rayParams) == nil then
			return false
		end
	end
	return true
end

local function nearestBear(pos: Vector3): number
	local best = math.huge
	for _, head in heads do
		local d = (head - pos).Magnitude
		if d < best then
			best = d
		end
	end
	return best
end

local function pickPoints(kind: string, minD: number, maxD: number, behind: number?): { BasePart }
	local list = {}
	for _, p in CollectionService:GetTagged(CNames.Tags.ZombiePoint) do
		if
			p:IsA("BasePart")
			and p:GetAttribute(CNames.Attr.Chapter) == chapter
			and p:GetAttribute(CNames.Attr.Kind) == kind
			and DirectorService.canSpawnAt(p)
		then
			local pos = p.Position + Vector3.new(0, 3, 0)
			local d = nearestBear(pos)
			local ok = d >= minD and d <= maxD and not occupiedRest(pos) and hidden(pos)
			if ok and behind then
				ok = progressAt(p.Position) < behind
			end
			if ok then
				table.insert(list, p)
			end
		end
	end
	return list
end

local function typeFor(): string
	if settings.lava > 0 and math.random() < settings.lava then
		return "Lava"
	end
	return "Zombie"
end

local function spawnAt(point: BasePart, wander: boolean)
	local jitter = Vector3.new(math.random(-2, 2), 4, math.random(-2, 2))
	ZombieService.enqueueAt(typeFor() :: any, 1, CFrame.new(point.Position + jitter), wander)
end

local function spawnWanderers(count: number): number
	local points = pickPoints("errante", 40, 120, nil)
	local n = 0
	for _ = 1, count do
		if #points == 0 then
			break
		end
		local p = table.remove(points, math.random(1, #points)) :: BasePart
		spawnAt(p, true)
		n += 1
	end
	log("errantes +%d (pedidos %d)", n, count)
	return n
end

-- Told when a horde is on its way (edge warning sign, cycle 3).
local hordeHook: ((number) -> ())? = nil
function DirectorService.onHorde(fn: (number) -> ())
	hordeHook = fn
end

-- Horde from behind the last bear. Falls back to any out-of-sight horde
-- point, then to wanderer points, so a horde never silently vanishes.
function DirectorService.spawnHorde(count: number): number
	refreshBears()
	refreshExclude()
	local last = math.huge
	local c = ctx
	if c then
		for _, player in c.bears() do
			local root = rootOf(player)
			if root and c.standing(player) then
				last = math.min(last, progressAt(root.Position))
			end
		end
	end
	local points = pickPoints("bando", 60, 120, if last < math.huge then last else nil)
	if #points == 0 then
		points = pickPoints("bando", 30, 200, nil)
	end
	if #points == 0 then
		points = pickPoints("errante", 30, 200, nil)
	end
	if #points == 0 then
		log("bando sem ponto livre (%d)", count)
		return 0
	end
	for i = 1, count do
		spawnAt(points[(i - 1) % #points + 1], false)
	end
	log("bando +%d de %d pontos", count, #points)
	if hordeHook and count > 0 then
		hordeHook(count)
	end
	return count
end

-- Cycle 6 B10: a horde from both ends of the way: half at the free horde
-- point with the smallest x, half at the one with the largest x (25-200
-- studs from every bear, out of sight). Falls back to spawnHorde.
function DirectorService.spawnHordeEnds(count: number): number
	refreshBears()
	refreshExclude()
	local points = pickPoints("bando", 25, 200, nil)
	if #points < 2 then
		return DirectorService.spawnHorde(count)
	end
	table.sort(points, function(a, b)
		return a.Position.X < b.Position.X
	end)
	local ends = { points[1], points[#points] }
	for i = 1, count do
		spawnAt(ends[(i - 1) % 2 + 1], false)
	end
	log("bando +%d pelas duas pontas", count)
	if hordeHook and count > 0 then
		hordeHook(count)
	end
	return count
end

-- Cycle 6 item 1: where a lost or stuck body goes back in. A point of one
-- of `kinds` in this chapter, out of sight and 25+ studs from every bear;
-- if none, any point of those kinds (still never in an occupied rest room).
function DirectorService.replacePoint(kinds: { string }): CFrame?
	refreshBears()
	refreshExclude()
	for _, kind in kinds do
		local points = pickPoints(kind, 25, 400, nil)
		if #points > 0 then
			local p = points[math.random(1, #points)]
			return CFrame.new(p.Position + Vector3.new(0, 4, 0))
		end
	end
	for _, kind in kinds do
		local list = {}
		for _, p in CollectionService:GetTagged(CNames.Tags.ZombiePoint) do
			if
				p:IsA("BasePart")
				and p:GetAttribute(CNames.Attr.Chapter) == chapter
				and p:GetAttribute(CNames.Attr.Kind) == kind
				and DirectorService.canSpawnAt(p)
				and not occupiedRest(p.Position)
			then
				table.insert(list, p)
			end
		end
		if #list > 0 then
			local p = list[math.random(1, #list)]
			return CFrame.new(p.Position + Vector3.new(0, 4, 0))
		end
	end
	return nil
end

-- Cycle 5 item 5: small groups of wanderers waiting in the reachable side
-- rooms at chapter start (exploring is a risk; those rooms hold the items).
-- Group size from DirectorRule.roomGroupSize, count within the room budget
-- and the body cap. Never within 30 studs of a bear.
function DirectorService.populateRooms(base: number, bearCount: number): number
	refreshBears()
	refreshExclude()
	local byRoom: { [string]: { BasePart } } = {}
	local roomList: { string } = {}
	for _, p in CollectionService:GetTagged(CNames.Tags.ZombiePoint) do
		if
			p:IsA("BasePart")
			and p:GetAttribute(CNames.Attr.Chapter) == chapter
			and p:GetAttribute(CNames.Attr.Kind) == "errante"
			and DirectorService.canSpawnAt(p)
		then
			local room = p:GetAttribute("Sala")
			local r = if typeof(room) == "string" then Layout.rect(room) else nil
			local pos = p.Position + Vector3.new(0, 3, 0)
			if
				r
				and r.kind == "sala"
				and nearestBear(pos) >= 30
				and not occupiedRest(pos, DirectorRule.Config.RoomRestClear)
			then
				local key = r.id
				if not byRoom[key] then
					byRoom[key] = {}
					table.insert(roomList, key)
				end
				table.insert(byRoom[key], p)
			end
		end
	end
	local size = DirectorRule.roomGroupSize(base, bearCount)
	local groups = DirectorRule.roomGroups(#roomList, size, ZombieService.remaining())
	local spawned = 0
	for _ = 1, groups do
		local room = table.remove(roomList, math.random(1, #roomList)) :: string
		local list = byRoom[room]
		local point = list[math.random(1, #list)]
		for _ = 1, size do
			spawnAt(point, true)
			spawned += 1
		end
		log("sala %s: grupo de %d", room, size)
	end
	return spawned
end

refreshBears = function(): number
	table.clear(bearSnap)
	table.clear(heads)
	local c = ctx
	if not c then
		return 0
	end
	local n = 0
	for _, player in c.bears() do
		local root = rootOf(player)
		if root then
			local standing = c.standing(player)
			n += 1
			local row = rows[n]
			if not row then
				row = { id = "", standing = false, progress = 0 }
				rows[n] = row
			end
			row.id = tostring(player.UserId)
			row.standing = standing
			row.progress = progressAt(root.Position)
			bearSnap[n] = row
			if standing then
				table.insert(heads, root.Position + Vector3.new(0, 1.5, 0))
			end
		end
	end
	return n
end

local function step(dt: number)
	if mode == "off" then
		return
	end
	debug.profilebegin("Director")
	refreshBears()
	refreshExclude()
	snapshot.now = os.clock()
	snapshot.zombieNear = ZombieService.anyNear(heads, #heads, DirectorRule.Config.NearRange)
	snapshot.wanderers = ZombieService.wanderers()
	snapshot.bodies = ZombieService.remaining()
	snapshot.area = settings.area
	snapshot.maxWanderers = settings.maxWanderers
	snapshot.hordes = settings.hordes
	snapshot.locked = mode == "locked"
	local before = state.phase
	local count = DirectorRule.step(state, snapshot, dt, rng, requests)
	if state.phase ~= before then
		log(
			"fase %s -> %s (grupo %d)",
			before,
			state.phase,
			math.floor(DirectorRule.group(state, snapshot))
		)
	end
	for i = 1, count do
		local r = requests[i]
		if r.kind == "errante" then
			spawnWanderers(r.count)
		else
			DirectorService.spawnHorde(r.count)
		end
	end
	debug.profileend()
end

function DirectorService.start(context: Context)
	ctx = context
	if started then
		return
	end
	started = true
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < TICK then
			return
		end
		local elapsed = acc
		acc = 0
		step(elapsed)
	end)
end

-- Rooms reachable on foot with the picked variants (locked rooms excluded).
function DirectorService.setSpawnable(forChapter: number, rooms: { [string]: boolean })
	spawnable = rooms
	local blocked = {}
	for _, p in CollectionService:GetTagged(CNames.Tags.ZombiePoint) do
		local room = p:GetAttribute("Sala")
		if
			p:GetAttribute(CNames.Attr.Chapter) == forChapter
			and typeof(room) == "string"
			and not rooms[room]
		then
			table.insert(blocked, room)
		end
	end
	if #blocked > 0 then
		log("pontos fora de alcance (sala trancada): %s", table.concat(blocked, ", "))
	end
end

function DirectorService.canSpawnAt(point: BasePart): boolean
	local rooms = spawnable
	if not rooms then
		return true
	end
	local room = point:GetAttribute("Sala")
	return typeof(room) == "string" and rooms[room] == true
end

-- New chapter (or retry): fresh pacing state.
function DirectorService.setChapter(
	c: number,
	opts: {
		maxWanderers: number,
		hordes: boolean,
		area: number,
		lava: number,
	}
)
	if state.peaks > 0 or state.relaxes > 0 then
		log("capitulo %d: picos %d, descansos %d", chapter, state.peaks, state.relaxes)
	end
	chapter = c
	settings.maxWanderers = opts.maxWanderers
	settings.hordes = opts.hordes
	settings.area = opts.area
	settings.lava = opts.lava
	state = DirectorRule.new(os.clock(), rng)
	log(
		"capitulo %d: area %d, errantes max %d, bandos %s",
		c,
		opts.area,
		opts.maxWanderers,
		tostring(opts.hordes)
	)
end

function DirectorService.setMode(next: Mode)
	if mode ~= next then
		log("modo %s -> %s", mode, next)
	end
	mode = next
end

function DirectorService.mode(): Mode
	return mode
end

function DirectorService.phase(): string
	return state.phase
end

function DirectorService.counts(): (number, number)
	return state.peaks, state.relaxes
end

function DirectorService.damage(player: Player, amount: number)
	DirectorRule.damage(state, tostring(player.UserId), amount, os.clock())
end

function DirectorService.downed(player: Player)
	DirectorRule.downed(state, tostring(player.UserId), os.clock())
end

function DirectorService.killed(at: Vector3)
	local c = ctx
	if not c then
		return
	end
	for _, player in c.bears() do
		local root = rootOf(player)
		if root and c.standing(player) then
			DirectorRule.kill(state, tostring(player.UserId), (root.Position - at).Magnitude)
		end
	end
end

function DirectorService.forget(player: Player)
	DirectorRule.forget(state, tostring(player.UserId))
end

return DirectorService
