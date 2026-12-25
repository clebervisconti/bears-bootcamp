--!strict
--[[
	CampaignStore core (ADR-004, E7-S2). Pure: the backend, clock and wait are
	injected, so Lune tests it with the in-memory backend below.

	Saved per player, one key per player ("u_<UserId>", so a deletion request
	removes exactly that key) in the DataStore "CampanhaV1":
	  { schema, coins, owned, ammo, actUnlocked, campaignDone, lock }

	Rules (roblox-datastores):
	- every backend call is retried with exponential backoff (1, 2, 4 ... 16 s);
	- read-modify-write only through update (UpdateAsync), never get + set;
	- session lock: load claims { job, at }; another server's fresh lock means
	  "do not load" (retry, then give up); a lock older than lockTtl is stale;
	- a failed load is NOT a new player: the caller must not save over it;
	- saves from a server that does not hold the lock are aborted;
	- the stored value is sanitized on load (types, ranges, known weapons).
]]

local Core = {}

Core.SCHEMA = 1
Core.STORE_NAME = "CampanhaV1"

export type Ammo = {
	pistolReserve: number,
	pistolMag: number,
	pumpReserve: number,
	pumpMag: number,
}

export type Data = {
	schema: number,
	coins: number,
	owned: { [string]: boolean },
	ammo: Ammo,
	actUnlocked: number,
	campaignDone: boolean,
	lock: { job: string, at: number }?,
	-- Set by load only: true when nothing was stored yet (never written).
	fresh: boolean?,
}

-- update(key, transform): like pcall(UpdateAsync). transform gets the stored
-- value (or nil) and returns the new value, or nil to abort the write.
-- Returns ok and the value now stored (or the error).
export type Backend = {
	update: (key: string, transform: (any) -> any) -> (boolean, any),
}

export type Limits = {
	weapons: { string }, -- known weapon ids
	starter: { string }, -- always owned (Knife, Pistol)
	ammoMax: { pistol: number, pump: number },
	magMax: { pistol: number, pump: number },
	coinsMax: number,
	acts: number,
}

export type Options = {
	backend: Backend,
	jobId: string,
	now: () -> number,
	wait: (number) -> (),
	limits: Limits,
	attempts: number?,
	lockTtl: number?,
	lockTries: number?,
	log: ((string) -> ())?,
}

export type Store = {
	load: (Store, userId: number) -> (boolean, Data?, string?),
	save: (Store, userId: number, data: Data, release: boolean) -> (boolean, string?),
	waits: { number },
}

function Core.key(userId: number): string
	return "u_" .. tostring(math.floor(userId))
end

