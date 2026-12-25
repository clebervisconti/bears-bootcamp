--!strict
--[[
	Seven-day row. Claim is optional. Playing first does not burn the day.
	Studio uses a separate store name so a playtest does not write live data.
]]

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))

local PlayerState = require(script.Parent.PlayerState)

local WeekService = {}

type Profile = {
	day: number,
	claimedOn: number,
	tutorial: boolean,
}

local STORE_NAME = if RunService:IsStudio() then "BearsWeek_v1_Studio" else "BearsWeek_v1"
local memory: { [Player]: Profile } = {}
local saving: { [Player]: boolean } = {}

local function todayId(): number
	local shifted = os.time() - 3 * 60 * 60
	local parts = os.date("!*t", shifted)
	if typeof(parts) ~= "table" then
		return 0
	end
	local year = parts.year
	local month = parts.month
	local day = parts.day
	if typeof(year) ~= "number" or typeof(month) ~= "number" or typeof(day) ~= "number" then
		return 0
	end
	return year * 10000 + month * 100 + day
end

local function blank(): Profile
	return { day = 1, claimedOn = 0, tutorial = false }
end

local function store(): GlobalDataStore?
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok and result then
		return result
	end
	return nil
end

local function keyOf(player: Player): string
	return "u_" .. tostring(player.UserId)
end

local function publish(player: Player, profile: Profile)
	local today = todayId()
	player:SetAttribute("WeekDay", profile.day)
	player:SetAttribute("WeekReady", profile.claimedOn ~= today)
	player:SetAttribute("TutorialDone", profile.tutorial == true)
end

local function dress(player: Player)
	if player:GetAttribute("Scarf") ~= true then
		return
	end
	local character = player.Character
	if not character or character:FindFirstChild("BootcampScarf") then
		return
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local model = Instance.new("Model")
	model.Name = "BootcampScarf"
	local colors = {
		Color3.fromRGB(196, 30, 58),
		Color3.fromRGB(245, 245, 245),
		Color3.fromRGB(28, 28, 28),
	}
	for index, color in colors do
		local band = Instance.new("Part")
		band.Name = "Band" .. tostring(index)
		band.Size = Vector3.new(2.1, 0.22, 1.15)
		band.Color = color
		band.Material = Enum.Material.SmoothPlastic
		band.CanCollide = false
		band.CanQuery = false
		band.CanTouch = false
		band.Massless = true
		band.CFrame = torso.CFrame * CFrame.new(0, 0.55 - (index - 1) * 0.22, -0.35)
		band.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = band
		weld.Parent = band
	end
	model.Parent = character
end

local function grant(player: Player, day: number)
	local row = Balance.Week[day]
	if not row then
		return
	end
	if row.kind == "coins" and row.amount then
		PlayerState.addCoins(player, row.amount)
	elseif row.kind == "wood" and row.amount then
		PlayerState.addMaterial(player, "Wood", row.amount)
	elseif row.kind == "scarf" then
		player:SetAttribute("Scarf", true)
		dress(player)
	end
end

function WeekService.grantScarf(player: Player)
	player:SetAttribute("Scarf", true)
	dress(player)
	local saved = store()
	if not saved then
		return
	end
	pcall(function()
		saved:UpdateAsync(keyOf(player), function(old)
			local data = if typeof(old) == "table" then table.clone(old) else {}
			data.scarf = true
			return data
		end)
	end)
end

function WeekService.load(player: Player)
	local profile = blank()
	local saved = store()
	if saved then
		local ok, data = pcall(function()
			return saved:GetAsync(keyOf(player))
		end)
		if ok and typeof(data) == "table" then
			local day = data.day
			local claimedOn = data.claimedOn
			profile.day = if typeof(day) == "number" then math.clamp(math.floor(day), 1, 7) else 1
			profile.claimedOn = if typeof(claimedOn) == "number" then claimedOn else 0
			profile.tutorial = data.tutorial == true
			if data.scarf == true then
				player:SetAttribute("Scarf", true)
			end
		end
	end
	memory[player] = profile
	publish(player, profile)
	dress(player)
end

function WeekService.claim(player: Player): string?
	if saving[player] then
		return "CantNow"
	end
	local profile = memory[player]
	if not profile then
		profile = blank()
		memory[player] = profile
	end
	local today = todayId()
	if profile.claimedOn == today then
		publish(player, profile)
		return "Owned"
	end
	local grantDay = profile.day
	local nextDay = if grantDay >= 7 then 1 else grantDay + 1
	local nextProfile: Profile = {
		day = nextDay,
		claimedOn = today,
		tutorial = profile.tutorial,
	}
	saving[player] = true
	local saved = store()
	local wrote = nextProfile
	if saved then
		local ok, result = pcall(function()
			return saved:UpdateAsync(keyOf(player), function(old)
				local current: Profile = blank()
				if typeof(old) == "table" then
					local day = old.day
					local claimedOn = old.claimedOn
					current.day = if typeof(day) == "number"
						then math.clamp(math.floor(day), 1, 7)
						else 1
					current.claimedOn = if typeof(claimedOn) == "number" then claimedOn else 0
					current.tutorial = old.tutorial == true or profile.tutorial
				end
				if current.claimedOn == today then
					return current
				end
				local hadScarf = typeof(old) == "table" and old.scarf == true
				return {
					day = if current.day >= 7 then 1 else current.day + 1,
					claimedOn = today,
					tutorial = current.tutorial,
					scarf = current.day == 7 or hadScarf,
					lastGrant = current.day,
				}
			end)
		end)
		saving[player] = nil
		if not ok or typeof(result) ~= "table" then
			return "CantNow"
		end
		if result.claimedOn ~= today then
			return "CantNow"
		end
		local lastGrant = result.lastGrant
		if typeof(lastGrant) ~= "number" then
			-- Already claimed today by an earlier write.
			memory[player] = {
				day = if typeof(result.day) == "number" then result.day else nextDay,
				claimedOn = today,
				tutorial = result.tutorial == true,
			}
			publish(player, memory[player] :: Profile)
			return "Owned"
		end
		grantDay = math.clamp(math.floor(lastGrant), 1, 7)
		wrote = {
			day = if typeof(result.day) == "number" then result.day else nextDay,
			claimedOn = today,
			tutorial = result.tutorial == true,
		}
	else
		saving[player] = nil
	end
	memory[player] = wrote
	grant(player, grantDay)
	publish(player, wrote)
	player:SetAttribute("WeekClaimed", os.clock())
	return nil
end

function WeekService.markTutorial(player: Player)
	local profile = memory[player] or blank()
	profile.tutorial = true
	memory[player] = profile
	publish(player, profile)
	local saved = store()
	if not saved then
		return
	end
	task.spawn(function()
		pcall(function()
			saved:UpdateAsync(keyOf(player), function(old)
				local current = if typeof(old) == "table" then old else { day = 1, claimedOn = 0 }
				current.tutorial = true
				return current
			end)
		end)
	end)
end

function WeekService.forget(player: Player)
	memory[player] = nil
	saving[player] = nil
end

function WeekService.bind(player: Player)
	player.CharacterAdded:Connect(function()
		task.defer(dress, player)
	end)
	task.spawn(WeekService.load, player)
end

return WeekService
