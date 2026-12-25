--!strict
-- Cycle 5 item 8: no campaign line names a keyboard key on every device.
local fs = require("@lune/fs")
local Strings = require("../src/shared/i18n/Strings")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
local pt = Strings.pt :: { [string]: string }
local src = fs.readFile("src/shared/Campaign/CampaignText.luau")
-- Same rule as CampaignText.variant, read from the source list.
local perDevice = {}
local list = string.match(src, "CampaignText.PerDevice = {([^}]*)}") or ""
for key in string.gmatch(list, "(%w+) = true") do
	perDevice[key] = true
end
check("per-device keys found", perDevice.ObjFechar == true and perDevice.HelpHint == true)
for key in perDevice do
	check(key .. " neutral", pt[key] ~= nil)
	check(
		key .. " keyboard says E",
		pt[key .. "Key"] ~= nil and string.find(pt[key .. "Key"], " E ", 1, true) ~= nil
	)
	check(
		key .. " gamepad says B",
		pt[key .. "Pad"] ~= nil and string.find(pt[key .. "Pad"], " B ", 1, true) ~= nil
	)
	check(
		key .. " touch says o botão",
		pt[key .. "Touch"] ~= nil and string.find(pt[key .. "Touch"], "o botão", 1, true) ~= nil
	)
	check(key .. " neutral names no key", not string.find(pt[key], " E ", 1, true))
end
-- No other Portuguese line names the E/H/R3 keys outside a device variant.
for key, text in pt do
	local variant = string.sub(key, -3) == "Key"
		or string.sub(key, -3) == "Pad"
		or string.sub(key, -5) == "Touch"
	if not variant then
		check(
			key .. " no bare E key",
			not string.find(text, "Segure[m]? E ") and not string.find(text, "Aperte[m]? E ")
		)
	end
end
local combat = fs.readFile("src/client/CombatClient.luau")
check("toasts use device key", string.find(combat, "CampaignText.deviceKey(key)", 1, true) ~= nil)
check(
	"objective uses device key",
	string.find(src, "key = CampaignText.deviceKey(key)", 1, true) ~= nil
)
if failed > 0 then
	print(string.format("input_words: %d failed, %d passed", failed, passed))
	error("input_words checks failed")
end
print(string.format("input_words checks passed (%d)", passed))
