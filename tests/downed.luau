--!strict
--[[
	Headless checks for DownedRule (campaign downed -> rescue -> out, D3).
	Run: lune run tests/downed.luau
]]

local DownedRule = require("../src/shared/Campaign/DownedRule")

local failed = 0
local passed = 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end

local cfg = DownedRule.Config
check("revive hold 2.5", cfg.ReviveHold == 2.5)
check("revive range 6", cfg.ReviveRange == 6)
check("revive at 50", cfg.ReviveEnergy == 50)
check("out after 40", cfg.OutAfter == 40)
check("out damage 30", cfg.OutDamage == 30)

-- Co-op: energy 0 -> Downed (not a lost life).
local b = DownedRule.new()
check("starts standing", b.state == "Standing")
check("co-op fall is downed", DownedRule.fall(b, 100, false) == "downed")
check("downed state", b.state == "Downed")
check("40 s left", DownedRule.secondsLeft(b, 100) == 40)
check("no out at 39 s", DownedRule.tick(b, 139) == nil and b.state == "Downed")
check("out at 40 s", DownedRule.tick(b, 140) == "out" and b.state == "Out")

-- +30 damage while downed -> Out.
b = DownedRule.new()
DownedRule.fall(b, 0, false)
check("12 not out", DownedRule.hitWhileDowned(b, 12) == false)
check("24 not out", DownedRule.hitWhileDowned(b, 12) == false)
check("36 is out", DownedRule.hitWhileDowned(b, 12) == true and b.state == "Out")
check("nan ignored", DownedRule.hitWhileDowned(DownedRule.new(), 0 / 0) == false)

-- Zombies lose interest after 2 hits.
b = DownedRule.new()
DownedRule.fall(b, 0, false)
check("interest at 0 hits", not DownedRule.ignoredByZombies(b))
DownedRule.hitWhileDowned(b, 4)
check("interest at 1 hit", not DownedRule.ignoredByZombies(b))
DownedRule.hitWhileDowned(b, 4)
check("ignored at 2 hits", DownedRule.ignoredByZombies(b))

-- Revive returns 50 and only works while downed.
b = DownedRule.new()
check("cannot revive standing", DownedRule.revive(b) == nil)
DownedRule.fall(b, 0, false)
check("revive gives 50", DownedRule.revive(b) == 50 and b.state == "Standing")

-- Hold timing: 2.5 s continuous; release resets.
local hold: DownedRule.Hold = { startedAt = nil, target = nil }
check("hold starts", DownedRule.holdStep(hold, "ana", 0, cfg.ReviveHold) == false)
check("hold 2.4 not done", DownedRule.holdStep(hold, "ana", 2.4, cfg.ReviveHold) == false)
check(
	"release resets",
	DownedRule.holdStep(hold, nil, 2.45, cfg.ReviveHold) == false and hold.startedAt == nil
)
check("restart", DownedRule.holdStep(hold, "ana", 3, cfg.ReviveHold) == false)
check("2.5 after restart", DownedRule.holdStep(hold, "ana", 5.5, cfg.ReviveHold) == true)
check("switch target resets", DownedRule.holdStep(hold, "bia", 5.6, cfg.ReviveHold) == false)

-- Out -> wake in a rescue bed with 50.
b = DownedRule.new()
DownedRule.fall(b, 0, false)
DownedRule.tick(b, 41)
check("wake from out", DownedRule.wake(b) == 50 and b.state == "Standing")
check("no wake when standing", DownedRule.wake(b) == nil)

-- Group defeat: everyone Downed or Out at once.
local a1, a2, a3 = DownedRule.new(), DownedRule.new(), DownedRule.new()
check("nobody down", not DownedRule.groupDefeated({ a1, a2, a3 }))
DownedRule.fall(a1, 0, false)
DownedRule.fall(a2, 0, false)
check("one standing", not DownedRule.groupDefeated({ a1, a2, a3 }))
DownedRule.fall(a3, 0, false)
check("all downed is defeat", DownedRule.groupDefeated({ a1, a2, a3 }))
DownedRule.tick(a1, 50)
check("downed + out is defeat", DownedRule.groupDefeated({ a1, a2, a3 }))
check("empty group is not defeat", not DownedRule.groupDefeated({}))

-- Solo: first fall gets up by itself after 3 s, second fall loses the chapter.
local s = DownedRule.new()
check("solo first fall is auto", DownedRule.fall(s, 10, true) == "auto")
check("solo auto not a defeat", not DownedRule.groupDefeated({ s }))
check(
	"solo damage does not knock out",
	DownedRule.hitWhileDowned(s, 100) == false and s.state == "Downed"
)
check("solo no get-up at 2.9 s", DownedRule.tick(s, 12.9) == nil)
check("solo gets up at 3 s", DownedRule.tick(s, 13) == "up" and s.state == "Standing")
check("solo second fall loses", DownedRule.fall(s, 20, true) == "lose")
check("solo second fall is defeat", DownedRule.groupDefeated({ s }))
DownedRule.reset(s)
DownedRule.newChapter(s)
check("new chapter gives the get-up back", DownedRule.fall(s, 30, true) == "auto")

-- Cycle 3 finding 3: chapter 1 first fall, hits during the get-up, retry.
local c1 = DownedRule.new()
DownedRule.newChapter(c1) -- chapter 1 starts in Descanso0
check("ch1 first solo fall is auto", DownedRule.fall(c1, 0, true) == "auto")
for i = 1, 6 do
	DownedRule.hitWhileDowned(c1, 20)
	check("ch1 hit " .. i .. " during get-up is not out", c1.state == "Downed")
end
check("ch1 get-up after hits", DownedRule.tick(c1, 3) == "up" and c1.state == "Standing")
check("ch1 second fall loses", DownedRule.fall(c1, 10, true) == "lose")
DownedRule.reset(c1) -- Tentar de novo / Voltar ao inicio do ato
check("after retry first fall is auto again", DownedRule.fall(c1, 20, true) == "auto")
check("after retry get-up", DownedRule.tick(c1, 23) == "up")
local joined = DownedRule.new() -- joined before any chapter event
check("fresh bear first solo fall is auto", DownedRule.fall(joined, 0, true) == "auto")

if failed > 0 then
	error(string.format("%d downed checks failed", failed))
end
print(string.format("downed checks passed (%d)", passed))
