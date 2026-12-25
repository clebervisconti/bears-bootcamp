--!strict
--[[
	Light-blue mist for defeated zombies in the campaign (E12-S6). Replaces
	the grey dissolve cubes through ZombieService.setDissolve; defense keeps
	the cubes. Soft, no gore: a short puff of pale blue smoke that is gone in
	under 0.6 s.

	Pooled: 8 invisible anchored parts, each with one ParticleEmitter
	(Enabled = false, bursts with :Emit), reused round-robin. Emitters sit in
	plain Parts (never inside a Union, where particles do not render).
	Built-in texture only (rbxasset://textures/particles/smoke_main.dds).
]]

local Workspace = game:GetService("Workspace")

local Playtest = require(script.Parent.Playtest)

local Mist = {}

local POOL_SIZE = 8
local BURST = 14

local pool: { { part: Part, emitter: ParticleEmitter } } = {}
local nextIndex = 1

local function folder(): Folder
	local existing = Workspace:FindFirstChild("CampanhaNevoa")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "CampanhaNevoa"
	f.Parent = Workspace
	return f
end

local function build()
	local parent = folder()
	for i = 1, POOL_SIZE do
		local part = Instance.new("Part")
		part.Name = "Nevoa" .. i
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = CFrame.new(0, -500, 0)
		part.Parent = parent
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "Nevoa"
		emitter.Enabled = false
		emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
		emitter.Color =
			ColorSequence.new(Color3.fromRGB(190, 230, 255), Color3.fromRGB(150, 205, 255))
		emitter.LightEmission = 0.35
		emitter.Lifetime = NumberRange.new(0.35, 0.55)
		emitter.Speed = NumberRange.new(2, 5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Acceleration = Vector3.new(0, 4, 0)
		emitter.Drag = 3
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-60, 60)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(1, 3.2),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Parent = part
		table.insert(pool, { part = part, emitter = emitter })
	end
end

-- Puff at the spot where the zombie stood (look is unused; kept for the hook).
function Mist.puff(position: Vector3, _look: Vector3)
	if #pool == 0 then
		build()
		Playtest.pass("mist_on_defeat", true)
	end
	local slot = pool[nextIndex]
	nextIndex = (nextIndex % #pool) + 1
	slot.part.CFrame = CFrame.new(position + Vector3.new(0, 1, 0))
	slot.emitter:Emit(BURST)
end

function Mist.lifetime(): number
	return 0.55
end

return Mist
