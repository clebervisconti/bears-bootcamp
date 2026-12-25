--!strict
--[[
	Radio beep variety (cycle 3, E12): every radio line used by the campaign
	has a pattern of built-in sounds, at most 3 beeps, within 0.6 s, and the
	three kinds sound different.
	Run: lune run tests/radio_beep.luau
]]

local RadioBeep = require("../src/shared/Campaign/RadioBeep")
local fs = require("@lune/fs")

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

-- Every say("Radio...") in CampaignService has a known kind.
local source = fs.readFile("src/server/Campaign/CampaignService.luau")
local used = 0
for key in string.gmatch(source, 'say%("(Radio[%w]*)"') do
	used += 1
	check("kind for " .. key, RadioBeep.kind(key) ~= "padrao")
end
check("radio lines found", used >= 10)

for _, key in RadioBeep.keys() do
	local pattern = RadioBeep.pattern(key)
	check(key .. " has beeps", #pattern >= 1 and #pattern <= 3)
	local last = 0
	for _, beep in pattern do
		check(key .. " built-in sound", string.sub(beep.id, 1, 18) == "rbxasset://sounds/")
		check(key .. " volume", beep.volume > 0 and beep.volume <= 0.5)
		check(key .. " speed", beep.speed >= 0.7 and beep.speed <= 1.4)
		last = math.max(last, beep.delay)
	end
	check(key .. " within 0.6 s", last <= RadioBeep.MaxSpan)
end
local a = RadioBeep.pattern("Radio1")
local b = RadioBeep.pattern("RadioOnda3")
local c = RadioBeep.pattern("RadioPortao")
check("three kinds differ", a ~= b and b ~= c and a ~= c and #a ~= #b)
check("unknown key gets one ping", #RadioBeep.pattern("Nada") == 1)

if failed > 0 then
	error(string.format("%d radio beep checks failed", failed))
end
print(string.format("radio beep checks passed (%d)", passed))
