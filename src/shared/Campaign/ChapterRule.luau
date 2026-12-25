--!strict
--[[
	Chapter state machine, rest-room close rule, checkpoint snapshot and the
	Act finale wave plan (scope §5, ADR-003). Pure: no DataModel.

	Resting --exitOpened--> Traversal
	Traversal --climax--> ClimaxPrep --prepDone--> Climax --climaxDone--> Traversal
	Traversal --finale--> FinalePrep --prepDone--> Finale --wavesDone--> Escape
	Escape --allAtExit--> Won
	Traversal --doorClosed--> Resting (next chapter)
	any active state --groupDown--> Lost --retry--> Resting (same chapter)
]]

export type State =
	"Resting"
	| "Traversal"
	| "ClimaxPrep"
	| "Climax"
	| "FinalePrep"
	| "Finale"
	| "Escape"
	| "Won"
	| "Lost"

export type Event =
	"exitOpened"
	| "climax"
	| "prepDone"
	| "climaxDone"
	| "finale"
	| "wavesDone"
	| "allAtExit"
	| "doorClosed"
	| "groupDown"
	| "retry"

export type BearView = {
	state: string, -- "Standing" | "Downed" | "Out"
	inside: boolean,
}

local ChapterRule = {}

ChapterRule.Config = {
	ClimaxPrep = 30,
	ClimaxBar = 45,
	ClimaxEvery = 12,
	FinalePrep = 60,
	FinalePause = 30,
	WaveMultiplier = { 3, 10, 18 },
	WaveClock = { 70, 100, 160 },
	WaveMix = {
		{ Zombie = 0.9, Lava = 0.1 },
		{ Zombie = 0.8, Lava = 0.2 },
		{ Zombie = 0.7, Lava = 0.2, King = 0.1 },
	},
	WavePay = { 40, 80, 140 },
	ChapterPay = 60,
	ActPay = 200,
	PlayerCap = 5,
}

local TRANSITIONS: { [string]: { [string]: State } } = {
	Resting = { exitOpened = "Traversal" },
	Traversal = {
		climax = "ClimaxPrep",
		finale = "FinalePrep",
		doorClosed = "Resting",
		groupDown = "Lost",
	},
	ClimaxPrep = { prepDone = "Climax", groupDown = "Lost" },
	Climax = { climaxDone = "Traversal", groupDown = "Lost" },
	FinalePrep = { prepDone = "Finale", groupDown = "Lost" },
	Finale = { wavesDone = "Escape", groupDown = "Lost" },
	Escape = { allAtExit = "Won", groupDown = "Lost" },
	Lost = { retry = "Resting" },
	Won = { retry = "Resting" },
}

-- Returns the next state, or nil when the event does not apply.
function ChapterRule.step(state: State, event: Event): State?
	local row = TRANSITIONS[state]
	return if row then row[event] else nil
end

function ChapterRule.isActive(state: State): boolean
	return state ~= "Resting" and state ~= "Won" and state ~= "Lost"
end

-- The rest room door can close when at least one bear is standing, every
-- standing bear is inside, and nobody is downed (downed bears must be lifted
-- first). Out bears do not count.
function ChapterRule.canClose(bears: { BearView }): boolean
	local standing = 0
	for _, bear in bears do
		if bear.state == "Downed" then
			return false
		end
		if bear.state == "Standing" then
			standing += 1
			if not bear.inside then
				return false
			end
		end
	end
	return standing > 0
end

-- Act end: every standing bear inside the exit zone (at least one).
function ChapterRule.allAtExit(bears: { BearView }): boolean
	local standing = 0
	for _, bear in bears do
		if bear.state == "Standing" then
			standing += 1
			if not bear.inside then
				return false
			end
		end
	end
	return standing > 0
end

-- Hold-to-skip like the defense game: one bear alone, everyone but one in a group.
function ChapterRule.skipNeed(present: number): number
	if present <= 1 then
		return math.max(present, 1)
	end
	return present - 1
end

-- Climax horde: 4 + 2 per extra bear.
function ChapterRule.climaxHorde(bears: number): number
	return 4 + 2 * math.max(0, math.clamp(bears, 1, ChapterRule.Config.PlayerCap) - 1)
