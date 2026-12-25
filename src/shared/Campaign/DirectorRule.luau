--!strict
--[[
	Pacing director rules (scope §6, ADR-002). Pure: numbers in, requests out.
	DirectorService builds the snapshot at 4 Hz and turns requests into spawns.

	BuildUp --(group >= 70)--> Peak --(4 s)--> Fade
	Fade --(group < 35 and no zombie within 30 studs, or 20 s)--> Relax
	Relax --(25 s, or the group moved 120 studs along the path)--> BuildUp

	"BuildUp" is the internal name so it never gets mixed up with the Construir menu.
]]

export type Phase = "BuildUp" | "Peak" | "Fade" | "Relax"

export type BearIntensity = {
	value: number,
	lastAttacked: number,
}

export type State = {
	phase: Phase,
	phaseStart: number,
	bears: { [string]: BearIntensity },
	nextHordeAt: number,
	relaxFrom: number,
	peaks: number,
	relaxes: number,
	changed: boolean,
}

export type BearSnapshot = {
	id: string,
	standing: boolean,
	progress: number,
}

export type Snapshot = {
	now: number,
	bears: { BearSnapshot },
	zombieNear: boolean, -- any zombie within 30 studs of a standing bear
	wanderers: number, -- wanderers alive now
	bodies: number, -- zombies alive + queued
	area: number, -- walkable area of the active chapter, studs^2
	maxWanderers: number, -- chapter cap (scope: 12, chapter 1: 6)
	hordes: boolean, -- chapter allows director hordes
	locked: boolean, -- climax: BuildUp locked, no wanderers, no director hordes
}

export type Request = { kind: "errante" | "bando", count: number }

local DirectorRule = {}

DirectorRule.Config = {
	-- Nothing spawns this close to a rest room with a bear inside (studs from
	-- its edge). Room groups wait inside a side room at chapter start, so
	-- they use a smaller clearance (cycle 6 item 8: the Zeladoria is 59.9
	-- studs from Descanso2 and never got its group).
	RestClear = 60,
	RoomRestClear = 40,
	PeakAt = 70,
	PeakHold = 4,
	FadeBelow = 35,
	FadeMax = 20,
	RelaxFor = 25,
	RelaxDistance = 120,
	Decay = 6,
	DecayQuiet = 3,
	Downed = 40,
	KillClose = 4,
	KillMid = 2,
	KillCloseRange = 8,
	KillMidRange = 16,
	-- Cycle 5 item 5: first horde of a chapter 35-60 s after it starts, then
	-- every 60-100 s (was 100-160 s: traversals felt empty). Relax still
	-- pushes the next horde at least 30 s out, so valleys stay calm.
	HordeFirstMin = 35,
	HordeFirstMax = 60,
	HordeMin = 60,
	HordeMax = 100,
	-- Side-room groups at chapter start: base per room + 1 at 3+ bears.
	RoomGroupMax = 3,
	RoomGroupBudget = 12, -- never more than this many in rooms at once
	HordeBase = 6,
	HordePerBear = 2,
	HordeCap = 16,
	AreaPerWanderer = 1500,
	WandererCap = 12,
	BodyCap = 30,
	NearRange = 30,
	-- E5-S5: one suco when the group's average energy stays under 40 for 20 s.
	JuiceBelow = 40,
	JuiceAfter = 20,
}

function DirectorRule.new(now: number, rng: (number, number) -> number): State
	return {
		phase = "BuildUp",
		phaseStart = now,
		bears = {},
		nextHordeAt = now
			+ rng(DirectorRule.Config.HordeFirstMin, DirectorRule.Config.HordeFirstMax),
		relaxFrom = 0,
		peaks = 0,
		relaxes = 0,
		changed = false,
	}
end

local function bear(state: State, id: string): BearIntensity
	local row = state.bears[id]
	if not row then
		row = { value = 0, lastAttacked = -math.huge }
		state.bears[id] = row
	end
	return row
end

local function add(row: BearIntensity, amount: number)
	if amount ~= amount then
		return
	end
	row.value = math.clamp(row.value + amount, 0, 100)
end

function DirectorRule.damage(state: State, id: string, amount: number, now: number)
	if amount ~= amount or amount <= 0 then
		return
	end
	local row = bear(state, id)
	add(row, amount)
	row.lastAttacked = now
end

function DirectorRule.downed(state: State, id: string, now: number)
	local row = bear(state, id)
	add(row, DirectorRule.Config.Downed)
	row.lastAttacked = now
end

function DirectorRule.kill(state: State, id: string, distance: number)
	local cfg = DirectorRule.Config
	if distance <= cfg.KillCloseRange then
		add(bear(state, id), cfg.KillClose)
	elseif distance <= cfg.KillMidRange then
		add(bear(state, id), cfg.KillMid)
	end
end

function DirectorRule.forget(state: State, id: string)
	state.bears[id] = nil
end

function DirectorRule.group(state: State, snapshot: Snapshot): number
	local best = 0
	for _, b in snapshot.bears do
		if b.standing then
			local row = state.bears[b.id]
			if row and row.value > best then
				best = row.value
			end
		end
	end
	return best
end

-- Furthest standing bear progress (how far the group got).
function DirectorRule.groupProgress(snapshot: Snapshot): number
	local best = 0
	for _, b in snapshot.bears do
		if b.standing and b.progress > best then
			best = b.progress
		end
	end
	return best
end

function DirectorRule.hordeSize(bears: number): number
	local cfg = DirectorRule.Config
	return math.min(cfg.HordeCap, cfg.HordeBase + cfg.HordePerBear * math.max(0, bears - 1))
