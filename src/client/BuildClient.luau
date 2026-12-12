--!strict
--[[
	Local ghost, server-checked placement. Touch and mouse both tap a button or the ground.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DefenseHud = require(script.Parent.DefenseHud)
local MenuGate = require(script.Parent.MenuGate)

local BuildClient = {}

local player = Players.LocalPlayer
local building = false
local piece = "Wall"
local ghost: Part? = nil

local function remote(): RemoteEvent?
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local ev = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if ev and ev:IsA("RemoteEvent") then
		return ev
	end
	return nil
end

local function ensureGhost(): Part
	if ghost and ghost.Parent then
		return ghost
	end
	local part = Instance.new("Part")
	part.Name = "BuildGhost"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 0.55
	part.Color = Color3.fromRGB(245, 245, 245)
	part.Parent = Workspace
	ghost = part
	return part
end

local function hideGhost()
	if ghost then
		ghost.Parent = nil
	end
end

local function rayFrom(screen: Vector2): Ray?
	local cam = Workspace.CurrentCamera
	if not cam then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	return cam:ViewportPointToRay(screen.X - inset.X, screen.Y - inset.Y)
end

local function aimScreen(): Vector2
	local cam = Workspace.CurrentCamera
	if UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then
		local size = if cam then cam.ViewportSize else Vector2.new(800, 450)
		local inset = GuiService:GetGuiInset()
		return Vector2.new(size.X / 2 + inset.X, size.Y / 2 + inset.Y)
	end
	return UserInputService:GetMouseLocation()
end

local function placeAt(screen: Vector2)
	local ray = rayFrom(screen)
	if not ray then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = {}
	if player.Character then
		table.insert(exclude, player.Character)
	end
	if ghost then
		table.insert(exclude, ghost)
	end
	params.FilterDescendantsInstances = exclude
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
	if not hit then
		return
	end
	local spec = Balance.Pieces[piece]
	local preview = ensureGhost()
	preview.Size = spec.size
	preview.CFrame = CFrame.new(hit.Position + Vector3.new(0, spec.size.Y / 2, 0))
	local ev = remote()
	if ev then
		ev:FireServer("place", piece, hit.Position)
	end
end

function BuildClient.mount(gui: ScreenGui)
	local bar = Instance.new("Frame")
	bar.Name = "BuildBar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.fromScale(0.5, 0.96)
	bar.Size = UDim2.fromScale(0.5, 0.08)
	bar.BackgroundTransparency = 1
	bar.Visible = false
	bar.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0.02, 0)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = bar
	for _, id in { "Block", "Fence", "Barricade", "Wall" } do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromScale(0.22, 1)
		btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		btn.TextColor3 = Color3.fromRGB(245, 245, 245)
		btn.Font = Enum.Font.GothamBold
		btn.TextScaled = true
		btn.AutoLocalize = false
		btn.Text = i18n.t(id, DefenseHud.locale())
		btn.Parent = bar
		btn.MouseButton1Click:Connect(function()
			piece = id
			btn.Text = i18n.t(id, DefenseHud.locale())
		end)
	end

	local function setBuilding(value: boolean)
		building = value
		bar.Visible = value
		DefenseHud.setBuildLabel(value)
		if not value then
			hideGhost()
		end
		local index = 0
		for _, child in bar:GetChildren() do
			if child:IsA("TextButton") then
				index += 1
				local id = ({ "Block", "Fence", "Barricade", "Wall" })[index]
				if id then
					child.Name = id
					child.Text = i18n.t(id, DefenseHud.locale())
				end
			end
		end
	end

	DefenseHud.on("build", function()
		if MenuGate.isOpen() then
			return
		end
		setBuilding(not building)
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if not building or processed or MenuGate.isOpen() or GuiService.MenuIsOpen then
			return
		end
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			local screen = if input.UserInputType == Enum.UserInputType.Touch
				then Vector2.new(input.Position.X, input.Position.Y)
				else aimScreen()
			placeAt(screen)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not building or MenuGate.isOpen() then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local ray = rayFrom(aimScreen())
		if not ray then
			return
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local exclude = {}
		if player.Character then
			table.insert(exclude, player.Character)
		end
		if ghost then
			table.insert(exclude, ghost)
		end
		params.FilterDescendantsInstances = exclude
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
		if not hit then
			return
		end
		local spec = Balance.Pieces[piece]
		local preview = ensureGhost()
		preview.Size = spec.size
		preview.CFrame = CFrame.new(hit.Position + Vector3.new(0, spec.size.Y / 2, 0))
	end)
end

return BuildClient