end

-- Checkpoint: what each bear had when the rest room door closed.
export type Wallet = {
	coins: number,
	owned: { [string]: boolean },
	melee: string,
	gun: string,
	pistolReserve: number,
	pistolMag: number,
	pumpReserve: number,
	pumpMag: number,
}

function ChapterRule.snapshot(rec: Wallet): Wallet
	return {
		coins = rec.coins,
		owned = table.clone(rec.owned),
		melee = rec.melee,
		gun = rec.gun,
		pistolReserve = rec.pistolReserve,
		pistolMag = rec.pistolMag,
		pumpReserve = rec.pumpReserve,
		pumpMag = rec.pumpMag,
	}
end

function ChapterRule.restore(rec: Wallet, snap: Wallet)
	rec.coins = snap.coins
	rec.owned = table.clone(snap.owned)
	rec.melee = snap.melee
	rec.gun = snap.gun
	rec.pistolReserve = snap.pistolReserve
	rec.pistolMag = snap.pistolMag
	rec.pumpReserve = snap.pumpReserve
	rec.pumpMag = snap.pumpMag
end

-- Finale plan: three waves sized 3x / 10x / 18x the number of player bears.
export type Wave = { quota: number, clock: number, call: { string } }

local TYPE_ORDER = { "Zombie", "Lava", "King" }

local function allocate(quota: number, weights: { [string]: number }): { [string]: number }
	local counts: { [string]: number } = {}
	local sum = 0
	for _, name in TYPE_ORDER do
		local n = math.floor(quota * (weights[name] or 0) + 0.5)
		counts[name] = n
		sum += n
	end
	counts.Zombie = math.max(0, counts.Zombie + (quota - sum))
	return counts
end

ChapterRule.SoloKings = 1

