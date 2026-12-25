--!strict
--[[
	Headless checks for DirectorRule (E5-S1): intensity math and phases.
	Run: lune run tests/director.luau
]]

local DirectorRule = require("../src/shared/Campaign/DirectorRule")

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

local function fixed(a: number, _b: number): number
	return a
end

local function snap(now: number, progress: number?, near: boolean?): DirectorRule.Snapshot
	return {
		now = now,
		bears = { { id = "a", standing = true, progress = progress or 0 } },
		zombieNear = near == true,
		wanderers = 0,
		bodies = 0,
		area = 9000,
		maxWanderers = 12,
		hordes = true,
		locked = false,
	}
end

local out: { DirectorRule.Request } = {}

-- Intensity events.
local st = DirectorRule.new(0, fixed)
DirectorRule.damage(st, "a", 10, 0)
check("damage adds 1:1", st.bears.a.value == 10)
DirectorRule.downed(st, "a", 0)
check("downed adds 40", st.bears.a.value == 50)
DirectorRule.kill(st, "a", 5)
check("close kill +4", st.bears.a.value == 54)
DirectorRule.kill(st, "a", 12)
check("mid kill +2", st.bears.a.value == 56)
DirectorRule.kill(st, "a", 30)
check("far kill +0", st.bears.a.value == 56)
DirectorRule.damage(st, "a", 200, 0)
check("capped at 100", st.bears.a.value == 100)
DirectorRule.damage(st, "a", 0 / 0, 0)
check("nan ignored", st.bears.a.value == 100)

-- No decay while attacked in the last 3 s; then -6/s.
st = DirectorRule.new(0, fixed)
DirectorRule.damage(st, "a", 50, 10)
DirectorRule.step(st, snap(11), 1, fixed, out)
check("no decay at 1 s", st.bears.a.value == 50)
DirectorRule.step(st, snap(12.9), 1, fixed, out)
check("no decay at 2.9 s", st.bears.a.value == 50)
DirectorRule.step(st, snap(13), 1, fixed, out)
check("decay after 3 s", st.bears.a.value == 44)

