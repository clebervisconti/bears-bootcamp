--!strict
-- Cycle 5 item 9: no placeholder drawing text, ground around the exit,
-- courtyard lighter, roof caps over indoor rooms.
local fs = require("@lune/fs")
local Layout = require("../src/shared/Campaign/Act1Layout")
local Greybox = require("../src/shared/Campaign/Greybox")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
local dressing = fs.readFile("src/shared/Campaign/Act1Dressing.luau")
local notes = string.match(dressing, "local NOTES = {(.-)}") or ""
check("drawing not a text note", not string.find(notes, "NotaDesenho", 1, true))
local decor = fs.readFile("src/server/Campaign/Act1Decor.luau")
check("easel draws", string.find(decor, "Act1Decor.drawing(canvas", 1, true) ~= nil)
check("no NotaDesenho text in decor", not string.find(decor, '"NotaDesenho"', 1, true))
check("ground around exit", string.find(decor, '"ChaoFora"', 1, true) ~= nil)
local builder = fs.readFile("src/server/Campaign/Act1Builder.luau")
check("roof caps", string.find(builder, '"Telhado_" .. r.id', 1, true) ~= nil)
check("path lights", string.find(builder, '"LuzCaminho"', 1, true) ~= nil)
check("courtyard path lights 4+", #Layout.PathLights >= 4)
for _, xz in Layout.PathLights do
	local r = Greybox.find(Layout.Rects, xz[1], xz[2])
	check(
		string.format("path light %d,%d in courtyard", xz[1], xz[2]),
		r ~= nil and r.id == "Patio"
	)
	-- Off the main route (z = 0 line) by at least 4 studs or beside it.
	check(string.format("path light %d,%d off route", xz[1], xz[2]), math.abs(xz[2]) >= 4)
end
local court = fs.readFile("src/client/Campaign/CourtyardLight.luau")
check("courtyard ambient lift", string.find(court, "CourtyardLight.Lift = {", 1, true) ~= nil)
check("courtyard campaign only", string.find(court, '"campanha"', 1, true) ~= nil)
-- Item 10: the generator shed is open to the courtyard along its whole side.
local shed = Layout.rect("CasaGerador")
local patio = Layout.rect("Patio")
check("shed exists", shed ~= nil and patio ~= nil)
if shed and patio then
	check("shed wide", shed.x1 - shed.x0 >= 24)
	check(
		"shed touches courtyard",
		shed.z1 == patio.z0 and shed.x0 >= patio.x0 and shed.x1 <= patio.x1
	)
end
check("no shed door strip", Layout.rect("PGerador") == nil)
for _, o in Layout.Objectives do
	if o.id == "gerador" or o.id == "abastecer" then
		local r = Greybox.find(Layout.Rects, o.x, o.z)
		check(o.id .. " in shed", r ~= nil and r.id == "CasaGerador")
	end
end

if failed > 0 then
	print(string.format("cycle5_looks: %d failed, %d passed", failed, passed))
	error("cycle5_looks checks failed")
end
print(string.format("cycle5_looks checks passed (%d)", passed))
