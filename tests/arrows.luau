--!strict
-- Cycle 5 item 7: small floor chevrons, never on the bear.
local fs = require("@lune/fs")
local ArrowRule = require("../src/shared/Campaign/ArrowRule")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
check("at most 5", ArrowRule.Count <= 5 and ArrowRule.Count >= 3)
for shift = 0, ArrowRule.Spacing - 0.5, 0.5 do
	local s = ArrowRule.slots(100, shift)
	check("count " .. shift, #s == ArrowRule.Count)
	for _, d in s do
		check("ahead of bear " .. d, d >= ArrowRule.MinBear)
	end
end
check("short path fewer", #ArrowRule.slots(14, 0) == 2)
check("no arrows when near", #ArrowRule.slots(6, 0) == 0)
check("too close", ArrowRule.tooClose(3, 4))
check("not too close", not ArrowRule.tooClose(6, 1))
check("behind", ArrowRule.behind(0, -1, 0, 8))
check("ahead not behind", not ArrowRule.behind(0, -1, 0, -8))
check("side not behind", not ArrowRule.behind(0, -1, 8, 0))
check("far not behind", not ArrowRule.behind(0, -1, 0, 40))
check("soft", ArrowRule.Transparency >= 0.3)
local src = fs.readFile("src/client/PathArrows.luau")
local camp = string.sub(src, (string.find(src, "Campaign: ", 1, true) or 1))
check("campaign arrows not neon", string.find(camp, "Material.Neon", 1, true) == nil)
check("uses ArrowRule.tooClose", string.find(camp, "ArrowRule.tooClose", 1, true) ~= nil)
check("door behind cue", string.find(camp, "DoorBehind", 1, true) ~= nil)
local strings = fs.readFile("src/shared/i18n/Strings.luau")
check("door behind text", string.find(strings, "Porta atrás de vocês", 1, true) ~= nil)
if failed > 0 then
	print(string.format("arrows: %d failed, %d passed", failed, passed))
	error("arrows checks failed")
end
print(string.format("arrows checks passed (%d)", passed))
