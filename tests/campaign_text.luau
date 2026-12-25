--!strict
--[[
	Campaign copy checks: every key the campaign code uses has Portuguese text,
	screen lines stay short (60 characters, radio lines included),
	and format strings take numbers. Keys are collected from the source so a
	new key without text fails here.
	Run: lune run tests/campaign_text.luau
]]

local fs = require("@lune/fs")
local Strings = require("../src/shared/i18n/Strings")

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

local pt = Strings.pt :: { [string]: string }

local function utf8len(text: string): number
	return utf8.len(text) or #text
end

-- Keys referenced from campaign code (string literals passed to i18n or Toast,
-- or used as objective/radio/text keys).
local files = {
	"src/server/Campaign/CampaignService.luau",
	"src/server/Campaign/Act1Builder.luau",
	"src/shared/Campaign/Act1Layout.luau",
	"src/shared/Campaign/Acts.luau",
	"src/shared/Campaign/CampaignText.luau",
	"src/client/Campaign/CampaignClient.luau",
	"src/server/Campaign/ItemService.luau",
}
local keys: { [string]: boolean } = {}
for _, path in files do
	local source = fs.readFile(path)
	for key in string.gmatch(source, 'i18n%.[tf]%("([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'Toast%.send%([%w_]+, "([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'Key = "([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'textKey = "([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'objectText = "([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'say%("([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'bearLine%("([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'bearLine, "([%w]+)"') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'pay%([^,]+, "([%w]+)"%)') do
		keys[key] = true
	end
	for key in string.gmatch(source, 'key = "([%w]+)"') do
		keys[key] = true
	end
end
-- Objective keys picked in publish() and HUD state keys.
for _, key in
	{
		"ObjInicio",
		"ObjDescanso",
		"ObjFechar",
		"ObjPrepara",
		"ObjPorta",
		"ObjPausa",
		"ObjPatio",
		"ObjPortao",
		"ObjVenceu",
		"ObjPerdeu",
		"StateStanding",
		"StateDowned",
		"StateOut",
		"DownedWait",
		"OutWatch",
		"HoldStart",
		"HoldPrep",
		"HoldPause",
		"TeamEnergy",
		"TeamDowned",
		"TeamOut",
		"TeamMore",
		"Watching",
		"HordeWarn",
		"RestartAct",
		"Energy",
		"ChapterPay",
		"ActPay",
		"WavePay",
		"WaitAll",
		"WaitDowned",
		"PickedLantern",
		"PickedCrank",
		"PromptOpenDoor",
		"PromptCloseDoor",
		"ItemJuiceName",
		"ItemAmmoName",
		"RoomCamp",
		"RoomTeachers",
		"RoomNurse",
	}
do
	keys[key] = true
end

local count = 0
for key in keys do
	count += 1
	local text = pt[key]
	check("pt text for " .. key, typeof(text) == "string" and text ~= "")
	if typeof(text) == "string" then
		-- Cycle 2: every line, radio included, is at most 60 characters.
		local limit = 60
		check(
			string.format("%s <= %d chars (%d)", key, limit, utf8len(text)),
			utf8len(text) <= limit
		)
		local ok = pcall(string.format, text, 1, 2)
		check(key .. " formats with numbers", ok)
	end
end
check("collected campaign keys", count >= 60)

-- Toast keys used by the campaign are allowed by the server Toast list.
local toastSource = fs.readFile("src/server/Defense/Toast.luau")
for _, path in files do
	local source = fs.readFile(path)
	for key in string.gmatch(source, 'Toast%.send%([%w_]+, "([%w]+)"') do
		check(
			"toast allowed " .. key,
			string.find(toastSource, "\t" .. key .. " = true", 1, true) ~= nil
		)
	end
	for key in string.gmatch(source, 'pay%([^,]+, "([%w]+)"%)') do
		check(
			"toast allowed " .. key,
			string.find(toastSource, "\t" .. key .. " = true", 1, true) ~= nil
		)
	end
end

if failed > 0 then
	error(string.format("%d campaign text checks failed", failed))
end
print(string.format("campaign text checks passed (%d keys, %d checks)", count, passed))
