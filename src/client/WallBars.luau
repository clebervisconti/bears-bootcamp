--!strict
--[[
	A health bar over every player-built wall, door and stair, always shown. Reads CoverHealth / MaxCoverHealth, which the server keeps.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local WallBars = {}

local player = Players.LocalPlayer
local bars: { [BasePart]: { board: BillboardGui, conn: RBXScriptConnection } } = {}

-- A plain Folder: a BillboardGui inside a ScreenGui does not draw.
local function holder(): Folder
	local gui = player:WaitForChild("PlayerGui")
	local existing = gui:FindFirstChild("WallBars")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "WallBars"
	folder.Parent = gui
	return folder
end

local function drop(part: BasePart)
	local entry = bars[part]
	if entry then
		entry.conn:Disconnect()
		entry.board:Destroy()
		bars[part] = nil
	end
end

local function track(inst: Instance)
	if not inst:IsA("BasePart") or bars[inst] or typeof(inst:GetAttribute("MaxCoverHealth")) ~= "number" then
		return
	end
	local part = inst
	local board = Instance.new("BillboardGui")
	board.Name = "WallBar"
	board.Adornee = part
	board.Size = UDim2.fromScale(4, 1)
	board.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 1, 0)
	board.AlwaysOnTop = true
	board.MaxDistance = 70
	board.Enabled = false
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	back.BorderSizePixel = 0
	back.Parent = board
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.3
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.AutoLocalize = false
	label.ZIndex = 2
	label.Parent = back
	local function update()
		local health = part:GetAttribute("CoverHealth")
		local max = part:GetAttribute("MaxCoverHealth")
		if typeof(health) ~= "number" or typeof(max) ~= "number" or max <= 0 then
			return
		end
		local share = math.clamp(health / max, 0, 1)
		-- Always shown on every piece, of any material, until it breaks (Cleber).
		board.Enabled = health > 0
		fill.Size = UDim2.fromScale(share, 1)
		label.Text = string.format("%d / %d", math.max(0, math.ceil(health)), max)
		fill.BackgroundColor3 = if share > 0.5
			then Color3.fromRGB(60, 200, 90)
			elseif share > 0.25 then Color3.fromRGB(240, 180, 40)
			else Color3.fromRGB(220, 40, 50)
	end
	bars[part] = { board = board, conn = part.AttributeChanged:Connect(update) }
	update()
	board.Parent = holder()
end

function WallBars.mount()
	CollectionService:GetInstanceAddedSignal(Names.Tags.Cover):Connect(track)
	CollectionService:GetInstanceRemovedSignal(Names.Tags.Cover):Connect(function(inst)
		if inst:IsA("BasePart") then
			drop(inst)
		end
	end)
	for _, inst in CollectionService:GetTagged(Names.Tags.Cover) do
		track(inst)
	end
end

return WallBars
