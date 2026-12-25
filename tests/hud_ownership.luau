--!strict
--[[
	Cycle 3 finding 1: MatchChrome.paint() must never hide a widget another
	module owns. ItemBar (campaign items) was missing from both lists, so
	every StatTempo tick hid it again.
	Run: lune run tests/hud_ownership.luau
]]

local HudOwnership = require("../src/shared/Defense/HudOwnership")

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

-- Owned elsewhere: paint must leave them alone.
for _, name in
	{
		"ItemBar",
		"EdgeDrawer",
		"ShopDrawer",
		"PauseCard",
		"Retry",
		"Summary",
		"HoldSkip",
		"Ready",
		"Toast",
		"Fallen",
		"KingLine",
	}
do
	check("paint keeps " .. name, not HudOwnership.paintHides(name))
end
-- Shown while playing by paint itself.
for _, name in { "Hotbar", "LifeBar", "FireButton", "PauseButton" } do
	check("paint shows " .. name, not HudOwnership.paintHides(name))
end
-- Defense-only leftovers that paint is meant to hide.
for _, name in { "Status", "Actions", "Match", "Hands", "Signals", "Tutorial", "NightChoices" } do
	check("paint hides " .. name, HudOwnership.paintHides(name))
end
-- No name in both lists (one owner per widget).
for name in HudOwnership.OwnVisibility do
	check("single owner " .. name, HudOwnership.ShowWhilePlaying[name] == nil)
end

print(string.format("hud_ownership: %d passed, %d failed", passed, failed))
if failed > 0 then
	error("hud_ownership failed")
end
