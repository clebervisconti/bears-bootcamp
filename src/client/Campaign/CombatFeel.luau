--!strict
--[[
	Campaign combat feel (cycle 4 item 12), only what was missing. Already
	there: hit marker on a zombie (white flash + hit sound, GameFeel), the
	horde warning sign and ping (cycle 3), downed edges (DownedFx).
	Added here, campaign only, edges only (never the centre):
	- hit reaction: when this bear loses energy, the screen edge on the side
	  of the nearest zombie flashes warm orange for 0.35 s (damage direction
	  hint) with a soft thump;
	- low energy: at 30 or less while standing, all four edges pulse softly
	  about once a second with a quiet two-beat heartbeat;
	- reload: a click when the reload starts and another when it ends.
	No change to zombies (look, names, behaviour). Built-in sounds only.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local HitEdge = require(Shared:WaitForChild("Campaign"):WaitForChild("HitEdge"))

local CombatFeel = {}

local player = Players.LocalPlayer
local LOW = 30

-- Damage direction edge (pure, shared/Campaign/HitEdge).
CombatFeel.edgeFor = HitEdge.edgeFor

local function sound(id: string, volume: number, speed: number)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.Parent = SoundService
	s:Play()
	task.delay(2, function()
		s:Destroy()
	end)
end

function CombatFeel.mount()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SensacaoCombate"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 4
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Four edge strips, 9 % deep, fading toward the centre.
	local edges: { [string]: Frame } = {}
	local specs = {
		left = { pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(0.09, 1), rot = 0 },
		right = { pos = UDim2.fromScale(0.91, 0), size = UDim2.fromScale(0.09, 1), rot = 180 },
		top = { pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(1, 0.12), rot = 90 },
		bottom = { pos = UDim2.fromScale(0, 0.88), size = UDim2.fromScale(1, 0.12), rot = 270 },
	}
	for name, spec in specs do
		local f = Instance.new("Frame")
		f.Name = "Borda_" .. name
		f.Position = spec.pos
		f.Size = spec.size
		f.BackgroundColor3 = Color3.fromRGB(255, 140, 40)
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Active = false
		f.Parent = gui
		local g = Instance.new("UIGradient")
		g.Rotation = spec.rot
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		g.Parent = f
		edges[name] = f
	end
	local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local function flash(name: string, color: Color3, strength: number)
		local f = edges[name]
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - strength
		TweenService:Create(f, FADE, { BackgroundTransparency = 1 }):Play()
	end

	local function campaign(): boolean
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		return state ~= nil and state:GetAttribute("Mode") == "campanha"
	end
	local function standing(): boolean
		local s = player:GetAttribute("CampState")
		return s == nil or s == "Standing"
	end

	local function nearestZombieEdge(): string
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local cam = Workspace.CurrentCamera
		if not root or not root:IsA("BasePart") or not cam then
			return "bottom"
		end
		local best: Vector3? = nil
		local bestD = 24
		for _, z in CollectionService:GetTagged(Names.Tags.Zombie) do
			if z:IsA("Model") and z:GetAttribute("Alive") ~= false then
				local p = z:GetPivot().Position
				local d = (p - root.Position).Magnitude
				if d < bestD then
					bestD = d
					best = p
				end
			end
		end
		if not best then
			return "bottom"
		end
		local look = cam.CFrame.LookVector
		local to = best - root.Position
		return CombatFeel.edgeFor(look.X, look.Z, to.X, to.Z)
	end

	-- Hit reaction + direction.
	local last = tonumber(player:GetAttribute("Health")) or 100
	player:GetAttributeChangedSignal("Health"):Connect(function()
		local now = tonumber(player:GetAttribute("Health")) or last
		local lost = last - now
		last = now
		if lost <= 0 or not campaign() or not standing() then
			return
		end
		gui.Enabled = true
		flash(
			nearestZombieEdge(),
			Color3.fromRGB(255, 140, 40),
			math.clamp(0.35 + lost / 40, 0.35, 0.7)
		)
		sound("rbxasset://sounds/hit.wav", 0.35, 0.7)
	end)

	-- Low energy: soft pulse on all edges + quiet heartbeat, ~1.1 s apart.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1.1 then
			return
		end
		acc = 0
		local hp = tonumber(player:GetAttribute("Health")) or 100
		if not campaign() or not standing() or hp > LOW or hp <= 0 then
			return
		end
		gui.Enabled = true
		for name in edges do
			flash(name, Color3.fromRGB(230, 90, 70), 0.28)
		end
		sound("rbxasset://sounds/hit.wav", 0.16, 0.45)
		task.delay(0.2, function()
			sound("rbxasset://sounds/hit.wav", 0.12, 0.42)
		end)
	end)

	-- Reload feedback: click at start and at the end.
	player:GetAttributeChangedSignal("Reloading"):Connect(function()
		if not campaign() then
			return
		end
		local on = player:GetAttribute("Reloading") == true
		sound("rbxasset://sounds/switch.wav", if on then 0.35 else 0.45, if on then 0.9 else 1.25)
	end)
end

return CombatFeel
