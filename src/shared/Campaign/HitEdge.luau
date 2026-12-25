--!strict
--[[
	Damage direction hint (cycle 4 item 12). Pure: which screen edge a hit
	came from, from the camera look vector and the direction to the
	nearest zombie on the ground plane.
]]

local HitEdge = {}

-- Which edge a world point is on, seen from the camera: "left", "right",
-- "top" (ahead) or "bottom" (behind). Pure on vectors.
function HitEdge.edgeFor(lookX: number, lookZ: number, toX: number, toZ: number): string
	local lm = math.sqrt(lookX * lookX + lookZ * lookZ)
	local tm = math.sqrt(toX * toX + toZ * toZ)
	if lm < 1e-6 or tm < 1e-6 then
		return "bottom"
	end
	local fx, fz = lookX / lm, lookZ / lm
	local dx, dz = toX / tm, toZ / tm
	local forward = fx * dx + fz * dz
	-- Right vector of the camera on the ground plane: (-fz, fx).
	local right = -fz * dx + fx * dz
	if math.abs(forward) >= math.abs(right) then
		return if forward > 0 then "top" else "bottom"
	end
	return if right > 0 then "right" else "left"
end

return HitEdge
