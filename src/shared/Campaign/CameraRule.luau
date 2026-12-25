--!strict
--[[
	Cycle 6 item 5 (and B12): the local bear fades when the camera comes
	close, so its head never fills the screen in corridors, corners, while
	downed or behind an end card. Pure numbers, Lune-tested.
	Transparency modifier by camera-to-head distance (studs):
	  >= FadeStart: 0 (fully visible)
	  FadeStart..Mid: 0 -> MidAlpha (35 % opacity at Mid)
	  Mid..Hide: MidAlpha -> 1
	  < Hide: 1 (hidden)
]]

local CameraRule = {}

CameraRule.FadeStart = 7
CameraRule.Mid = 3
CameraRule.MidAlpha = 0.65 -- 35 % opacity
CameraRule.Hide = 1.5
CameraRule.Lift = 1.75 -- studs the view rises while standing (bear sits lower)
CameraRule.Rate = 10 -- per second, toward the target modifier

function CameraRule.fade(d: number): number
	if d >= CameraRule.FadeStart then
		return 0
	elseif d >= CameraRule.Mid then
		return CameraRule.MidAlpha
			* (CameraRule.FadeStart - d)
			/ (CameraRule.FadeStart - CameraRule.Mid)
	elseif d >= CameraRule.Hide then
		return CameraRule.MidAlpha
			+ (1 - CameraRule.MidAlpha)
				* (CameraRule.Mid - d)
				/ (CameraRule.Mid - CameraRule.Hide)
	end
	return 1
end

-- Cycle 6 B6 / B15: what stands between the camera and the bear (walls,
-- props, doors and their leaves, also while downed) is hidden almost fully,
-- never a half veil over the screen.
CameraRule.Hidden = 0.92 -- modifier on occluders
CameraRule.Margin = 0.35 -- studs added around each box
CameraRule.Behind = 0.6 -- the segment goes this far past the camera (near plane)
CameraRule.Cell = 16 -- studs, client grid of the act's parts (x / z)

-- Does the segment a -> b (in the box's local space) cross a box of half
-- extents hx, hy, hz (+ margin)? Slab test, pure numbers.
function CameraRule.segmentHits(
	ax: number,
	ay: number,
	az: number,
	bx: number,
	by: number,
	bz: number,
	hx: number,
	hy: number,
	hz: number
): boolean
	local m = CameraRule.Margin
	local t0, t1 = 0, 1
	local a = { ax, ay, az }
	local d = { bx - ax, by - ay, bz - az }
	local h = { hx + m, hy + m, hz + m }
	for i = 1, 3 do
		if math.abs(d[i]) < 1e-6 then
			if math.abs(a[i]) > h[i] then
				return false
			end
		else
			local u = (-h[i] - a[i]) / d[i]
			local v = (h[i] - a[i]) / d[i]
			if u > v then
				u, v = v, u
			end
			t0 = math.max(t0, u)
			t1 = math.min(t1, v)
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end

-- Grid cells (x / z) a segment passes, inclusive, as "i,j" keys.
function CameraRule.cells(ax: number, az: number, bx: number, bz: number): { string }
	local c = CameraRule.Cell
	local out = {}
	local i0, i1 = math.floor(math.min(ax, bx) / c), math.floor(math.max(ax, bx) / c)
	local j0, j1 = math.floor(math.min(az, bz) / c), math.floor(math.max(az, bz) / c)
	for i = i0, i1 do
		for j = j0, j1 do
			table.insert(out, i .. "," .. j)
		end
	end
	return out
end

-- Smooth step toward a target (no jumps frame to frame).
function CameraRule.approach(current: number, target: number, dt: number): number
	local k = math.clamp(dt * CameraRule.Rate, 0, 1)
	return current + (target - current) * k
end

-- How far the view may rise: the lift, minus what a ceiling above the camera
-- leaves (hit distance or nil), keeping 0.5 studs of air.
function CameraRule.lift(ceiling: number?): number
	if ceiling == nil then
		return CameraRule.Lift
	end
	return math.clamp(ceiling - 0.5, 0, CameraRule.Lift)
end

return CameraRule
