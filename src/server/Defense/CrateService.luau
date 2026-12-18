--!strict
--[[
	Mystery crate. Bought with earned R$ only. The odds are on the crate
	before the bear spends. Nothing here is Robux, and R$ cannot be bought.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))

local PlayerState = require(script.Parent.PlayerState)
local Toast = require(script.Parent.Toast)
local WeekService = require(script.Parent.WeekService)

local CrateService = {}

local function oddsText(): string
	local bits = {}
	for _, row in Balance.MysteryCrate.outcomes do
		table.insert(bits, string.format("%d%% %s", row.weight, row.id))
	end
	return table.concat(bits, " · ")
end

local function weightSum(): number
	local sum = 0
	for _, row in Balance.MysteryCrate.outcomes do
		sum += row.weight
	end
	return sum
end

local function stand(name: string, position: Vector3)
	if Workspace:FindFirstChild(name, true) then
		return
	end
	local model = Instance.new("Model")
	model.Name = name
	local box = Instance.new("Part")
	box.Name = "Crate"
	box.Anchored = true
	box.Size = Vector3.new(4, 3, 4)
	box.CFrame = CFrame.new(position)
	box.Color = Color3.fromRGB(150, 100, 55)
	box.Material = Enum.Material.WoodPlanks
	box.Parent = model
	local band = Instance.new("Part")
	band.Name = "Band"
	band.Anchored = true
	band.CanCollide = false
	band.Size = Vector3.new(4.2, 0.35, 4.2)
	band.CFrame = box.CFrame * CFrame.new(0, 0.4, 0)
	band.Color = Color3.fromRGB(196, 30, 58)
	band.Parent = model
	local gui = Instance.new("BillboardGui")
	gui.Name = "Odds"
	gui.Size = UDim2.fromOffset(220, 90)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 80
	gui.Parent = box
	local label = Instance.new("TextLabel")
	label.Name = "Read"
	label.BackgroundTransparency = 0.25
	label.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextWrapped = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Text = string.format(
		"R$ %d\n50%% madeira\n25%% pedra\n15%% mais R$ 20\n10%% cachecol",
		Balance.MysteryCrate.price
	)
	label:SetAttribute(
		"Both",
		string.format(
			"R$ %d\n50%% madeira\n25%% pedra\n15%% mais R$ 20\n10%% cachecol / R$ %d\n50%% wood\n25%% stone\n15%% more R$ 20\n10%% scarf",
			Balance.MysteryCrate.price,
			Balance.MysteryCrate.price
		)
	)
	label.Parent = gui
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyCrate"
	prompt.ObjectText = "Baú surpresa"
	prompt.ActionText = string.format("R$ %d", Balance.MysteryCrate.price)
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.ClickablePrompt = false
	prompt.Parent = box
	prompt.Triggered:Connect(function(player)
		local result = CrateService.buy(player, box)
		if result then
			Toast.send(player, result)
		end
	end)
	box:SetAttribute("Price", Balance.MysteryCrate.price)
	box:SetAttribute("Odds", oddsText())
	model.Parent = Workspace
	CollectionService:AddTag(box, Names.Tags.MysteryCrate)
end

function CrateService.ensure()
	if weightSum() ~= 100 then
		warn("[Bears Bootcamp] mystery crate odds must sum to 100")
	end
	local school = Workspace:FindFirstChild(Names.School)
	local schoolSpawn: BasePart? = nil
	if school then
		for _, inst in school:GetDescendants() do
			if inst:IsA("BasePart") and CollectionService:HasTag(inst, Names.Tags.Spawn) then
				schoolSpawn = inst
				break
			end
		end
	end
	if schoolSpawn then
		stand("MysteryCrateSchool", schoolSpawn.Position + Vector3.new(10, 2, 0))
	end
	local church = Workspace:FindFirstChild(Names.Church)
	local churchGround = church and church:FindFirstChild("Ground")
	if churchGround and churchGround:IsA("BasePart") then
		stand("MysteryCrateChurch", churchGround.Position + Vector3.new(0, 3, 22))
	end
end

function CrateService.buy(player: Player, from: BasePart?): string?
	local rec = PlayerState.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not rec or rec.downed or rec.finished or not root or not root:IsA("BasePart") then
		return "CantNow"
	end
	if
		not from
		or not from:IsA("BasePart")
		or not CollectionService:HasTag(from, Names.Tags.MysteryCrate)
	then
		local nearest: BasePart? = nil
		local nearestDist = 12
		for _, inst in CollectionService:GetTagged(Names.Tags.MysteryCrate) do
			if inst:IsA("BasePart") then
				local dist = (inst.Position - root.Position).Magnitude
				if dist < nearestDist then
					nearest = inst
					nearestDist = dist
				end
			end
		end
		from = nearest
	end
	if not from or (from.Position - root.Position).Magnitude > 14 then
		return "TooFar"
	end
	local price = Balance.MysteryCrate.price
	if not PlayerState.trySpend(player, price) then
		return "NeedCoins"
	end
	local ownedScarf = player:GetAttribute("Scarf") == true
	local roll = math.random(1, 100)
	local cursor = 0
	local granted = "CrateWood"
	for _, row in Balance.MysteryCrate.outcomes do
		cursor += row.weight
		local id = if row.id == "scarf" and ownedScarf then "wood" else row.id
		if roll <= cursor then
			if id == "wood" then
				PlayerState.addMaterial(
					player,
					"Wood",
					if row.id == "wood" then row.amount or 4 else 4
				)
				granted = "CrateWood"
			elseif id == "stone" and row.amount then
				PlayerState.addMaterial(player, "Stone", row.amount)
				granted = "CrateStone"
			elseif id == "coins" and row.amount then
				PlayerState.addCoins(player, row.amount)
				granted = "CrateCoins"
			elseif id == "scarf" then
				WeekService.grantScarf(player)
				granted = "CrateScarf"
			end
			break
		end
	end
	if granted == "CrateWood" and roll > cursor then
		PlayerState.addMaterial(player, "Wood", 4)
	end
	return granted
end

return CrateService
