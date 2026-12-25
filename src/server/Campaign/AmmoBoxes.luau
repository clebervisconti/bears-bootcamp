--!strict
--[[
	Free "Caixa de balas" (cycle 5 item 4, AmmoRule). Campaign only.
	Rest-room boxes: one use per bear per chapter (cleared on chapter entry
	and retry). Cantina / courtyard boxes: one use per bear per round; the
	round goes up at every prep and finale pause (AmmoBoxes.refresh).
	Look: a small olive crate with a lid, a yellow band and three brass
	cartridges on top, plus a soft warm light (no Neon block).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AmmoRule = require(Shared:WaitForChild("Campaign"):WaitForChild("AmmoRule"))
local Layout = require(Shared:WaitForChild("Campaign"):WaitForChild("Act1Layout"))
local i18n = require(Shared:WaitForChild("i18n"))
local PlayerState = require(script.Parent.Parent.Defense.PlayerState)
local Toast = require(script.Parent.Parent.Defense.Toast)

local AmmoBoxes = {}

export type Hooks = {
	chapter: () -> number,
	standing: (Player) -> boolean,
	rootOf: (Player) -> BasePart?,
	parent: Instance,
	floorY: number,
}

local used: { [string]: boolean } = {}
local rounds: { [string]: number } = {}
local boxes: { [string]: Model } = {}

local function part(
	model: Model,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

-- Original little ammo crate, about 2.2 x 1.3 x 1.4 studs.
function AmmoBoxes.model(at: Vector3, name: string): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = name
	local base = CFrame.new(at)
	local body = part(
		m,
		"Corpo",
		Vector3.new(2.2, 1, 1.4),
		base * CFrame.new(0, 0.5, 0),
		Color3.fromRGB(86, 102, 62),
		Enum.Material.WoodPlanks
	)
	part(
		m,
		"Tampa",
		Vector3.new(2.3, 0.18, 1.5),
		base * CFrame.new(0, 1.09, 0),
		Color3.fromRGB(70, 84, 50)
	)
	part(
		m,
		"Faixa",
		Vector3.new(2.22, 0.22, 1.42),
		base * CFrame.new(0, 0.55, 0),
		Color3.fromRGB(235, 190, 60)
	)
	for i = -1, 1 do
		local b = part(
			m,
			"Bala",
			Vector3.new(0.5, 0.16, 0.16),
			base * CFrame.new(i * 0.32, 1.42, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(205, 160, 70),
			Enum.Material.Metal
		)
		b.Shape = Enum.PartType.Cylinder
	end
	local light = Instance.new("PointLight")
	light.Range = 6
	light.Brightness = 0.6
	light.Color = Color3.fromRGB(255, 220, 150)
	light.Shadows = false
	light.Parent = body
	m.PrimaryPart = body
	return m, body
end

function AmmoBoxes.build(hooks: Hooks)
	local origin = Layout.Origin
	for _, spec in Layout.AmmoBoxes do
		local at = Vector3.new(origin.x + spec.x, hooks.floorY, origin.z + spec.z)
		local model, body = AmmoBoxes.model(at, spec.id)
		model:SetAttribute("Capitulo", spec.chapter)
		model:SetAttribute("Tipo", spec.kind)
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "PegarBalas"
		pp.ActionText = i18n.t("PromptAmmoBox", "pt")
		pp.ObjectText = i18n.t("ThingAmmoBox", "pt")
		pp.HoldDuration = 0.6
		pp.MaxActivationDistance = 8
		pp.RequiresLineOfSight = false
		pp.GamepadKeyCode = Enum.KeyCode.ButtonB
		pp.Parent = body
		pp.Triggered:Connect(function(player)
			local root = hooks.rootOf(player)
			if
				not root
				or not hooks.standing(player)
				or (root.Position - body.Position).Magnitude > 12
			then
				return
			end
			local c = hooks.chapter()
			local key = AmmoRule.useKey(spec.id, player.UserId, c, rounds[spec.id] or 0)
			if used[key] then
				Toast.send(player, "AmmoBoxUsed")
				return
			end
			local rec = PlayerState.get(player)
			if not rec then
				return
			end
			local addPistol, addPump = AmmoRule.boxFill(rec :: any)
			if addPistol + addPump <= 0 then
				Toast.send(player, "AmmoBoxFull")
				return
			end
			used[key] = true
			PlayerState.mirror(player)
			Toast.send(player, "AmmoBox", addPistol + addPump)
		end)
		model.Parent = hooks.parent
		boxes[spec.id] = model
	end
end

-- New chapter or retry: every box can be used again.
function AmmoBoxes.reset()
	table.clear(used)
	table.clear(rounds)
end

-- Prep / finale pause: the refresh boxes of this chapter come back.
function AmmoBoxes.refresh(chapter: number)
	for _, spec in Layout.AmmoBoxes do
		if spec.kind == "refresh" and spec.chapter == chapter then
			rounds[spec.id] = (rounds[spec.id] or 0) + 1
		end
	end
end

function AmmoBoxes.get(id: string): Model?
	return boxes[id]
end

return AmmoBoxes
