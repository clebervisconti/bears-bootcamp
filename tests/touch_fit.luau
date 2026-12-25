--!strict
--[[
	Headless checks for TouchFit (E15-S2): Atirar never overlaps Pular,
	keeps >= 12 px from it, stays clear of the top-right rail and inside the
	HUD canvas, on small phone, phone, tablet and desktop sizes. Also checks
	that the rail and hotbar targets are >= 44 px (E15-S4).
	Run: lune run tests/touch_fit.luau
]]

local TouchFit = require("../src/shared/Defense/TouchFit")
local HudSlots = require("../src/shared/Defense/HudSlots")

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

-- Roblox TouchJump layout: small screens (min side <= 500) use a 70 px
-- button at (W-95, H-90); larger screens a 120 px one at (W-170, H-210).
local function jumpFor(w: number, h: number): TouchFit.Box
	if math.min(w, h) <= 500 then
		return { x = w - 95, y = h - 90, w = 70, h = 70 }
	end
	return { x = w - 170, y = h - 210, w = 120, h = 120 }
end

local screens = {
	{ 667, 375 },
	{ 568, 320 },
	{ 780, 360 },
	{ 844, 390 },
	{ 812, 375 },
	{ 1024, 768 },
	{ 1280, 800 },
	{ 1920, 1080 },
}

for _, screen in screens do
	local w, h = screen[1], screen[2]
	local tag = string.format("%dx%d", w, h)
	-- The HUD canvas sits under a 36 px top bar with a safe-area inset.
	for _, inset in { 0, 44 } do
		local canvas = { x = inset, y = 36, w = w - inset * 2, h = h - 36 }
		local slots = HudSlots.place(canvas.w, canvas.h)
		local rail = {}
		for _, name in { "build", "shop", "roles", "pause" } do
			local s = slots[name]
			table.insert(rail, { x = canvas.x + s.x, y = canvas.y + s.y, w = s.w, h = s.h })
			check(tag .. " " .. name .. " >= 44 px tall", s.h >= 44)
		end
		local jump = jumpFor(w, h)
		-- TouchGui ignores the top bar inset: same absolute space here.
		local fire = TouchFit.fire(canvas, { w = 112, h = 48 }, jump, rail)
		local t = tag .. " inset " .. inset
		check(t .. " fire misses jump", not TouchFit.overlaps(fire, jump))
		check(t .. " fire 12 px from jump", TouchFit.gap(fire, jump) >= 12)
		for _, r in rail do
			check(t .. " fire misses rail", not TouchFit.overlaps(fire, r))
		end
		check(
			t .. " fire inside canvas",
			fire.x >= canvas.x
				and fire.y >= canvas.y
				and fire.x + fire.w <= canvas.x + canvas.w
				and fire.y + fire.h <= canvas.y + canvas.h
		)
		check(t .. " fire >= 44 px", fire.w >= 44 and fire.h >= 44)
		-- Fire leaves the middle third of the screen.
		check(t .. " fire leaves the center", fire.x >= w * 0.66 or fire.y >= h * 0.8)
		-- Hotbar stops before Atirar and Pular on its rows.
		local hot = slots.hotbar
		if hot.w > 0 then
			check(t .. " hotbar >= 44 px tall", hot.h >= 44)
			local top = canvas.y + hot.y
			local right = TouchFit.hotbarRight(canvas.x + canvas.w, top, top + hot.h, fire, jump)
			local bar = {
				x = canvas.x + hot.x,
				y = top,
				w = math.min(hot.w, right - (canvas.x + hot.x)),
				h = hot.h,
			}
			check(t .. " hotbar misses fire", not TouchFit.overlaps(bar, fire))
			check(t .. " hotbar misses jump", not TouchFit.overlaps(bar, jump))
		end
	end
end

-- Before TouchGui exists the button sits bottom-right inside the canvas.
local lone = TouchFit.fire({ x = 0, y = 0, w = 800, h = 400 }, { w = 112, h = 48 }, nil, {})
check("no jump: bottom right", lone.x == 800 - 8 - 112 and lone.y == 400 - 8 - 48)
check(
	"gap of overlapping boxes is negative",
	TouchFit.gap({ x = 0, y = 0, w = 10, h = 10 }, { x = 5, y = 5, w = 10, h = 10 }) < 0
)

if failed > 0 then
	error(string.format("%d touch fit checks failed", failed))
end
print(string.format("touch fit checks passed (%d)", passed))
