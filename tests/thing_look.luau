--!strict
-- Cycle 5 item 6: objectives and pickups read at a glance, no Neon blocks.
local fs = require("@lune/fs")
local ThingLook = require("../src/shared/Campaign/ThingLook")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
local need = {
	"lanterna",
	"radio",
	"fusivel",
	"painel",
	"chave",
	"manivela",
	"galao",
	"abastecer",
	"gerador",
	"botao",
	"Kit",
	"Suco",
	"Apito",
	"Gosma",
	"Espuma",
	"Despertador",
	"Municao",
	"Madeira",
}
for _, kind in need do
	local look = ThingLook.get(kind)
	check(kind .. " has a look", look ~= nil)
	if look then
		check(kind .. " 2-8 pieces", #look.pieces >= 2 and #look.pieces <= 8)
		check(kind .. " body not neon", look.body.material ~= "Neon")
		if kind ~= "Madeira" then
			check(
				kind .. " soft light",
				look.light ~= nil and look.light.brightness <= 1 and look.light.range <= 8
			)
		end
		for _, p in look.pieces do
			check(
				kind .. " " .. p.name .. " shape",
				p.shape == "block" or p.shape == "ball" or p.shape == "cyl"
			)
			check(
				kind .. " " .. p.name .. " no cross",
				not string.find(string.lower(p.name), "cruz")
			)
			if p.material == "Neon" then
				local small = math.min(p.size[1], p.size[2], p.size[3])
				local big = math.max(p.size[1], p.size[2], p.size[3])
				check(kind .. " " .. p.name .. " neon only tiny", small <= 0.3 and big <= 1.2)
			end
			for i = 1, 3 do
				check(kind .. " " .. p.name .. " close", math.abs(p.at[i]) <= 3.5)
			end
		end
	end
end
-- The kit is a bag with a heart.
local kitHeart = 0
for _, p in (ThingLook.get("Kit") :: any).pieces do
	if string.find(p.name, "Coracao") then
		kitHeart += 1
	end
end
check("kit heart", kitHeart == 3)
-- Generator: one small light, not a big glowing box.
local gen = ThingLook.get("gerador") :: any
local neon = 0
for _, p in gen.pieces do
	if p.material == "Neon" then
		neon += 1
	end
end
check("generator one small light", neon == 1)
-- Wiring: no Neon block left on objectives or pickups.
local builder = fs.readFile("src/server/Campaign/Act1Builder.luau")
check("builder no neon", string.find(builder, "Material.Neon", 1, true) == nil)
check("builder uses looks", select(2, string.gsub(builder, "ThingLooks.apply", "")) >= 5)
local svc = fs.readFile("src/server/Campaign/CampaignService.luau")
check("pickup no neon", string.find(svc, "box.Material = Enum.Material.Neon", 1, true) == nil)
check("pickup look", string.find(svc, 'ThingLooks.apply(box, itemId or "Municao")', 1, true) ~= nil)
if failed > 0 then
	print(string.format("thing_look: %d failed, %d passed", failed, passed))
	error("thing_look checks failed")
end
print(string.format("thing_look checks passed (%d)", passed))