end

-- Wanderers waiting in one side room: base (chapter) + 1 with 3+ bears.
function DirectorRule.roomGroupSize(base: number, bears: number): number
	local n = base + (if bears >= 3 then 1 else 0)
	return math.clamp(n, 0, DirectorRule.Config.RoomGroupMax)
end

-- How many rooms get a group, within the room budget and the body cap
-- (keeps room for one horde).
function DirectorRule.roomGroups(rooms: number, size: number, bodies: number): number
	local cfg = DirectorRule.Config
	if size <= 0 then
		return 0
	end
	local free = cfg.BodyCap - bodies - DirectorRule.hordeSize(1)
	local budget = math.min(cfg.RoomGroupBudget, free)
	return math.max(0, math.min(rooms, math.floor(budget / size)))
end

function DirectorRule.wandererTarget(area: number, cap: number): number
	local cfg = DirectorRule.Config
	local byArea = math.floor(math.max(0, area) / cfg.AreaPerWanderer)
	return math.max(0, math.min(byArea, cap, cfg.WandererCap))
end

local function enter(state: State, phase: Phase, now: number)
	state.phase = phase
	state.phaseStart = now
	state.changed = true
	if phase == "Peak" then
		state.peaks += 1
	elseif phase == "Relax" then
		state.relaxes += 1
	end
end

-- Advances intensity and phase by dt, then writes spawn requests into `out`
-- (cleared first, reused across ticks to avoid allocations). Returns the count.
function DirectorRule.step(
	state: State,
	snapshot: Snapshot,
	dt: number,
	rng: (number, number) -> number,
	out: { Request }
): number
	local cfg = DirectorRule.Config
	local now = snapshot.now
	state.changed = false
	table.clear(out)
	for _, b in snapshot.bears do
		local row = bear(state, b.id)
		if now - row.lastAttacked >= cfg.DecayQuiet then
			add(row, -cfg.Decay * dt)
		end
	end
	local group = DirectorRule.group(state, snapshot)
	local elapsed = now - state.phaseStart
	if snapshot.locked then
		if state.phase ~= "BuildUp" then
			enter(state, "BuildUp", now)
		end
		return 0
	end
	if state.phase == "BuildUp" then
		if group >= cfg.PeakAt then
			enter(state, "Peak", now)
		end
	elseif state.phase == "Peak" then
		if elapsed >= cfg.PeakHold then
			enter(state, "Fade", now)
		end
	elseif state.phase == "Fade" then
		if (group < cfg.FadeBelow and not snapshot.zombieNear) or elapsed >= cfg.FadeMax then
			enter(state, "Relax", now)
			state.relaxFrom = DirectorRule.groupProgress(snapshot)
		end
	elseif state.phase == "Relax" then
		local moved = DirectorRule.groupProgress(snapshot) - state.relaxFrom
		if elapsed >= cfg.RelaxFor or moved >= cfg.RelaxDistance then
			enter(state, "BuildUp", now)
			-- A horde does not land the instant a rest ends.
			state.nextHordeAt = math.max(state.nextHordeAt, now + cfg.HordeMin * 0.5)
		end
	end
	local room = cfg.BodyCap - snapshot.bodies
	if room <= 0 then
		return 0
	end
	local standing = 0
	for _, b in snapshot.bears do
		if b.standing then
			standing += 1
		end
	end
	if standing == 0 then
		return 0
	end
	if state.phase == "BuildUp" or state.phase == "Peak" then
		local target = DirectorRule.wandererTarget(snapshot.area, snapshot.maxWanderers)
		local need = math.min(target - snapshot.wanderers, room)
		if need > 0 then
			local req: Request = { kind = "errante", count = need }
			table.insert(out, req)
			room -= need
		end
	end
	if state.phase == "BuildUp" and snapshot.hordes and now >= state.nextHordeAt then
		state.nextHordeAt = now + rng(cfg.HordeMin, cfg.HordeMax)
		local size = math.min(DirectorRule.hordeSize(#snapshot.bears), math.max(0, room))
		if size > 0 then
			local req: Request = { kind = "bando", count = size }
			table.insert(out, req)
		end
	end
	return #out
end

-- E5-S5 juice drop. One per chapter: the group's average energy (standing
-- bears, downed ones count as 0; Out bears are left out) must stay under
-- JuiceBelow for JuiceAfter seconds in a row. avg = nil: nobody counts.
export type Juice = { lowSince: number?, given: boolean }

function DirectorRule.newJuice(): Juice
	return { lowSince = nil, given = false }
end

function DirectorRule.resetJuice(j: Juice)
	j.lowSince = nil
	j.given = false
end

function DirectorRule.averageEnergy(energies: { number }): number?
	if #energies == 0 then
		return nil
	end
	local sum = 0
	for _, e in energies do
		sum += math.clamp(e, 0, 100)
	end
	return sum / #energies
end

-- Returns true once, when the suco should drop now.
function DirectorRule.juiceStep(j: Juice, avg: number?, now: number): boolean
	local cfg = DirectorRule.Config
	if j.given then
		return false
	end
	if avg == nil or avg ~= avg or avg >= cfg.JuiceBelow then
		j.lowSince = nil
		return false
	end
	if j.lowSince == nil then
		j.lowSince = now
		return false
	end
	if now - (j.lowSince :: number) >= cfg.JuiceAfter then
		j.given = true
		return true
	end
	return false
end

return DirectorRule