local function finite(n: any): boolean
	return typeof(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

local function int(n: any, lo: number, hi: number, default: number): number
	if not finite(n) then
		return default
	end
	return math.clamp(math.floor(n), lo, hi)
end

function Core.default(limits: Limits): Data
	local owned = {}
	for _, id in limits.starter do
		owned[id] = true
	end
	return {
		schema = Core.SCHEMA,
		coins = 0,
		owned = owned,
		ammo = { pistolReserve = 0, pistolMag = 0, pumpReserve = 0, pumpMag = 0 },
		actUnlocked = 1,
		campaignDone = false,
		lock = nil,
	}
end

-- Schema migrations: old -> next. Version 0 is "no schema field".
local MIGRATIONS: { [number]: (any) -> any } = {
	[0] = function(data)
		data.schema = 1
		return data
	end,
}

-- Turns any stored value into a valid Data (unknown or broken fields fall
-- back to defaults). Never trusts the stored shape.
function Core.sanitize(raw: any, limits: Limits): Data
	local clean = Core.default(limits)
	if typeof(raw) ~= "table" then
		return clean
	end
	local data = raw
	local version = if finite(data.schema) then math.floor(data.schema) else 0
	while version < Core.SCHEMA do
		local step = MIGRATIONS[version]
		if not step then
			break
		end
		data = step(data)
		version += 1
	end
	clean.coins = int(data.coins, 0, limits.coinsMax, 0)
	if typeof(data.owned) == "table" then
		for _, id in limits.weapons do
			if data.owned[id] == true then
				clean.owned[id] = true
			end
		end
	end
	local ammo: any = if typeof(data.ammo) == "table" then data.ammo else {}
	clean.ammo = {
		pistolReserve = int(ammo.pistolReserve, 0, limits.ammoMax.pistol, 0),
		pistolMag = int(ammo.pistolMag, 0, limits.magMax.pistol, 0),
		pumpReserve = int(ammo.pumpReserve, 0, limits.ammoMax.pump, 0),
		pumpMag = int(ammo.pumpMag, 0, limits.magMax.pump, 0),
	}
	clean.actUnlocked = int(data.actUnlocked, 1, limits.acts, 1)
	clean.campaignDone = data.campaignDone == true
	if
		typeof(data.lock) == "table"
		and typeof(data.lock.job) == "string"
		and finite(data.lock.at)
	then
		clean.lock = { job = data.lock.job, at = data.lock.at }
	end
	return clean
end

-- JSON-safe copy for writing (no shared tables, string keys only).
local function encode(data: Data, lock: { job: string, at: number }?): { [string]: any }
	local owned = {}
	for id, v in data.owned do
		if v == true then
			owned[id] = true
		end
	end
	return {
		schema = Core.SCHEMA,
		coins = data.coins,
		owned = owned,
		ammo = {
			pistolReserve = data.ammo.pistolReserve,
			pistolMag = data.ammo.pistolMag,
			pumpReserve = data.ammo.pumpReserve,
			pumpMag = data.ammo.pumpMag,
		},
		actUnlocked = data.actUnlocked,
		campaignDone = data.campaignDone,
		lock = if lock then { job = lock.job, at = lock.at } else nil,
	}
end

function Core.new(opts: Options): Store
	local attempts = opts.attempts or 5
	local lockTtl = opts.lockTtl or 900
	local lockTries = opts.lockTries or 3
	local limits = opts.limits
	local log = opts.log or function(_msg: string) end

	local store = { waits = {} } :: any

	-- Retries the backend call with backoff. Returns ok, value.
	local function withRetry(key: string, transform: (any) -> any): (boolean, any)
		local delay = 1
		local lastErr: any = nil
		for attempt = 1, attempts do
			local ok, value = opts.backend.update(key, transform)
			if ok then
				return true, value
			end
			lastErr = value
			log(
				string.format(
					"CampanhaV1 %s tentativa %d/%d falhou: %s",
					key,
					attempt,
					attempts,
					tostring(value)
				)
			)
			if attempt < attempts then
				table.insert(store.waits, delay)
				opts.wait(delay)
				delay = math.min(delay * 2, 16)
			end
		end
		return false, lastErr
	end

	local function lockedByOther(stored: any, now: number): boolean
		local clean = Core.sanitize(stored, limits)
		local lock = clean.lock
		return lock ~= nil and lock.job ~= opts.jobId and now - lock.at < lockTtl
	end

	function store.load(_self: Store, userId: number): (boolean, Data?, string?)
		local key = Core.key(userId)
		for try = 1, lockTries do
			local blocked = false
			local fresh = false
			local ok, value = withRetry(key, function(old)
				local now = opts.now()
				if lockedByOther(old, now) then
					blocked = true
					return nil -- abort: another server still holds this bear
				end
				blocked = false
				fresh = old == nil
				local data = Core.sanitize(old, limits)
				return encode(data, { job = opts.jobId, at = now })
			end)
			if not ok then
				return false, nil, "error"
			end
			if not blocked then
				local data = Core.sanitize(value, limits)
				data.fresh = fresh
				return true, data, nil
			end
			if try < lockTries then
				table.insert(store.waits, 2)
				opts.wait(2)
			end
		end
		return false, nil, "locked"
	end

	function store.save(
		_self: Store,
		userId: number,
		data: Data,
		release: boolean
	): (boolean, string?)
		local key = Core.key(userId)
		local refused = false
		local ok = withRetry(key, function(old)
			local now = opts.now()
			if lockedByOther(old, now) then
				refused = true
				return nil -- another server took over: never overwrite its data
			end
			refused = false
			return encode(data, if release then nil else { job = opts.jobId, at = now })
		end)
		if not ok then
			return false, "error"
		end
		if refused then
			return false, "locked"
		end
		return true, nil
	end

	return store :: Store
end

--[[
	In-memory backend with UpdateAsync semantics. Used in Studio (so Studio
	never writes the live DataStore) and by the Lune tests. failNext makes the
	next n calls fail, to test retries.
]]
export type Memory = Backend & {
	data: { [string]: any },
	failNext: number,
	calls: number,
	writes: number,
}

local function deepCopy(v: any): any
	if typeof(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = deepCopy(x)
	end
	return out
end

function Core.memoryBackend(): Memory
	local mem = { data = {}, failNext = 0, calls = 0, writes = 0 } :: any
	mem.update = function(key: string, transform: (any) -> any): (boolean, any)
		mem.calls += 1
		if mem.failNext > 0 then
			mem.failNext -= 1
			return false, "falha simulada"
		end
		local current = deepCopy(mem.data[key])
		local ok, nextValue = pcall(transform, current)
		if not ok then
			return false, nextValue
		end
		if nextValue == nil then
			return true, deepCopy(mem.data[key])
		end
		mem.data[key] = deepCopy(nextValue)
		mem.writes += 1
		return true, deepCopy(nextValue)
	end
	return mem :: Memory
end

return Core
