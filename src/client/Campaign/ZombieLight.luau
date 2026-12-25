--!strict
--[[
	Cycle 6 item 10: zombies as readable as the bear in dark corridors,
	without touching their look. The nearest few zombies (ZombieLightRule:
	at most Max within Range studs of the camera) carry a soft local fill
	light (no shadows); others carry none. Client only, campaign only.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local ZombieLight = {}

ZombieLight.Max = 6
ZombieLight.Range = 45 -- studs from the camera
ZombieLight.LightRange = 9
ZombieLight.Brightness = 0.7
ZombieLight.Color = Color3.fromRGB(205, 215, 235)
local NAME = "LuzLeitura"

-- Pure: which of the distances get a light (indices, nearest first).
function ZombieLight.pick(distances: { number }, max: number, range: number): { number }
	local idx = {}
	for i, d in distances do
		if d <= range then
			table.insert(idx, i)
		end
	end
	table.sort(idx, function(a, b)
		return distances[a] < distances[b]
	end)
	while #idx > max do
		table.remove(idx)
	end
	return idx
end

function ZombieLight.mount()
	task.spawn(function()
		while true do
			task.wait(0.3)
			local state = ReplicatedStorage:FindFirstChild(Names.State)
			local folder = Workspace:FindFirstChild("Zombies")
			local cam = Workspace.CurrentCamera
			if not state or state:GetAttribute("Mode") ~= "campanha" or not folder or not cam then
				continue
			end
			local roots: { BasePart } = {}
			local dists: { number } = {}
			local at = cam.CFrame.Position
			for _, model in folder:GetChildren() do
				local root = model:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") and model:GetAttribute("Alive") ~= false then
					table.insert(roots, root)
					table.insert(dists, (root.Position - at).Magnitude)
				end
			end
			local keep: { [BasePart]: boolean } = {}
			for _, i in ZombieLight.pick(dists, ZombieLight.Max, ZombieLight.Range) do
				keep[roots[i]] = true
			end
			for _, root in roots do
				local l = root:FindFirstChild(NAME)
				if keep[root] and not l then
					local pl = Instance.new("PointLight")
					pl.Name = NAME
					pl.Range = ZombieLight.LightRange
					pl.Brightness = ZombieLight.Brightness
					pl.Color = ZombieLight.Color
					pl.Shadows = false
					pl.Parent = root
				elseif not keep[root] and l then
					l:Destroy()
				end
			end
		end
	end)
end

return ZombieLight
