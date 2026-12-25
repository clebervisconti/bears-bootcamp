--!strict
--[[
	Campaign path arrows (cycle 5 item 7). Pure, Lune-tested.
	Found: huge neon slabs, one always on or inside the bear. Now: at most 4
	thin floor chevrons, the first 7 studs ahead along the path, 5 apart,
	never within 6 studs of the bear, soft (not Neon). When the target is a
	prompt right behind the bears (the rest-room door just walked through),
	the edge says "Porta atrás de vocês".
]]

local ArrowRule = {}

ArrowRule.Count = 4
ArrowRule.Start = 7
ArrowRule.Spacing = 5
ArrowRule.MinBear = 6
ArrowRule.Transparency = 0.35
ArrowRule.BehindRange = 22

-- Distances along the path where chevrons go (shift in [0, Spacing) moves
-- them forward over time). Only those before the end of the path.
function ArrowRule.slots(pathLength: number, shift: number): { number }
	local out = {}
	for i = 1, ArrowRule.Count do
		local d = ArrowRule.Start + (i - 1) * ArrowRule.Spacing + shift
		if d <= pathLength - 1 then
			table.insert(out, d)
		end
	end
	return out
end

-- Horizontal distance check: a chevron this close to the bear is hidden.
function ArrowRule.tooClose(dx: number, dz: number): boolean
	return dx * dx + dz * dz < ArrowRule.MinBear * ArrowRule.MinBear
end

-- Is the target behind the bear (look = facing, to = target - bear, flat)?
function ArrowRule.behind(lookX: number, lookZ: number, toX: number, toZ: number): boolean
	local d = math.sqrt(toX * toX + toZ * toZ)
	local l = math.sqrt(lookX * lookX + lookZ * lookZ)
	if d < 0.5 or l < 0.01 or d > ArrowRule.BehindRange then
		return false
	end
	return (lookX * toX + lookZ * toZ) / (d * l) < -0.35
end

return ArrowRule
