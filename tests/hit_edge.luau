--!strict
-- Damage direction edge (cycle 4 item 12). Run: lune run tests/hit_edge.luau
local HitEdge = require("../src/shared/Campaign/HitEdge")
local failed = 0
local function check(name: string, ok: boolean)
	if not ok then
		failed += 1
		print("FAIL " .. name)
	end
end
-- Camera looks along -Z (Roblox default forward).
check("ahead", HitEdge.edgeFor(0, -1, 0, -5) == "top")
check("behind", HitEdge.edgeFor(0, -1, 0, 5) == "bottom")
check("right", HitEdge.edgeFor(0, -1, 5, 0) == "right")
check("left", HitEdge.edgeFor(0, -1, -5, 0) == "left")
-- Camera looks along +X: right of the screen is +Z.
check("rotated right", HitEdge.edgeFor(1, 0, 0, 5) == "right")
check("rotated left", HitEdge.edgeFor(1, 0, 0, -5) == "left")
check("zero vector", HitEdge.edgeFor(0, 0, 1, 1) == "bottom")
check("on top of me", HitEdge.edgeFor(0, -1, 0, 0) == "bottom")
if failed > 0 then
	error("hit edge checks failed")
end
print("hit edge checks passed (8)")