function ChapterRule.finalePlan(bears: number, rng: (number, number) -> number): { Wave }
	local count = math.clamp(bears, 1, ChapterRule.Config.PlayerCap)
	local waves: { Wave } = {}
	for index = 1, 3 do
		local quota = ChapterRule.Config.WaveMultiplier[index] * count
		local counts = allocate(quota, ChapterRule.Config.WaveMix[index])
		-- The Zumbi rei always shows up in wave 3.
		if index == 3 and counts.King < 1 then
			counts.King = 1
			if counts.Zombie > 0 then
				counts.Zombie -= 1
			elseif counts.Lava > 0 then
				counts.Lava -= 1
			end
		end
		-- Cycle 7b item 2: a solo wave 3 has one Zumbi rei (the mix gives
		-- 2 of 18); the other becomes a Zumbi. Quota unchanged; duo/3+ too.
		if index == 3 and count == 1 and counts.King > ChapterRule.SoloKings then
			counts.Zombie += counts.King - ChapterRule.SoloKings
			counts.King = ChapterRule.SoloKings
		end
		local call: { string } = {}
		for _, name in TYPE_ORDER do
			for _ = 1, counts[name] do
				table.insert(call, name)
			end
		end
		for i = #call, 2, -1 do
			local j = rng(1, i)
			call[i], call[j] = call[j], call[i]
		end
		-- Cycle 6 B9: the Zumbi rei comes in the last third of wave 3.
		if index == 3 then
			ChapterRule.kingLate(call, rng)
		end
		table.insert(
			waves,
			{ quota = #call, clock = ChapterRule.Config.WaveClock[index], call = call }
		)
	end
	return waves
end

-- Cycle 6 B8: a group defeat once the generator is started (FinalePrep,
-- Finale, Escape in the last chapter) retries at the start of FinalePrep by
-- the generator, not at the rest room. Chapters 1 and 2 are unchanged.
function ChapterRule.finaleRetry(
	lostFrom: State?,
	chapter: number,
	lastChapter: number,
	hasCheckpoint: boolean
): boolean
	return hasCheckpoint
		and chapter == lastChapter
		and (lostFrom == "FinalePrep" or lostFrom == "Finale" or lostFrom == "Escape")
end

-- Where the bears stand at a finale retry: a row in front of the generator
-- house, on the courtyard side (local x, z).
function ChapterRule.finaleSpots(n: number): { { number } }
	local out = {}
	for i = 1, math.max(1, n) do
		table.insert(out, { 706 + ((i - 1) % 5) * 3, -42 - math.floor((i - 1) / 5) * 3 })
	end
	return out
end

-- Cycle 6 B9: every King of a call list sits in its last third (swapped
-- with a random non-King body there).
function ChapterRule.kingLate(call: { string }, rng: (number, number) -> number)
	local n = #call
	local from = math.floor(n * 2 / 3) + 1
	if from > n then
		return
	end
	for i = 1, from - 1 do
		if call[i] == "King" then
			local j = rng(from, n)
			if call[j] == "King" then
				-- Any non-King slot in the last third (there always is one
				-- while Kings are fewer than a third of the wave).
				for k = from, n do
					if call[k] ~= "King" then
						j = k
						break
					end
				end
			end
			if call[j] ~= "King" then
				call[i], call[j] = call[j], call[i]
			end
		end
	end
end

-- Cycle 6 B9: bodies alive at once in a finale wave, by standing bears
-- (solo 5, duo 8, 3+ no extra cap). The rest are released as bodies fall.
ChapterRule.FinaleAlive = { 5, 8 }
function ChapterRule.finaleCap(standing: number): number
	local cap = ChapterRule.FinaleAlive[math.max(1, standing)]
	return if cap then cap else math.huge
end

-- How many bodies to release now: the batch, limited by the cap.
function ChapterRule.release(batch: number, alive: number, cap: number): number
	return math.max(0, math.min(batch, cap - alive))
end

-- Cycle 6 B10: after the chapter 1 radio, the teachers' room door stays
-- shut until the radio horde is beaten (kills since it came >= its size)
-- or DoorHold seconds have passed; the timer always opens it.
ChapterRule.DoorHold = 40
function ChapterRule.doorOpens(elapsed: number, hordeSize: number, killed: number): boolean
	return elapsed >= ChapterRule.DoorHold or (hordeSize > 0 and killed >= hordeSize)
end

-- Objective progress for "resistir" in the climax: 0..1 after `elapsed` seconds.
function ChapterRule.climaxProgress(elapsed: number): number
	return math.clamp(elapsed / ChapterRule.Config.ClimaxBar, 0, 1)
end

-- Cycle 6 item 2: when a wave that must be cleared is down to its last few
-- bodies (all released, 1..LastShown left), their outlines show through walls.
ChapterRule.LastShown = 3
function ChapterRule.showLast(allReleased: boolean, left: number): boolean
	return allReleased and left > 0 and left <= ChapterRule.LastShown
end

-- Cycle 7b item 1: in FinalePrep and in the pauses between finale waves the
-- Loja sells anywhere (the desks are only in the rest rooms, far from the
-- yard). Everywhere else the 14-stud desk rule stays. phase is the published
-- Phase attribute ("break" during a finale pause).
function ChapterRule.shopAnywhere(state: string?, phase: string?): boolean
	return state == "FinalePrep" or (state == "Finale" and phase == "break")
end

-- Cycle 7c item 3: a carry item lying on the floor (dropped by a bear that
-- went out or left) can be picked up again in every state where bears walk
-- the map. Before, the prompt showed in Finale/Escape but the pickup only
-- worked in Traversal, so "Pegar" stayed on the floor doing nothing.
local WALKING = {
	Traversal = true,
	ClimaxPrep = true,
	Climax = true,
	FinalePrep = true,
	Finale = true,
	Escape = true,
}
function ChapterRule.carryPickup(state: string?): boolean
	return state ~= nil and WALKING[state] == true
end

-- Cycle 7c item 3: what a falling bear drops. The lantern is the bear's
-- light (its objective is done once picked up): kept while downed, so it is
-- not left in the yard after a fall in the finale. Crank and fuel can drop
-- (a teammate can carry on); everything drops when the bear goes out or leaves.
function ChapterRule.dropOnFall(itemId: string): boolean
	return itemId ~= "lanterna"
end

return ChapterRule
