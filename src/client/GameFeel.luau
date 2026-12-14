--!strict
--[[
	Client juice for the 14 Dec playtest: chest prompt language, hit flash,
	sounds, a first-night checklist, death fade, and the night summary.
	Sounds are engine assets so they play without a private-audio grant.
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local DefenseHud = require(script.Parent.DefenseHud)

local GameFeel = {}

local player = Players.LocalPlayer

local function cue(id: string, volume: number)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.Parent = SoundService
	sound:Play()
	task.delay(2, function()
		sound:Destroy()
	end)
end

local function fire(action: string, extra: string?)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action, extra)
	end
end

function GameFeel.mount(gui: ScreenGui)
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Name ~= "CratePrompt" then
			return
		end
		local locale = DefenseHud.locale()
		prompt.ActionText = i18n.t("OpenChest", locale)
		prompt.ObjectText = i18n.t("ChestName", locale)
	end)

	local list = Instance.new("Frame")
	list.Name = "Tutorial"
	list.AnchorPoint = Vector2.new(0, 0)
	list.Position = UDim2.fromScale(0.02, 0.08)
	list.Size = UDim2.fromOffset(240, 110)
	list.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	list.BackgroundTransparency = 0.15
	list.Parent = gui
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -8, 1, 0)
	title.Position = UDim2.fromOffset(8, 0)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Top
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 16
	title.TextWrapped = true
	title.Parent = list

	local summary = Instance.new("TextLabel")
	summary.Name = "Summary"
	summary.AnchorPoint = Vector2.new(0.5, 0.5)
	summary.Position = UDim2.fromScale(0.5, 0.45)
	summary.Size = UDim2.fromOffset(360, 140)
	summary.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	summary.TextColor3 = Color3.fromRGB(255, 255, 255)
	summary.Font = Enum.Font.GothamBold
	summary.TextSize = 18
	summary.TextWrapped = true
	summary.Visible = false
	summary.Parent = gui

	local function paint()
		local locale = DefenseHud.locale()
		local wood = tonumber(player:GetAttribute("Wood")) or 0
		local built = player:GetAttribute("BuiltOnce") == true
		local shop = player:GetAttribute("OpenedShop") == true
		title.Text = table.concat({
			i18n.t("Tutorial1", locale) .. if wood > 0 then " ✓" else "",
			i18n.t("Tutorial2", locale) .. if built then " ✓" else "",
			i18n.t("Tutorial3", locale) .. if shop then " ✓" else "",
			i18n.t("Tutorial4", locale),
			i18n.t("Sites", locale),
		}, "\n")
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		local phase = if state then state:GetAttribute("Phase") else "build"
		list.Visible = phase == "build" or phase == "break"
		if phase == "lost" or phase == "clear" then
			summary.Visible = true
			local coins = tonumber(player:GetAttribute("Coins")) or 0
			local banner = if state then state:GetAttribute("Banner") else ""
			local cause = if banner == "TrophyLost" then "TrophyLost" elseif phase == "clear" then "Safe" else "Lost"
			summary.Text = i18n.t("Summary", locale)
				.. "\n"
				.. i18n.t(cause, locale)
				.. "\nR$ "
				.. tostring(coins)
				.. "\n"
				.. i18n.t("TipCard", locale)
		else
			summary.Visible = false
		end
	end

	player.AttributeChanged:Connect(function(name)
		if name == "Finished" and player:GetAttribute("Finished") == true then
			local grade = Lighting:FindFirstChild("SchoolGrade")
			if grade and grade:IsA("ColorCorrectionEffect") then
				grade.Saturation = -1
				task.delay(1.2, function()
					if grade.Parent then
						grade.Saturation = -0.04
					end
				end)
			end
		end
		paint()
	end)

	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 30)
		if state then
			state.AttributeChanged:Connect(function(name)
				if name == "Phase" or name == "Banner" then
					local phase = state:GetAttribute("Phase")
					if phase == "wave" then
						cue("rbxasset://sounds/electronicpingshort.wav", 0.35)
					end
					paint()
				end
			end)
		end
		paint()
	end)

	local function watchZombie(inst: Instance)
		if not inst:IsA("Model") then
			return
		end
		local last = inst:GetAttribute("Health")
		inst:GetAttributeChangedSignal("Health"):Connect(function()
			local health = inst:GetAttribute("Health")
			if typeof(health) ~= "number" or typeof(last) ~= "number" or health >= last then
				last = health
				return
			end
			last = health
			local highlight = inst:FindFirstChild("HitFlash")
			if not highlight then
				local created = Instance.new("Highlight")
				created.Name = "HitFlash"
				created.FillColor = Color3.fromRGB(255, 255, 255)
				created.FillTransparency = 0.2
				created.OutlineTransparency = 1
				created.Parent = inst
				highlight = created
			end
			if highlight:IsA("Highlight") then
				highlight.Enabled = true
				task.delay(0.08, function()
					if highlight.Parent and highlight:IsA("Highlight") then
						highlight.Enabled = false
					end
				end)
			end
			cue("rbxasset://sounds/hit.wav", 0.45)
		end)
	end
	for _, inst in CollectionService:GetTagged(Names.Tags.Zombie) do
		watchZombie(inst)
	end
	CollectionService:GetInstanceAddedSignal(Names.Tags.Zombie):Connect(watchZombie)

	local row = Instance.new("Frame")
	row.Name = "NightChoices"
	row.AnchorPoint = Vector2.new(0, 1)
	row.Position = UDim2.fromScale(0.02, 0.96)
	row.Size = UDim2.fromOffset(420, 36)
	row.BackgroundTransparency = 1
	row.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 6)
	layout.Parent = row
	local choices = {
		{ "Builder", "RoleBuilder", "role" },
		{ "Medic", "RoleMedic", "role" },
		{ "Shooter", "RoleShooter", "role" },
		{ "Knife", "KnifeNight", "challenge" },
		{ "hat", "BearHat", "hat" },
	}
	for _, item in choices do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(78, 32)
		btn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Text = i18n.t(item[2], DefenseHud.locale())
		btn.Parent = row
		btn.Activated:Connect(function()
			cue("rbxasset://sounds/switch.wav", 0.3)
			fire(item[3], item[1])
		end)
	end

	local photo = Instance.new("TextButton")
	photo.Size = UDim2.fromOffset(64, 32)
	photo.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
	photo.TextColor3 = Color3.fromRGB(255, 255, 255)
	photo.Font = Enum.Font.GothamBold
	photo.TextSize = 12
	photo.Text = "Foto"
	photo.Parent = row
	photo.Activated:Connect(function()
		gui.Enabled = not gui.Enabled
		if not gui.Enabled then
			task.delay(4, function()
				gui.Enabled = true
			end)
		end
	end)
end

return GameFeel
