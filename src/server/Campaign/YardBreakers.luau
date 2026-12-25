--!strict
--[[
	Cycle 6 item 4: three breaker boxes on the courtyard walls. One trips per
	finale wave (BreakerRule); a standing bear holds the prompt to switch it
	back. Look: grey box on the wall, lever, a small lamp (green on, red out).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CampaignShared = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Campaign")
local Layout = require(CampaignShared:WaitForChild("Act1Layout"))
local BreakerRule = require(CampaignShared:WaitForChild("BreakerRule"))
local i18n = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("i18n"))

local YardBreakers = {}

type Box = {
	body: BasePart,
	lamp: BasePart,
	glow: PointLight,
	lever: BasePart,
	prompt: ProximityPrompt,
}

local boxes: { Box } = {}
local outIndex = 0
local onFixed: ((Player) -> ())? = nil

local GREEN = Color3.fromRGB(80, 220, 110)
local RED = Color3.fromRGB(255, 60, 40)

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	p.CanTouch = false
	p.Parent = parent
	return p
end

local function paint(b: Box, out: boolean)
	b.lamp.Color = if out then RED else GREEN
	b.glow.Color = if out then RED else GREEN
	b.glow.Brightness = if out then 1.2 else 0.5
	b.glow.Range = if out then 12 else 6
	b.prompt.Enabled = out
	local base = b.body.CFrame
	b.lever.CFrame = base * CFrame.new(0, if out then -0.45 else 0.45, -0.75)
end

export type Opts = {
	parent: Instance,
	canFix: (Player, BasePart) -> boolean,
	fixed: (Player) -> (),
}

function YardBreakers.build(opts: Opts)
	table.clear(boxes)
	onFixed = opts.fixed
	local folder = Instance.new("Folder")
	folder.Name = "Disjuntores"
	local o = Layout.Origin
	for index, s in BreakerRule.Spots do
		local pos = Vector3.new(o.x + s.x, o.y + 4.2, o.z + s.z)
		-- Front of the box (-Z of its CFrame) faces into the yard.
		local cf = CFrame.lookAt(pos, pos + Vector3.new(s.nx, 0, s.nz))
		local body =
			part("Disjuntor", Vector3.new(2.2, 2.8, 1), cf, Color3.fromRGB(150, 156, 160), folder)
		body.Material = Enum.Material.Metal
		body:SetAttribute("Disjuntor", index)
		part(
			"Faixa",
			Vector3.new(2.25, 0.3, 1.02),
			cf * CFrame.new(0, 1.1, 0),
			Color3.fromRGB(250, 200, 40),
			folder
		).CanCollide =
			false
		local lever =
			part("Alavanca", Vector3.new(0.35, 0.9, 0.35), cf, Color3.fromRGB(40, 40, 44), folder)
		lever.CanCollide = false
		lever.CanQuery = false
		local lamp = part(
			"Lampada",
			Vector3.new(0.4, 0.4, 0.2),
			cf * CFrame.new(0.65, 0.75, -0.55),
			GREEN,
			folder
		)
		lamp.Material = Enum.Material.Neon
		lamp.CanCollide = false
		lamp.CanQuery = false
		local glow = Instance.new("PointLight")
		glow.Shadows = false
		glow.Parent = lamp
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "Religar"
		pp.ActionText = i18n.t("PromptBreaker", "pt")
		pp.ObjectText = i18n.t("ThingBreaker", "pt")
		pp.HoldDuration = BreakerRule.Hold
		pp.MaxActivationDistance = 9
		pp.RequiresLineOfSight = false
		pp.GamepadKeyCode = Enum.KeyCode.ButtonB
		pp.Enabled = false
		pp.Parent = body
		local box: Box = { body = body, lamp = lamp, glow = glow, lever = lever, prompt = pp }
		table.insert(boxes, box)
		paint(box, false)
		pp.Triggered:Connect(function(player)
			if outIndex ~= index or not opts.canFix(player, body) then
				return
			end
			YardBreakers.fix()
			local cb = onFixed
			if cb then
				cb(player)
			end
		end)
	end
	folder.Parent = opts.parent
end

function YardBreakers.trip(index: number): boolean
	local b = boxes[index]
	if not b or outIndex ~= 0 then
		return false
	end
	outIndex = index
	paint(b, true)
	return true
end

function YardBreakers.fix()
	local b = boxes[outIndex]
	outIndex = 0
	if b then
		paint(b, false)
	end
end

function YardBreakers.outIndex(): number
	return outIndex
end

function YardBreakers.position(): Vector3?
	local b = boxes[outIndex]
	return if b then b.body.Position else nil
end

return YardBreakers
