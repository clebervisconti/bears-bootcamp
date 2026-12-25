--!strict
--[[
	Bear choice in the Funções drawer (E8, cycle 4 item 7). Campaign only.
	Five 44 px buttons ("Téo · Construtor", "Lia · Médica (você)",
	"Bento · ocupado") replace the three role buttons, because in the
	campaign the role follows the bear. They work in a rest room (chapter
	Resting); elsewhere they are greyed and the server says why. The server
	checks everything again ("bear <id>").
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bears = require(Shared:WaitForChild("Campaign"):WaitForChild("Bears"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local HudTheme = require(script.Parent.Parent.Hud.HudTheme)
local HudHelpers = require(script.Parent.Parent.Hud.HudHelpers)

local BearPicker = {}

local player = Players.LocalPlayer
local ROLE_BUTTONS = { "RoleBuilder", "RoleMedic", "RoleShooter" }

local function fire(id: string)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer("bear", id)
	end
end

function BearPicker.mount(gui: ScreenGui)
	task.spawn(function()
		local edge = gui:WaitForChild("EdgeDrawer", 30)
		local body = edge and edge:WaitForChild("RoleBody", 30)
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if not body or not state then
			return
		end
		local buttons: { [string]: TextButton } = {}
		for index, bear in Bears.List do
			local btn = Instance.new("TextButton")
			btn.Name = "Urso" .. bear.id
			btn.LayoutOrder = 1 + index -- 2..6, before the perk line
			btn.Size = UDim2.new(1, -8, 0, 44)
			btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = HudTheme.FontTitle
			btn.TextSize = 15
			btn.TextWrapped = true
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.AutoLocalize = false
			btn.ClipsDescendants = true
			btn.Visible = false
			btn.ZIndex = 9
			btn.Parent = body
			HudHelpers.corner(btn, 8)
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 30)
			pad.PaddingRight = UDim.new(0, 8)
			pad.Parent = btn
			-- Colour dot: the bear's fur.
			local dot = Instance.new("Frame")
			dot.Name = "Cor"
			dot.AnchorPoint = Vector2.new(0, 0.5)
			dot.Position = UDim2.new(0, -22, 0.5, 0)
			dot.Size = UDim2.fromOffset(16, 16)
			dot.BackgroundColor3 = Bears.colorOf(bear, "fur")
			dot.ZIndex = 10
			dot.Parent = btn
			HudHelpers.corner(dot, 8)
			local stroke = Instance.new("UIStroke")
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Color = HudTheme.Accent
			stroke.Thickness = 1
			stroke.Parent = btn
			btn.Activated:Connect(function()
				fire(bear.id)
			end)
			buttons[bear.id] = btn
		end

		local function paint()
			local campaign = state:GetAttribute("Mode") == "campanha"
			local resting = state:GetAttribute("ChapterState") == "Resting"
			for _, name in ROLE_BUTTONS do
				local b = body:FindFirstChild(name)
				if b and b:IsA("GuiObject") then
					b.Visible = not campaign
				end
			end
			local header = body:FindFirstChild("HeaderRole")
			if header and header:IsA("TextLabel") then
				header.Text = if campaign then i18n.t("BearHeader", "pt") else "Função"
			end
			local perk = body:FindFirstChild("PerkLine")
			if perk and perk:IsA("GuiObject") then
				perk.LayoutOrder = if campaign then 7 else 6
			end
			local mine = player:GetAttribute("Urso")
			local owners: { [string]: boolean } = {}
			for _, other in Players:GetPlayers() do
				local id = other:GetAttribute("Urso")
				if other ~= player and typeof(id) == "string" then
					owners[id] = true
				end
			end
			for _, bear in Bears.List do
				local btn = buttons[bear.id]
				btn.Visible = campaign
				local role = i18n.t(bear.roleKey, "pt")
				if bear.id == mine then
					btn.Text = i18n.f("BearMine", "pt", bear.name, role)
					btn.BackgroundColor3 = HudTheme.Accent
				elseif owners[bear.id] then
					btn.Text = i18n.f("BearBusy", "pt", bear.name)
					btn.BackgroundColor3 = Color3.fromRGB(40, 40, 44)
				else
					btn.Text = i18n.f("BearButton", "pt", bear.name, role)
					btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
				end
				-- Outside a rest room the choice is shown but greyed.
				btn.TextTransparency = if resting or bear.id == mine then 0 else 0.45
				btn.AutoButtonColor = resting
			end
		end
		state.AttributeChanged:Connect(function(name)
			if name == "Mode" or name == "ChapterState" then
				paint()
			end
		end)
		local function hook(p: Player)
			p:GetAttributeChangedSignal("Urso"):Connect(paint)
		end
		for _, p in Players:GetPlayers() do
			hook(p)
		end
		Players.PlayerAdded:Connect(hook)
		Players.PlayerRemoving:Connect(function()
			task.defer(paint)
		end)
		paint()
	end)
end

return BearPicker
