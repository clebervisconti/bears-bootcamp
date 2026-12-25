--!strict
--[[
	UI audit geometry (E15-S3). Pure: rectangles in, findings out, so Lune
	tests it. The Studio client runner (client/UiAuditClient) collects every
	visible GuiButton, including Roblox's TouchGui JumpButton, in the shared
	AbsolutePosition space (the same space TouchFit uses) and prints the
	result as "UI AUDIT ..." lines.

	Checks:
	- touch targets: both sides >= MinTarget (44 px);
	- pairwise overlaps between buttons that are not nested in each other;
	- jump vs shoot: clear gap between Pular and Atirar >= JumpGap (12 px);
	- centre band (x 33-67 %, y 20-78 % of the canvas) stays empty during
	  play; the caller passes allowCenter for Game Over, Victory and Pause.
]]

local UiAudit = {}

UiAudit.MinTarget = 44
UiAudit.JumpGap = 12

export type Rect = {
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	-- Index of the rect this one is nested in (button inside a button), or nil.
	parent: number?,
	-- Kind for the jump/shoot check: "jump", "shoot" or nil.
	role: string?,
}

export type Overlap = { a: string, b: string, area: number }

export type Report = {
	count: number,
	small: { Rect },
	overlaps: { Overlap },
	center: { Rect },
	jumpShootGap: number?, -- nil when one of the two is not on screen
	hasJump: boolean,
	hasShoot: boolean,
	pass: boolean,
}

local function overlapArea(a: Rect, b: Rect): number
	local w = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
	local h = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
	if w <= 0 or h <= 0 then
		return 0
	end
	return w * h
end

-- Clear distance between two rects (negative when they overlap).
function UiAudit.gap(a: Rect, b: Rect): number
	local dx = math.max(b.x - (a.x + a.w), a.x - (b.x + b.w))
	local dy = math.max(b.y - (a.y + a.h), a.y - (b.y + b.h))
	return math.max(dx, dy)
end

local function nested(rects: { Rect }, i: number, j: number): boolean
	-- True when i is inside j (or j inside i) through the parent chain.
	local function under(child: number, ancestor: number): boolean
		local p = rects[child].parent
		local guard = 0
		while p and guard < 64 do
			if p == ancestor then
				return true
			end
			p = rects[p].parent
			guard += 1
		end
		return false
	end
	return under(i, j) or under(j, i)
end

function UiAudit.run(
	rects: { Rect },
	canvasW: number,
	canvasH: number,
	allowCenter: boolean
): Report
	local report: Report = {
		count = #rects,
		small = {},
		overlaps = {},
		center = {},
		jumpShootGap = nil,
		hasJump = false,
		hasShoot = false,
		pass = true,
	}
	local center: Rect = {
		name = "centro",
		x = canvasW * 0.33,
		y = canvasH * 0.2,
		w = canvasW * 0.34,
		h = canvasH * 0.58,
	}
	local jump: Rect? = nil
	local shoot: Rect? = nil
	for i, r in rects do
		if r.w < UiAudit.MinTarget or r.h < UiAudit.MinTarget then
			table.insert(report.small, r)
		end
		if not allowCenter and overlapArea(r, center) > 0 then
			table.insert(report.center, r)
		end
		if r.role == "jump" then
			jump = r
		elseif r.role == "shoot" then
			shoot = r
		end
		for j = i + 1, #rects do
			local other = rects[j]
			local area = overlapArea(r, other)
			if area > 0 and not nested(rects, i, j) then
				table.insert(
					report.overlaps,
					{ a = r.name, b = other.name, area = math.floor(area) }
				)
			end
		end
	end
	report.hasJump = jump ~= nil
	report.hasShoot = shoot ~= nil
	if jump and shoot then
		report.jumpShootGap = UiAudit.gap(jump, shoot)
	end
	report.pass = #report.small == 0
		and #report.overlaps == 0
		and #report.center == 0
		and (report.jumpShootGap == nil or (report.jumpShootGap :: number) >= UiAudit.JumpGap)
	return report
