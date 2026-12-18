--!strict
--[[
	Headless checks for the 3-lives rule and the match HUD boxes.
	Run: lune run tests/lives.luau
]]

local fs = require("@lune/fs")
local LivesRule = require("../src/shared/Defense/LivesRule")
local HudSlots = require("../src/shared/Defense/HudSlots")
local Strings = require("../src/shared/i18n/Strings")

local balanceSource = fs.readFile("src/shared/Defense/Balance.luau")

local failed = 0

local function check(name: string, ok: boolean)
	if not ok then
		failed += 1
		print("FAIL " .. name)
	end
end

local function hasAssign(name: string, value: string): boolean
	return string.find(balanceSource, "Balance." .. name .. " = " .. value, 1, true) ~= nil
end

check("three lives", hasAssign("Lives", "3"))
check("respawn wait", hasAssign("RespawnWait", "3"))
check("spawn protect", hasAssign("SpawnProtect", "3"))

local left = 3
local outcome: LivesRule.Outcome
left, outcome = LivesRule.spend(left)
check("first fall respawns", outcome == "respawn" and left == 2)
left, outcome = LivesRule.spend(left)
check("second fall respawns", outcome == "respawn" and left == 1)
left, outcome = LivesRule.spend(left)
check("third fall is out", outcome == "out" and left == 0)
left, outcome = LivesRule.spend(left)
check("no extra life", outcome == "out" and left == 0)
local badLeft, badOutcome = LivesRule.spend(0 / 0)
check("nan is out", badOutcome == "out" and badLeft == 0)

local function line(locale: string, key: string, amount: number?): string
	local pack = if locale == "en" then Strings.en else Strings.pt
	local template = pack[key]
	if amount == nil then
		return template
	end
	return string.format(template, amount)
end

check("pt two lives", line("pt", "FellBack", 2) == "Você caiu! Voltando em 3s (2 vidas)")
check("en two lives", line("en", "FellBack", 2) == "You fell! Respawning in 3s (2 lives left)")
check("pt one life", line("pt", "FellBackOne") == "Você caiu! Voltando em 3s (1 vida)")
check("en one life", line("en", "FellBackOne") == "You fell! Respawning in 3s (1 life left)")
check("pt hud", string.format(Strings.pt.LivesCount, 3) == "Vidas: 3")
check("en hud", string.format(Strings.en.LivesCount, 3) == "Lives: 3")
check("pt one hud", string.format(Strings.pt.LivesCount, 1) == "Vidas: 1")
check("en one hud", string.format(Strings.en.LivesCount, 1) == "Lives: 1")

local function keepWallet()
	return {
		coins = 40,
		wood = 3,
		stone = 1,
		metal = 2,
		traps = 1,
		melee = "Knife",
		gun = "Pistol",
	}
end

local before = keepWallet()
LivesRule.spend(3)
local after = keepWallet()
check(
	"wallet untouched",
	before.coins == after.coins and before.gun == after.gun and before.wood == after.wood
)

local names = { "pause", "life", "lives", "coins", "trophy", "toast", "help", "build", "tool" }
local screens = {
	{ 1920, 1080 },
	{ 1280, 800 },
	{ 1024, 768 },
	{ 844, 390 },
	{ 667, 375 },
	{ 568, 320 },
	{ 390, 844 },
}

for _, screen in screens do
	local w = screen[1]
	local h = screen[2]
	local slots = HudSlots.place(w, h)
	local tag = string.format("%dx%d", w, h)
	for _, name in names do
		check(tag .. " has " .. name, slots[name] ~= nil)
		if slots[name] then
			check(tag .. " " .. name .. " inside", HudSlots.inside(slots[name], w, h))
		end
	end
	for i = 1, #names do
		for j = i + 1, #names do
			local a = slots[names[i]]
			local b = slots[names[j]]
			if a and b then
				check(tag .. " " .. names[i] .. "/" .. names[j], not HudSlots.overlaps(a, b))
			end
		end
	end
	local life = slots.life
	local lives = slots.lives
	if life and lives then
		check(tag .. " lives beside health", math.abs(lives.y - life.y) < 0.5)
		check(
			tag .. " lives to the right",
			math.abs(lives.x - (life.x + life.w + HudSlots.gap())) < 0.5
		)
		check(tag .. " lives wide enough", lives.w >= 88)
		check(tag .. " health wide enough", life.w >= 64)
	end
	local toast = slots.toast
	if toast then
		check(tag .. " toast slim", toast.h >= 28 and toast.h <= 36)
		check(tag .. " toast high", toast.y + toast.h < h * 0.55)
	end
	local pause = slots.pause
	local coins = slots.coins
	if pause and life then
		check(tag .. " pause left of health", pause.x + pause.w + HudSlots.gap() <= life.x + 0.5)
		check(tag .. " pause same row", math.abs(pause.y - life.y) < 0.5)
	end
	if coins then
		check(tag .. " coins inset", coins.x + coins.w <= w - 12 + 0.5)
		check(tag .. " coins wide", coins.w >= 96)
	end
	check(tag .. " no language button", slots.locale == nil)
end

if failed > 0 then
	error(string.format("%d checks failed", failed))
end
print(string.format("lives checks passed (%d screens)", #screens))