-- Phases: BuildUp -> Peak at >= 70 -> Fade after 4 s -> Relax -> BuildUp.
st = DirectorRule.new(0, fixed)
check("starts in BuildUp", st.phase == "BuildUp")
DirectorRule.damage(st, "a", 69, 0)
DirectorRule.step(st, snap(0.25), 0.25, fixed, out)
check("69 stays BuildUp", st.phase == "BuildUp")
DirectorRule.damage(st, "a", 1, 0.25)
DirectorRule.step(st, snap(0.5), 0.25, fixed, out)
check("70 -> Peak", st.phase == "Peak" and st.peaks == 1)
DirectorRule.step(st, snap(4.4), 0.25, fixed, out)
check("Peak holds under 4 s", st.phase == "Peak")
DirectorRule.step(st, snap(4.5), 0.25, fixed, out)
check("Peak -> Fade after 4 s", st.phase == "Fade")
-- Intensity is still high (attacked recently): Fade waits.
DirectorRule.damage(st, "a", 30, 4.5)
DirectorRule.step(st, snap(5), 0.5, fixed, out)
check("Fade waits while intense", st.phase == "Fade")
check("Fade spawns nothing", #out == 0)
-- Below 35 but a zombie close: still Fade.
st.bears.a.value = 20
DirectorRule.step(st, snap(9, 0, true), 0.25, fixed, out)
check("Fade waits for zombies within 30", st.phase == "Fade")
DirectorRule.step(st, snap(9.25, 50, false), 0.25, fixed, out)
check("Fade -> Relax when calm", st.phase == "Relax" and st.relaxes == 1)
DirectorRule.step(st, snap(20, 100), 0.25, fixed, out)
check("Relax holds", st.phase == "Relax")
check("Relax spawns nothing", #out == 0)
DirectorRule.step(st, snap(21, 171), 0.25, fixed, out)
check("Relax -> BuildUp after 120 studs", st.phase == "BuildUp")

-- Fade times out at 20 s; Relax times out at 25 s.
st = DirectorRule.new(0, fixed)
st.phase = "Fade"
st.phaseStart = 0
st.bears.a = { value = 90, lastAttacked = 100 }
DirectorRule.step(st, snap(19.9), 0.1, fixed, out)
check("Fade before 20 s", st.phase == "Fade")
DirectorRule.step(st, snap(20), 0.1, fixed, out)
check("Fade max 20 s", st.phase == "Relax")
DirectorRule.step(st, snap(44.9), 0.1, fixed, out)
check("Relax before 25 s", st.phase == "Relax")
DirectorRule.step(st, snap(45), 0.1, fixed, out)
check("Relax max 25 s", st.phase == "BuildUp")

-- Spawns: wanderers by area (1 per 1500, cap), hordes on the timer.
check("wanderers by area", DirectorRule.wandererTarget(9000, 12) == 6)
check("wanderers capped by chapter", DirectorRule.wandererTarget(30000, 6) == 6)
check("wanderers capped at 12", DirectorRule.wandererTarget(90000, 99) == 12)
check("horde solo 6", DirectorRule.hordeSize(1) == 6)
check("horde five 14", DirectorRule.hordeSize(5) == 14)
check("horde cap 16", DirectorRule.hordeSize(9) == 16)
st = DirectorRule.new(0, fixed) -- first horde at 35 s with the fixed rng (cycle 5)
local n = DirectorRule.step(st, snap(1), 0.25, fixed, out)
check("BuildUp tops up wanderers", n == 1 and out[1].kind == "errante" and out[1].count == 6)
DirectorRule.step(st, snap(100), 0.25, fixed, out)
local gotHorde = false
for _, r in out do
	if r.kind == "bando" then
		gotHorde = r.count == 6
	end
end
check("horde at 100 s", gotHorde)
check("next horde rescheduled", st.nextHordeAt == 160)
check(
	"first horde window 35-60",
	DirectorRule.Config.HordeFirstMin == 35 and DirectorRule.Config.HordeFirstMax == 60
)
check(
	"horde every 60-100",
	DirectorRule.Config.HordeMin == 60 and DirectorRule.Config.HordeMax == 100
)
check("first horde not before 35 s", DirectorRule.new(0, fixed).nextHordeAt == 35)
check("room group solo ch1", DirectorRule.roomGroupSize(1, 1) == 1)
check("room group 3 bears ch1", DirectorRule.roomGroupSize(1, 3) == 2)
check("room group capped", DirectorRule.roomGroupSize(2, 5) == 3)
check("room groups budget", DirectorRule.roomGroups(10, 3, 0) == 4)
check("room groups keep horde room", DirectorRule.roomGroups(10, 2, 20) == 2)
check("room groups none when full", DirectorRule.roomGroups(5, 2, 30) == 0)
local full = snap(201)
full.bodies = 30
check("body cap blocks spawns", DirectorRule.step(st, full, 0.25, fixed, out) == 0)
local noHordes = snap(300)
noHordes.hordes = false
DirectorRule.step(st, noHordes, 0.25, fixed, out)
for _, r in out do
	check("chapter without hordes", r.kind ~= "bando")
end
local locked = snap(400)
locked.locked = true
check("climax lock spawns nothing", DirectorRule.step(st, locked, 0.25, fixed, out) == 0)
check("climax lock is BuildUp", st.phase == "BuildUp")

-- Cycle 3, E5-S5: juice drop when the group stays low.
do
	local j = DirectorRule.newJuice()
	check("juice: avg of none is nil", DirectorRule.averageEnergy({}) == nil)
	check("juice: avg 30", DirectorRule.averageEnergy({ 20, 40 }) == 30)
	check("juice: downed counts as 0", DirectorRule.averageEnergy({ 0, 60 }) == 30)
	check("juice: not at start", not DirectorRule.juiceStep(j, 30, 0))
	check("juice: not at 19 s", not DirectorRule.juiceStep(j, 30, 19))
	check("juice: drops at 20 s", DirectorRule.juiceStep(j, 30, 20))
	check("juice: only once", not DirectorRule.juiceStep(j, 10, 60))
	DirectorRule.resetJuice(j)
	check("juice: new chapter starts over", not DirectorRule.juiceStep(j, 30, 100))
	check("juice: recover resets the timer", not DirectorRule.juiceStep(j, 45, 110))
	check("juice: low again", not DirectorRule.juiceStep(j, 39, 111))
	check("juice: 19 s after the reset", not DirectorRule.juiceStep(j, 39, 130))
	check("juice: 20 s after the reset", DirectorRule.juiceStep(j, 39, 131))
	local k = DirectorRule.newJuice()
	check("juice: 40 is not low", not DirectorRule.juiceStep(k, 40, 0) and k.lowSince == nil)
	check("juice: nil avg resets", not DirectorRule.juiceStep(k, nil, 5) and k.lowSince == nil)
	check("juice: NaN ignored", not DirectorRule.juiceStep(k, 0 / 0, 6) and k.lowSince == nil)
end

if failed > 0 then
	error(string.format("%d director checks failed", failed))
end
print(string.format("director checks passed (%d)", passed))
