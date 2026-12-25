--!strict
--[[
	Campaign item rules (E6). Pure: no Roblox APIs, so Lune tests it. The
	numbers come from Balance.CampaignItems; callers pass that table in.

	Inventory slots (scope §7.1, campaign part):
	  kit    Kit de curativos (cura grande)       max 1
	  suco   Suco de caixinha (cura pequena)      max 2
	  throw  one throwable kind at a time         Apito / Gosma / Espuma
	  alarm  Despertador (reviver um amigo fora)  max 1, bought only
]]

local ItemRule = {}

export type ItemSpec = {
	price: number,
	max: number,
	heal: number?,
	healMedic: number?,
	hold: number?,
	range: number?,
	throw: boolean?,
	radius: number?,
	seconds: number?,
	slow: number?,
	energy: number?,
}

export type Items = { [string]: ItemSpec }

export type Inv = {
	kit: number,
	suco: number,
	throw: string, -- "" when empty
	throwN: number,
	alarm: number,
}

export type Slot = "kit" | "suco" | "throw" | "alarm"

function ItemRule.new(): Inv
	return { kit = 0, suco = 0, throw = "", throwN = 0, alarm = 0 }
end

function ItemRule.copy(inv: Inv): Inv
	return {
		kit = inv.kit,
		suco = inv.suco,
		throw = inv.throw,
		throwN = inv.throwN,
		alarm = inv.alarm,
	}
end

function ItemRule.isThrow(items: Items, id: string): boolean
	local spec = items[id]
	return spec ~= nil and spec.throw == true
end

-- Which slot an item id fills (nil for unknown ids).
function ItemRule.slotOf(items: Items, id: string): Slot?
	if id == "Kit" then
		return "kit"
	elseif id == "Suco" then
		return "suco"
	elseif id == "Despertador" then
		return "alarm"
	elseif ItemRule.isThrow(items, id) then
		return "throw"
	end
	return nil
end

-- Can this item go into the inventory? Reason keys are i18n toasts.
function ItemRule.canAdd(inv: Inv, items: Items, id: string): (boolean, string?)
	local spec = items[id]
	local slot = ItemRule.slotOf(items, id)
	if not spec or not slot then
		return false, "CantNow"
	end
	if slot == "kit" then
		return inv.kit < spec.max, if inv.kit < spec.max then nil else "ItemFull"
	elseif slot == "suco" then
		return inv.suco < spec.max, if inv.suco < spec.max then nil else "ItemFull"
	elseif slot == "alarm" then
		return inv.alarm < spec.max, if inv.alarm < spec.max then nil else "ItemFull"
	end
	if inv.throw ~= "" and inv.throw ~= id and inv.throwN > 0 then
		return false, "ItemOneThrow"
	end
	if inv.throw == id and inv.throwN >= spec.max then
		return false, "ItemFull"
	end
	return true, nil
end

function ItemRule.add(inv: Inv, items: Items, id: string): (boolean, string?)
	local ok, reason = ItemRule.canAdd(inv, items, id)
	if not ok then
		return false, reason
	end
	local slot = ItemRule.slotOf(items, id)
	if slot == "kit" then
		inv.kit += 1
	elseif slot == "suco" then
		inv.suco += 1
	elseif slot == "alarm" then
		inv.alarm += 1
	else
		if inv.throwN <= 0 then
			inv.throw = id
			inv.throwN = 0
		end
		inv.throwN += 1
	end
	return true, nil
end

-- Removes one item from a slot. Returns the item id taken, or nil.
function ItemRule.take(inv: Inv, slot: Slot): string?
	if slot == "kit" and inv.kit > 0 then
		inv.kit -= 1
		return "Kit"
	elseif slot == "suco" and inv.suco > 0 then
		inv.suco -= 1
		return "Suco"
	elseif slot == "alarm" and inv.alarm > 0 then
		inv.alarm -= 1
		return "Despertador"
	elseif slot == "throw" and inv.throwN > 0 and inv.throw ~= "" then
		local id = inv.throw
		inv.throwN -= 1
		if inv.throwN <= 0 then
			inv.throw = ""
			inv.throwN = 0
		end
		return id
	end
	return nil
end

function ItemRule.count(inv: Inv, slot: Slot): number
	if slot == "kit" then
		return inv.kit
	elseif slot == "suco" then
		return inv.suco
	elseif slot == "alarm" then
		return inv.alarm
	end
	return inv.throwN
end

-- Energy a heal item gives. Medic gets the bigger kit (stand-in for Lia).
function ItemRule.healAmount(items: Items, id: string, role: string?): number
	local spec = items[id]
	if not spec or not spec.heal then
		return 0
	end
	if role == "Medic" and spec.healMedic then
		return spec.healMedic
	end
	return spec.heal
end

-- True when a heal would do something (energy below the max).
function ItemRule.wouldHeal(energy: number, maxEnergy: number): boolean
	return energy == energy and energy < maxEnergy
end

local function finite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

--[[
	Where a throw lands. Rejects NaN/inf; a target further than maxRange from
	the thrower is pulled back along the same line to maxRange. A target on
	top of the thrower lands 2 studs ahead on +x (never at the bear's feet
	exactly, so the effect is visible).
]]
function ItemRule.throwTarget(
	fx: number,
	fy: number,
	fz: number,
	tx: number,
	ty: number,
	tz: number,
	maxRange: number
): (number?, number?, number?)
	for _, n in { fx, fy, fz, tx, ty, tz, maxRange } do
		if not finite(n) then
			return nil, nil, nil
		end
	end
	local dx, dy, dz = tx - fx, ty - fy, tz - fz
	local d = math.sqrt(dx * dx + dy * dy + dz * dz)
	if d < 0.5 then
		return fx + 2, fy, fz
	end
	if d > maxRange then
		local k = maxRange / d
		return fx + dx * k, fy + dy * k, fz + dz * k
	end
	return tx, ty, tz
end

-- A hold-to-use item (kit) fails if the bear walked off its start spot.
function ItemRule.stillOk(sx: number, sz: number, x: number, z: number, tolerance: number): boolean
	local dx, dz = x - sx, z - sz
	return dx * dx + dz * dz <= tolerance * tolerance
end

-- Zombie speed factor inside overlapping slow zones: the slowest wins.
-- zones: list of { x, z, radius, untilAt, factor }.
function ItemRule.slowFactor(
	zones: {
		{
			x: number,
			z: number,
			radius: number,
			untilAt: number,
			factor: number,
		}
	},
	x: number,
	z: number,
	now: number
): number
	local best = 1
	for _, zone in zones do
		if now < zone.untilAt then
			local dx, dz = x - zone.x, z - zone.z
			if dx * dx + dz * dz <= zone.radius * zone.radius then
				best = math.min(best, zone.factor)
			end
		end
	end
	return best
end

return ItemRule
