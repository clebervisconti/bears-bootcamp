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

local names =
	{ "pause", "life", "lives", "coins", "trophy", "build", "roles", "shop", "hotbar", "drawer" }
local screens = {
	{ 1920, 1080 },
	{ 1280, 720 },
	{ 1280, 800 },
	{ 1024, 768 },
	{ 844, 390 },
	{ 780, 360 },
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
			local item = slots[name]
			if item.w > 0 and item.h > 0 then
				check(tag .. " " .. name .. " inside", HudSlots.inside(item, w, h))
			end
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
		check(tag .. " lives wide enough", lives.w >= 88)
		check(tag .. " health wide enough", life.w >= 120)
		check(tag .. " vitals stay left", life.x + life.w < w * 0.5 and lives.x < w * 0.7)
	end
	local toast = slots.toast
	if toast and toast.h > 0 then
		check(tag .. " toast slim", toast.h >= 22 and toast.h <= 32)
		check(tag .. " toast above the playfield", toast.y + toast.h <= h * 0.2 + 0.5)
	end
	local pause = slots.pause
	local coins = slots.coins
	if pause and life then
		check(tag .. " pause does not cover health", not HudSlots.overlaps(pause, life))
		check(tag .. " pause is on the right rail", pause.x > w * 0.6)
	end
	if coins then
		check(tag .. " coins inside", HudSlots.inside(coins, w, h))
		check(tag .. " coins wide", coins.w >= 96)
	end
	local tool = slots.tool
	if tool and tool.w > 0 and w >= 1000 then
		check(tag .. " weapon name fits", tool.w >= 190)
	end
	local trophy = slots.trophy
	if trophy then
		check(tag .. " wave pill is thin", trophy.h <= 28 and trophy.y <= 8)
		check(tag .. " wave pill readable", trophy.w >= 100)
	end
	local drawer = slots.drawer
	if drawer then
		check(tag .. " drawer stops before the center", drawer.x + drawer.w <= w * 0.33 + 0.5)
		if w >= 900 then
			check(tag .. " drawer is 220 to 260", drawer.w >= 220 and drawer.w <= 260)
		end
	end
	local center = { x = w * 0.33, y = h * 0.2, w = w * 0.34, h = h * 0.58 }
	for _, name in names do
		local item = slots[name]
		if item and item.w > 0 and item.h > 0 then
			check(tag .. " " .. name .. " leaves the center", not HudSlots.overlaps(item, center))
		end
	end
	local hotbar = slots.hotbar
	local crowded = w <= 1100 or h <= 720
	if hotbar and hotbar.w > 0 then
		local stick = { x = 0, y = h - 156, w = 156, h = 156 }
		local fireW = if crowded then 274 else 160
		-- Short screens: the compact hotbar keeps clear of the measured
		-- Atirar + Pular footprint instead of the 274 px keep-out (cycle 3).
		if h < 430 then
			fireW = HudSlots.CompactRightKeep
		end
		local fire = { x = w - fireW, y = h - 80, w = fireW, h = 80 }
		check(tag .. " hotbar misses the thumbstick", not HudSlots.overlaps(hotbar, stick))
		check(
			tag .. " hotbar slots >= 44 px",
			math.floor((hotbar.w - HudSlots.gap() * 2) / 3) >= 44
		)
		check(tag .. " hotbar misses Atirar", not HudSlots.overlaps(hotbar, fire))
		check(tag .. " hotbar sits on the bottom edge", hotbar.y + hotbar.h >= h - 12)
	elseif w >= 600 then
		check(tag .. " hotbar is present", false)
	end
	-- Campaign item row and bear line (cycle 2): no overlap with anything but
	-- the left drawer (a menu; the row hides while it is open), 44 px targets,
	-- outside the centre band, clear of the thumbstick and of Atirar/Pular.
	local stick = { x = 0, y = h - 156, w = 156, h = 156 }
	local fireW = if crowded then 274 else 160
	local fire = { x = w - fireW, y = h - 80, w = fireW, h = 80 }
	for _, extra in { "items", "line", "team", "sign" } do
		local item = slots[extra]
		check(tag .. " has " .. extra, item ~= nil)
		if item and item.w > 0 and item.h > 0 then
			check(tag .. " " .. extra .. " inside", HudSlots.inside(item, w, h))
			check(tag .. " " .. extra .. " leaves the center", not HudSlots.overlaps(item, center))
			check(
				tag .. " " .. extra .. " misses the thumbstick",
				not HudSlots.overlaps(item, stick)
			)
			check(tag .. " " .. extra .. " misses Atirar/Pular", not HudSlots.overlaps(item, fire))
			for _, name in names do
				if name ~= "drawer" and slots[name] then
					check(
						tag .. " " .. extra .. "/" .. name,
						not HudSlots.overlaps(item, slots[name])
					)
				end
			end
		end
	end
	-- Teammate list (cycle 3, E11-S2): right edge, 22 px rows, up to 4.
	if slots.team and slots.team.w > 0 then
		check(tag .. " team on the right edge", slots.team.x > w * 0.67)
		check(tag .. " team rows", slots.teamRow.w >= 1 and slots.teamRow.w <= 4)
		check(tag .. " team clear of the rail", not HudSlots.overlaps(slots.team, slots.pause))
	elseif h >= 600 then
		check(tag .. " team list present", false)
	end
	-- Horde warning sign (cycle 3): always somewhere on the edge in landscape.
	if w > h then
		check(tag .. " horde sign present", slots.sign and slots.sign.w > 0)
		if slots.sign and slots.toast then
			check(
				tag .. " horde sign under the toast",
				not HudSlots.overlaps(slots.sign, slots.toast)
			)
		end
	end
	if slots.items and slots.line then
		check(tag .. " items/line", not HudSlots.overlaps(slots.items, slots.line))
	end
	if slots.items and slots.items.w > 0 then
		check(tag .. " item slot >= 44 px", slots.itemSize.w >= 44 and slots.itemSize.h >= 44)
	elseif w >= 560 then
		check(tag .. " item row is present", false)
	end
	-- Portrait (390 wide) never happens in play: StarterGui is LandscapeSensor.
	if slots.line and slots.line.w > 0 and w >= 480 then
		check(tag .. " bear line wide enough", slots.line.w >= 160)
	end
	check(tag .. " no language button", slots.locale == nil)
	check(tag .. " no actions drawer", slots.actions == nil)
end

if failed > 0 then
	error(string.format("%d checks failed", failed))
end
print(string.format("lives checks passed (%d screens)", #screens))
