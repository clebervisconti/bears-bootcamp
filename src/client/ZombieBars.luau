--!strict
--[[
	A health bar over every live zombie, drawn on this client only. It reads
	the Health and MaxHealth attributes the server keeps on each zombie model.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local ZombieBars = {}

local player = Players.LocalPlayer
local bars: { [Model]: BillboardGui } = {}

-- A plain Folder: a BillboardGui inside a ScreenGui does not draw.
local function holder(): Folder
	local gui = player:WaitForChild("PlayerGui")
	local existing = gui:FindFirstChild("ZombieBars")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "ZombieBars"
	folder.Parent = gui
	return folder
end

local function track(model: Instance)
	if not model:IsA("Model") or bars[model] then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	if not root or not root:IsA("BasePart") or not model.Parent then
		return
	end
	local height = model:GetExtentsSize().Y
	local board = Instance.new("BillboardGui")
	board.Name = "Bar"
	board.Adornee = root
	board.Size = UDim2.fromScale(3.6, 0.7)
	board.StudsOffsetWorldSpace = Vector3.new(0, math.max(3, height / 2 + 1), 0)
	board.AlwaysOnTop = true
	board.MaxDistance = 120
	board.ResetOnSpawn = false
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 0.55)
	back.Position = UDim2.fromScale(0, 0.45)
	back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	back.BorderSizePixel = 0
	back.Parent = board
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(220, 40, 50)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 0.45)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.AutoLocalize = false
	label.Parent = board

	local function update()
		local health = model:GetAttribute("Health")
		local max = model:GetAttribute("MaxHealth")
		local alive = model:GetAttribute("Alive") ~= false
		if typeof(health) ~= "number" or typeof(max) ~= "number" or max <= 0 then
			board.Enabled = false
			return
		end
		board.Enabled = alive and health > 0
		local share = math.clamp(health / max, 0, 1)
		fill.Size = UDim2.fromScale(share, 1)
		-- Green when healthy, yellow around half, red when almost dead (Cleber).
		fill.BackgroundColor3 = if share > 0.5
			then Color3.fromRGB(60, 200, 90)
			elseif share > 0.25 then Color3.fromRGB(240, 180, 40)
			else Color3.fromRGB(220, 40, 50)
		label.Text = string.format("%d / %d", math.max(0, math.ceil(health)), max)
	end
	model.AttributeChanged:Connect(update)
	update()
	board.Parent = holder()
	bars[model] = board
	model.Destroying:Connect(function()
		board:Destroy()
		bars[model] = nil
	end)
	model.AncestryChanged:Connect(function()
		-- Pooled or streamed out: drop the bar; a new one comes with the next ChildAdded.
		if not model:IsDescendantOf(Workspace) then
			board:Destroy()
			bars[model] = nil
		end
	end)
end

function ZombieBars.mount()
	-- The server makes the Zombies folder only when the first wave spawns,
	-- which can be minutes after join, so watch for it instead of timing out.
	local function watch(folder: Instance)
		if folder.Name ~= Names.Zombies or not folder:IsA("Folder") then
			return
		end
		folder.ChildAdded:Connect(function(child)
			task.spawn(track, child)
		end)
		for _, child in folder:GetChildren() do
			task.spawn(track, child)
		end
	end
	Workspace.ChildAdded:Connect(watch)
	local existing = Workspace:FindFirstChild(Names.Zombies)
	if existing then
		watch(existing)
	end
end

return ZombieBars