end

-- Campaign widgets (labels and frames, not only buttons; cycle 3, E11-S1):
-- each must stay out of the centre band during play and must not cover a
-- button, except the buttons inside it (path prefix "<widget>/").
export type WidgetReport = { center: { Rect }, overlaps: { Overlap } }

function UiAudit.widgets(
	widgets: { Rect },
	buttons: { Rect },
	canvasW: number,
	canvasH: number,
	allowCenter: boolean
): WidgetReport
	local out: WidgetReport = { center = {}, overlaps = {} }
	local center: Rect = {
		name = "centro",
		x = canvasW * 0.33,
		y = canvasH * 0.2,
		w = canvasW * 0.34,
		h = canvasH * 0.58,
	}
	for _, wgt in widgets do
		if not allowCenter and overlapArea(wgt, center) > 0 then
			table.insert(out.center, wgt)
		end
		local prefix = wgt.name .. "/"
		for _, btn in buttons do
			if string.sub(btn.name, 1, #prefix) ~= prefix then
				local area = overlapArea(wgt, btn)
				if area > 0 then
					table.insert(
						out.overlaps,
						{ a = wgt.name, b = btn.name, area = math.floor(area) }
					)
				end
			end
		end
	end
	return out
end

-- One widget that must stay clear of the centre band and of every other
-- button (cycle 4: hold button / prompt chip in the top slot, item row vs
-- the real thumbstick). Returns "" when clear, else the reason.
function UiAudit.clearOf(item: Rect, others: { Rect }, canvasW: number, canvasH: number): string
	local center: Rect = {
		name = "centro",
		x = canvasW * 0.33,
		y = canvasH * 0.2,
		w = canvasW * 0.34,
		h = canvasH * 0.58,
	}
	if overlapArea(item, center) > 0 then
		return "na faixa central"
	end
	local prefix = item.name .. "/"
	for _, other in others do
		if other.name ~= item.name and string.sub(other.name, 1, #prefix) ~= prefix then
			if overlapArea(item, other) > 0 then
				return "sobre " .. other.name
			end
		end
	end
	return ""
end

-- Context for the Pular/Atirar line (cycle 3). input is the PreferredInput
-- name; skip is why the touch pair may be absent on purpose ("" in play):
-- Game Over, Victory, Pause, building, a menu or a fallen bear.
export type JumpShootContext = { input: string, skip: string }

-- Returns the "UI AUDIT JUMP_SHOOT ..." text and whether it passes.
-- Desktop and gamepad have no on-screen Pular/Atirar: n/a, never a fail.
-- On touch during play both must be on screen with a clear gap >= JumpGap.
function UiAudit.jumpShoot(report: Report, ctx: JumpShootContext): (string, boolean)
	if ctx.input ~= "Touch" then
		return string.format("JUMP_SHOOT n/a (%s)", ctx.input), true
	end
	if ctx.skip ~= "" then
		return string.format("JUMP_SHOOT n/a (Touch, %s)", ctx.skip), true
	end
	if not report.hasJump and not report.hasShoot then
		return "JUMP_SHOOT FAIL sem Pular e sem Atirar na tela (Touch, jogando)", false
	elseif not report.hasJump then
		return "JUMP_SHOOT FAIL sem Pular na tela (Touch, jogando)", false
	elseif not report.hasShoot then
		return "JUMP_SHOOT FAIL sem Atirar na tela (Touch, jogando)", false
	end
	local gap = report.jumpShootGap :: number
	if gap < UiAudit.JumpGap then
		return string.format("JUMP_SHOOT FAIL gap=%d (< %d)", gap, UiAudit.JumpGap), false
	end
	return string.format("JUMP_SHOOT gap=%d", gap), true
end

return UiAudit
