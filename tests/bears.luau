--!strict
--[[
	E8 bears (cycle 4 item 7): five original bears, role mapping, free-bear
	assignment, switch rule, costume part specs.
	Run: lune run tests/bears.luau
]]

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

local Bears = require("../src/shared/Campaign/Bears")

check("five bears", #Bears.List == 5)
local names = {}
for _, b in Bears.List do
	names[b.name] = b
end
for _, n in { "Téo", "Lia", "Bento", "Nina", "Dudu" } do
	check("bear " .. n, names[n] ~= nil)
end
check("teo builder", names["Téo"].role == "Builder")
check("lia medic", names["Lia"].role == "Medic")
check("bento shooter", names["Bento"].role == "Shooter")
for _, b in Bears.List do
	check(b.id .. " role known", b.role == "Builder" or b.role == "Medic" or b.role == "Shooter")
	local parts = Bears.costume(b)
	check(b.id .. " costume 8-11 parts", #parts >= 8 and #parts <= 11)
	local seen = {}
	local hasEars, hasSnout, hasBelly, hasTail = false, false, false, false
	for _, p in parts do
		check(b.id .. " " .. p.name .. " unique", not seen[p.name])
		seen[p.name] = true
		check(
			b.id .. " " .. p.name .. " target",
			p.target == "Head" or p.target == "UpperTorso" or p.target == "LowerTorso"
		)
		check(b.id .. " " .. p.name .. " size", #p.size == 3 and #p.offset == 3)
		for i = 1, 3 do
			check(b.id .. " " .. p.name .. " small", p.size[i] > 0 and p.size[i] <= 1.4)
			check(b.id .. " " .. p.name .. " close", math.abs(p.offset[i]) <= 0.8)
		end
		hasEars = hasEars or p.name == "OrelhaE"
		hasSnout = hasSnout or p.name == "Focinho"
		hasBelly = hasBelly or p.name == "Barriga"
		hasTail = hasTail or p.name == "Rabo"
	end
	check(b.id .. " bear parts", hasEars and hasSnout and hasBelly and hasTail)
	-- One accessory per bear, different for everyone.
	check(b.id .. " accessory", #parts > 6)
end
-- Colours: fur differs per bear and is a valid RGB triple.
local furs = {}
for _, b in Bears.List do
	local c = Bears.rgbOf(b, "fur")
	local key = table.concat(c, ",")
	check("fur unique " .. b.id, not furs[key])
	furs[key] = true
	for _, k in { "fur", "light", "accent", "dark", "white", "red", "grey" } do
		local v = Bears.rgbOf(b, k)
		check(b.id .. " rgb " .. k, #v == 3 and v[1] >= 0 and v[1] <= 255)
	end
end
local acc = {}
for _, b in Bears.List do
	check("accessory unique " .. b.accessory, not acc[b.accessory])
	acc[b.accessory] = true
end

-- Free bear on join, in list order.
check("first free empty", Bears.firstFree({}) == "Teo")
check("first free skips", Bears.firstFree({ Teo = true, Lia = true }) == "Bento")
check(
	"first free none",
	Bears.firstFree({ Teo = true, Lia = true, Bento = true, Nina = true, Dudu = true }) == nil
)
-- Switch rule.
check("choose ok", Bears.canChoose("Nina", "Teo", {}, true) == "")
check("choose only rest", Bears.canChoose("Nina", "Teo", {}, false) == "BearOnlyRest")
check("choose taken", Bears.canChoose("Nina", "Teo", { Nina = true }, true) == "BearTaken")
check("choose same", Bears.canChoose("Teo", "Teo", {}, true) == "BearSame")
check("choose unknown", Bears.canChoose("Zumbi", "Teo", {}, true) == "BearUnknown")
check("choose nonstring", Bears.canChoose(5, "Teo", {}, true) == "BearUnknown")

-- Cycle 5 item 1: reads as a bear from behind.
for _, b in Bears.List do
	local by = {}
	for _, p in Bears.costume(b) do
		by[p.name] = p
	end
	local ear = by.OrelhaE
	check(b.id .. " ears big", ear.size[1] >= 0.5 and ear.size[2] >= 0.5)
	local earTop = ear.offset[2] + ear.size[2] / 2
	for _, cap in { by.BoneCopa, by.Faixa } do
		if cap then
			local capTop = cap.offset[2] + cap.size[2] / 2
			check(b.id .. " ears above " .. cap.name, earTop >= capTop + 0.3)
			-- Ear centre outside the cap edge, so the cap cannot swallow it.
			check(
				b.id .. " ear clear of " .. cap.name,
				math.abs(ear.offset[1]) + ear.size[1] / 2 > cap.size[1] / 2 + 0.15
			)
		end
	end
	local tail = by.Rabo
	check(b.id .. " tail visible", tail.size[1] >= 0.4 and tail.offset[3] + tail.size[3] / 2 >= 1.0)
	check(b.id .. " tail contrast", tail.color == "light")
	local fur, light = Bears.rgbOf(b, "fur"), Bears.rgbOf(b, "light")
	local d = math.abs(fur[1] - light[1])
		+ math.abs(fur[2] - light[2])
		+ math.abs(fur[3] - light[3])
	check(b.id .. " light differs from fur", d >= 45)
	check(b.id .. " back patch or backpack", by.Costas ~= nil or by.Mochila ~= nil)
end
-- Cycle 5 item 3: no red cross anywhere (protected emblem); Lia has a heart.
for _, b in Bears.List do
	for _, p in Bears.costume(b) do
		check(b.id .. " no cross " .. p.name, not string.find(string.lower(p.name), "cruz"))
	end
end
do
	local hearts = 0
	for _, p in Bears.costume(Bears.get("Lia") :: any) do
		if string.find(p.name, "Coracao") then
			hearts += 1
		end
	end
	check("lia heart", hearts == 3)
end
check("scale head big", Bears.Scale.head >= 1.25)
check(
	"missing none",
	#Bears.missingParts({ Humanoid = true, Head = true, UpperTorso = true, LowerTorso = true }) == 0
)
check("missing torso", #Bears.missingParts({ Humanoid = true, Head = true }) == 2)

-- Server wiring: costume parts never collide, query or touch, and are massless.
local svc = fs.readFile("src/server/Campaign/BearService.luau")
for _, needle in
	{
		"part.Massless = true",
		"part.CanCollide = false",
		"part.CanQuery = false",
		"part.CanTouch = false",
		"part.Anchored = false",
		"LoadCharacterAppearance = false",
		"WeldConstraint",
		"IsDescendantOf(Workspace)",
		'Instance.new("NumberValue")',
		"ApplyDescription",
		"ChildRemoved",
		"Bears.missingParts",
	}
do
	check("service has " .. needle, string.find(svc, needle, 1, true) ~= nil)
end
-- Only the campaign loads BearService; defense keeps avatars.
local init = fs.readFile("src/server/init.server.luau")
local at = string.find(init, "require(script.Campaign.BearService)", 1, true)
local guard = string.find(init, "if campaign then\n\t-- E8", 1, true)
check("bear service campaign only", at ~= nil and guard ~= nil and guard < at)

if failed > 0 then
	print(string.format("bears: %d failed, %d passed", failed, passed))
	error("bears checks failed")
end
print(string.format("bears checks passed (%d)", passed))
