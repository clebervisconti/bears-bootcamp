--!strict
--[[
	Headless checks for ChapterRule: state machine, rest-room close rule,
	exit rule, checkpoint snapshot/restore (E3-S7) and the finale plan.
	Run: lune run tests/chapter.luau
]]

local ChapterRule = require("../src/shared/Campaign/ChapterRule")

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

-- State machine.
local s: ChapterRule.State = "Resting"
check("resting ignores doorClosed", ChapterRule.step(s, "doorClosed") == nil)
s = ChapterRule.step(s, "exitOpened") :: ChapterRule.State
check("exit door starts traversal", s == "Traversal")
s = ChapterRule.step(s, "climax") :: ChapterRule.State
check("button starts climax prep", s == "ClimaxPrep")
s = ChapterRule.step(s, "prepDone") :: ChapterRule.State
check("prep -> climax", s == "Climax")
check("climax ignores doorClosed", ChapterRule.step(s, "doorClosed") == nil)
s = ChapterRule.step(s, "climaxDone") :: ChapterRule.State
check("climax -> traversal", s == "Traversal")
check("door closes the chapter", ChapterRule.step(s, "doorClosed") == "Resting")
s = ChapterRule.step(s, "finale") :: ChapterRule.State
check("generator starts finale prep", s == "FinalePrep")
s = ChapterRule.step(s, "prepDone") :: ChapterRule.State
check("prep -> finale", s == "Finale")
s = ChapterRule.step(s, "wavesDone") :: ChapterRule.State
check("waves done -> escape", s == "Escape")
check("escape -> won", ChapterRule.step(s, "allAtExit") == "Won")
for _, active in { "Traversal", "ClimaxPrep", "Climax", "FinalePrep", "Finale", "Escape" } do
	check(active .. " can be lost", ChapterRule.step(active :: any, "groupDown") == "Lost")
end
check("resting cannot be lost", ChapterRule.step("Resting", "groupDown") == nil)
check("lost -> retry -> resting", ChapterRule.step("Lost", "retry") == "Resting")
check("won -> replay", ChapterRule.step("Won", "retry") == "Resting")

-- Rest room close rule (E3-S1).
check(
	"all standing inside closes",
	ChapterRule.canClose({
		{ state = "Standing", inside = true },
		{ state = "Standing", inside = true },
	})
)
check("one outside blocks", not ChapterRule.canClose({
	{ state = "Standing", inside = true },
	{ state = "Standing", inside = false },
}))
check("downed blocks even inside", not ChapterRule.canClose({
	{ state = "Standing", inside = true },
	{ state = "Downed", inside = true },
}))
check(
	"out bears do not count",
	ChapterRule.canClose({
		{ state = "Standing", inside = true },
		{ state = "Out", inside = false },
	})
)
check(
	"nobody standing cannot close",
	not ChapterRule.canClose({ { state = "Out", inside = false } })
)
check("exit needs everyone standing", not ChapterRule.allAtExit({
	{ state = "Standing", inside = true },
	{ state = "Standing", inside = false },
}))
check(
	"exit ignores out",
	ChapterRule.allAtExit({
		{ state = "Standing", inside = true },
		{ state = "Out", inside = false },
	})
)

-- Skip and climax sizes.
check("solo skip needs 1", ChapterRule.skipNeed(1) == 1)
check("trio skip needs 2", ChapterRule.skipNeed(3) == 2)
check("climax horde solo 4", ChapterRule.climaxHorde(1) == 4)
check("climax horde five 12", ChapterRule.climaxHorde(5) == 12)
check("climax horde capped", ChapterRule.climaxHorde(9) == 12)
check("climax bar half", ChapterRule.climaxProgress(22.5) == 0.5)
check("climax bar full", ChapterRule.climaxProgress(99) == 1)

-- Checkpoint snapshot and restore (E3-S7).
local rec: ChapterRule.Wallet = {
	coins = 120,
	owned = { Knife = true, Pistol = true },
	melee = "Knife",
	gun = "Pistol",
	pistolReserve = 30,
	pistolMag = 12,
	pumpReserve = 0,
	pumpMag = 0,
}
local snap = ChapterRule.snapshot(rec)
rec.coins = 5
rec.owned.Hammer = true
rec.melee = "Hammer"
rec.pistolReserve = 0
check(
	"snapshot is a copy",
	snap.coins == 120 and snap.owned.Hammer == nil and snap.melee == "Knife"
)
ChapterRule.restore(rec, snap)
check("restore coins", rec.coins == 120)
check(
	"restore weapons",
	rec.owned.Hammer == nil and rec.owned.Pistol == true and rec.melee == "Knife"
)
check("restore ammo", rec.pistolReserve == 30 and rec.pistolMag == 12)
rec.owned.Bat = true
check("restore does not alias", snap.owned.Bat == nil)

-- Finale plan: 3x / 10x / 18x the player bears, king in wave 3.
local seed = 7
local function rng(a: number, b: number): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return a + seed % (b - a + 1)
end
for bears = 1, 5 do
	local plan = ChapterRule.finalePlan(bears, rng)
	check(bears .. " three waves", #plan == 3)
	check(bears .. " wave 1 is 3x", plan[1].quota == 3 * bears)
	check(bears .. " wave 2 is 10x", plan[2].quota == 10 * bears)
	check(bears .. " wave 3 is 18x", plan[3].quota == 18 * bears)
	local kings = 0
	for _, kind in plan[3].call do
		if kind == "King" then
			kings += 1
		end
		check(
			bears .. " only the three zombies",
			kind == "Zombie" or kind == "Lava" or kind == "King"
		)
	end
	check(bears .. " king in wave 3", kings >= 1)
	for _, kind in plan[1].call do
		check(bears .. " no king in wave 1", kind ~= "King")
	end
end
check("plan capped at 5 bears", ChapterRule.finalePlan(9, rng)[3].quota == 90)
check("wave clocks", ChapterRule.Config.WaveClock[3] == 160)

if failed > 0 then
	error(string.format("%d chapter checks failed", failed))
end
print(string.format("chapter checks passed (%d)", passed))
