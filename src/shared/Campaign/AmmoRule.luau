--!strict
--[[
	Campaign ammo (cycle 5 item 4: solo soft-lock). Pure, Lune-tested.

	Found in the bot playtest: the pistol starts 12/36, nothing refilled it in
	rest rooms and retry restored the checkpoint value (3/36), so a solo bear
	reached the cantina climax with 0-6 bullets, lost, retried with 39 and
	lost again forever. Working default until Cleber tests:

	- "Caixa de balas" (free, hold prompt): one in every rest room (one use
	  per bear per chapter) plus one in the cantina and one in the courtyard
	  that come back at every prep / finale pause. Each use brings the
	  reserve of every gun the bear owns up to Safe (pistol 96 = 8 mags).
	- Retry never restores less than a full pistol magazine + 72 (12/72).
	- Pistol empty with 0 reserve: switch to the melee weapon at once and say
	  it on the edge; reload is refused with 0 reserve (no "Recarregando").
]]

local AmmoRule = {}

-- Cycle 7b item 2: Pump 36 (= Balance.AmmoMax.Pump; was 24). A solo finale
-- wave 3 (12 Zumbi, 4 de lava, 1 rei) takes about 25-30 shells with misses;
-- the bot ran dry with 24 + a magazine.
AmmoRule.Safe = { Pistol = 96, Pump = 36 }
-- A Pump bought in the campaign comes with a full reserve (defense keeps
-- Balance.Weapons.Pump.grant 20 = 5 + 15).
AmmoRule.PumpBuyReserve = 36
AmmoRule.RetryFloor = { mag = 12, reserve = 72 }

export type Wallet = {
	owned: { [string]: boolean },
	pistolReserve: number,
	pistolMag: number,
	pumpReserve: number,
	pumpMag: number,
}

-- Box: bring every owned gun's reserve up to Safe (never lowers it).
-- Returns the bullets added for pistol and pump.
function AmmoRule.boxFill(w: Wallet): (number, number)
	local addPistol, addPump = 0, 0
	if w.owned.Pistol and w.pistolReserve < AmmoRule.Safe.Pistol then
		addPistol = AmmoRule.Safe.Pistol - w.pistolReserve
		w.pistolReserve = AmmoRule.Safe.Pistol
	end
	if w.owned.Pump and w.pumpReserve < AmmoRule.Safe.Pump then
		addPump = AmmoRule.Safe.Pump - w.pumpReserve
		w.pumpReserve = AmmoRule.Safe.Pump
	end
	return addPistol, addPump
end

-- Retry floor: a bear who owns the pistol gets at least 12/72.
function AmmoRule.retryFloor(w: Wallet, magSize: number)
	if not w.owned.Pistol then
		return
	end
	local mag = math.min(AmmoRule.RetryFloor.mag, magSize)
	if w.pistolMag < mag then
		w.pistolMag = mag
	end
	if w.pistolReserve < AmmoRule.RetryFloor.reserve then
		w.pistolReserve = AmmoRule.RetryFloor.reserve
	end
end

-- Reload only makes sense with reserve and a magazine that is not full.
function AmmoRule.canReload(mag: number, magSize: number, reserve: number): boolean
	return reserve > 0 and mag < magSize
end

-- What happens after a shot: keep firing, reload next, or go melee now.
function AmmoRule.afterShot(mag: number, reserve: number): "ok" | "reload" | "melee"
	if mag > 0 then
		return "ok"
	end
	if reserve > 0 then
		return "reload"
	end
	return "melee"
end

-- Box use: rest boxes once per bear per chapter; refresh boxes once per bear
-- per refresh round (cleared at each prep / finale pause).
function AmmoRule.useKey(boxId: string, userId: number, chapter: number, round: number): string
	return string.format("%s:%d:%d:%d", boxId, userId, chapter, round)
end

-- Cycle 7c item 4: how the Loja shows an ammo row. The server refuses a
-- buy with a full reserve ("Munição cheia") before any coin is taken; the
-- row says so too, so nobody taps it again and again.
function AmmoRule.shopRow(owned: boolean, reserve: number, max: number): "locked" | "full" | "buy"
	if not owned then
		return "locked"
	end
	if reserve >= max then
		return "full"
	end
	return "buy"
end

return AmmoRule
