--!strict
--[[
	Teleport buttons at the top of the screen: to the school and to the gun shop.
	The server moves the character; these only ask.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local DefenseHud = require(script.Parent.DefenseHud)
local LocaleController = require(script.Parent.LocaleController)

local TeleportBar = {}

local TARGETS = {
	{ id = "school", key = "TeleportSchool" },
	{ id = "gunshop", key = "TeleportGunShop" },
	{ id = "yard", key = "TeleportYard", night = "yard" },
	{ id = "church", key = "TeleportChurch", night = "church" },
}

function TeleportBar.mount(gui: ScreenGui)
	local bar = Instance.new("Frame")
	bar.Name = "TeleportBar"
	bar.AnchorPoint = Vector2.new(0, 0.5)
	bar.Position = UDim2.fromScale(0.02, 0.42)
	bar.Size = UDim2.fromScale(0.18, 0.36)
	local barMin = Instance.new("UISizeConstraint")
	barMin.MinSize = Vector2.new(220, 40)
	barMin.Parent = bar
	bar.BackgroundTransparency = 1
	bar.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.03, 0)
	layout.Parent = bar
	local buttons: { [string]: TextButton } = {}
	for index, target in TARGETS do
		local btn = Instance.new("TextButton")
		btn.Name = target.id
		btn.LayoutOrder = index
		btn.Size = UDim2.fromScale(1, 0.22)
		btn.BackgroundColor3 = Color3.fromRGB(30, 60, 140)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextScaled = true
		btn.AutoLocalize = false
		btn.Parent = bar
		local cap = Instance.new("UITextSizeConstraint")
		cap.MinTextSize = 14
		cap.MaxTextSize = 24
		cap.Parent = btn
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = btn
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.12, 0)
		pad.PaddingBottom = UDim.new(0.12, 0)
		pad.Parent = btn
		btn.Activated:Connect(function()
			local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
			local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
			if remote and remote:IsA("RemoteEvent") then
				if target.night then
					remote:FireServer("night", target.night)
				else
					remote:FireServer("teleport", target.id)
				end
			end
		end)
		buttons[target.id] = btn
	end
	local function paint()
		local locale = DefenseHud.locale()
		for _, target in TARGETS do
			local btn = buttons[target.id]
			if btn then
				btn.Text = i18n.t(target.key, locale)
			end
		end
	end
	paint()
	LocaleController.onChanged(function()
		paint()
	end)
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 30)
		if not state then
			return
		end
		local function sync()
			local phase = state:GetAttribute("Phase")
			-- The school/gun-shop teleports do not exist in the campaign.
			bar.Visible = phase ~= "wave" and state:GetAttribute("Mode") ~= "campanha"
			local open = state:GetAttribute("SchoolHeld") == true and phase == "clear"
			local yard = buttons.yard
			local church = buttons.church
			if yard then
				yard.Visible = open
			end
			if church then
				church.Visible = open
			end
		end
		state.AttributeChanged:Connect(sync)
		sync()
	end)
end

return TeleportBar
