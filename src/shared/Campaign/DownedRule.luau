--!strict
--[[
	Downed -> rescue -> out (scope §9, D3 working default until Cleber's test).
	Pure: no DataModel. CampaignService applies the results to PlayerState.

	Standing --(energy 0)--> Downed --(teammate holds 2.5 s)--> Standing (50)
	Downed --(40 s, or +30 damage while downed)--> Out
	Out --(teammate wakes the rescue bed)--> Standing (50)

	Solo: the first fall in a chapter gets up by itself after 3 s with 50.
	The second fall in that chapter loses the chapter.
]]

export type State = "Standing" | "Downed" | "Out"

export type Bear = {
	state: State,
	downedAt: number,
	downedDamage: number,
	downedHits: number,
	autoUsed: boolean,
	autoAt: number?,
}

export type FallOutcome = "downed" | "auto" | "lose"

local DownedRule = {}

DownedRule.Config = {
	ReviveHold = 2.5,
	ReviveRange = 6,
	ReviveEnergy = 50,
	OutAfter = 40,
	OutDamage = 30,
	IgnoreAfterHits = 2,
	SoloGetUp = 3,
	BedHold = 3,
	WakeEnergy = 50,
}

function DownedRule.new(): Bear
	return {
		state = "Standing",
		downedAt = 0,
		downedDamage = 0,
		downedHits = 0,
		autoUsed = false,
		autoAt = nil,
	}
end

local function down(bear: Bear, now: number)
	bear.state = "Downed"
	bear.downedAt = now
	bear.downedDamage = 0
	bear.downedHits = 0
end

-- Energy reached 0. solo = this bear is the only one connected.
function DownedRule.fall(bear: Bear, now: number, solo: boolean): FallOutcome
	if bear.state ~= "Standing" then
		return "downed"
	end
	if solo then
		if bear.autoUsed then
			down(bear, now)
			return "lose"
		end
		bear.autoUsed = true
		down(bear, now)
		bear.autoAt = now + DownedRule.Config.SoloGetUp
		return "auto"
	end
	down(bear, now)
	bear.autoAt = nil
	return "downed"
end

-- A zombie hit landed while downed. Returns true when the bear goes Out.
-- A solo automatic get-up never turns into Out.
function DownedRule.hitWhileDowned(bear: Bear, amount: number): boolean
	if bear.state ~= "Downed" or amount ~= amount or amount <= 0 then
		return false
	end
	bear.downedHits += 1
	if bear.autoAt ~= nil then
		return false
	end
	bear.downedDamage += amount
	if bear.downedDamage >= DownedRule.Config.OutDamage then
		bear.state = "Out"
		return true
	end
	return false
end

-- Zombies lose interest in a downed bear after this many hits.
function DownedRule.ignoredByZombies(bear: Bear): boolean
	return bear.state == "Downed" and bear.downedHits >= DownedRule.Config.IgnoreAfterHits
end

-- Time passes. Returns "out", "up" (solo get-up) or nil.
function DownedRule.tick(bear: Bear, now: number): string?
	if bear.state ~= "Downed" then
		return nil
	end
	if bear.autoAt ~= nil then
		if now >= bear.autoAt then
			bear.state = "Standing"
			bear.autoAt = nil
			return "up"
		end
		return nil
	end
	if now - bear.downedAt >= DownedRule.Config.OutAfter then
		bear.state = "Out"
		return "out"
	end
	return nil
end

function DownedRule.secondsLeft(bear: Bear, now: number): number
	if bear.state ~= "Downed" then
		return 0
	end
	if bear.autoAt ~= nil then
		return math.max(0, bear.autoAt - now)
	end
	return math.max(0, DownedRule.Config.OutAfter - (now - bear.downedAt))
end

-- A teammate finished the 2.5 s hold. Returns the energy to stand with, or nil.
function DownedRule.revive(bear: Bear): number?
	if bear.state ~= "Downed" then
		return nil
	end
	bear.state = "Standing"
	bear.autoAt = nil
	return DownedRule.Config.ReviveEnergy
end

-- A teammate woke this bear in a rescue bed.
function DownedRule.wake(bear: Bear): number?
	if bear.state ~= "Out" then
		return nil
	end
	bear.state = "Standing"
	return DownedRule.Config.WakeEnergy
end

-- Hold progress for revive and wake. The hold must be continuous: release resets.
export type Hold = { startedAt: number?, target: string? }

function DownedRule.holdStep(hold: Hold, target: string?, now: number, need: number): boolean
	if target == nil then
		hold.startedAt = nil
		hold.target = nil
		return false
	end
	if hold.target ~= target or hold.startedAt == nil then
		hold.target = target
		hold.startedAt = now
		return false
	end
	return now - (hold.startedAt :: number) >= need
end

-- Rest room door closed / chapter restarted: solo get-up comes back.
function DownedRule.newChapter(bear: Bear)
	bear.autoUsed = false
end

function DownedRule.reset(bear: Bear)
	bear.state = "Standing"
	bear.downedAt = 0
	bear.downedDamage = 0
	bear.downedHits = 0
	bear.autoUsed = false
	bear.autoAt = nil
end

-- Every connected bear is Downed or Out at the same time.
function DownedRule.groupDefeated(bears: { Bear }): boolean
	if #bears == 0 then
		return false
	end
	for _, bear in bears do
		if bear.state == "Standing" then
			return false
		end
		-- A solo get-up in progress is not a defeat yet.
		if bear.state == "Downed" and bear.autoAt ~= nil then
			return false
		end
	end
	return true
end

return DownedRule
