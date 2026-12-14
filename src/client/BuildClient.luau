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
local piece = "StoneWall"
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

local function ghostCFrame(hitPos: Vector3, size: Vector3): CFrame
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local base = Vector3.new(math.round(hitPos.X / 4) * 4, hitPos.Y, math.round(hitPos.Z / 4) * 4)
	local yaw = 0
	if root and root:IsA("BasePart") then
		local toward = Vector3.new(root.Position.X - base.X, 0, root.Position.Z - base.Z)
		if toward.Magnitude > 0.1 then
			yaw = math.round(math.atan2(-toward.X, -toward.Z) / (math.pi / 2)) * (math.pi / 2)
		end
	end
	return CFrame.new(base + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, yaw, 0)
end

local function pieceLabel(id: string): string
	local spec = (Balance.Pieces :: any)[id]
	local locale = DefenseHud.locale()
	return string.format("%s\n%d %s", i18n.t(id, locale), spec.cost, i18n.t(spec.material, locale))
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
	local spec = (Balance.Pieces :: any)[piece]
	local preview = ensureGhost()
	preview.Size = spec.size
	preview.CFrame = ghostCFrame(hit.Position, spec.size)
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
	bar.Size = UDim2.fromScale(0.72, 0.1)
	bar.BackgroundTransparency = 1
	bar.Visible = false
	bar.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0.02, 0)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = bar
	local stock = Instance.new("TextLabel")
	stock.Name = "Materials"
	stock.AnchorPoint = Vector2.new(0.5, 1)
	stock.Position = UDim2.new(0.5, 0, 0, -6)
	stock.Size = UDim2.fromScale(1, 0.6)
	stock.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	stock.BackgroundTransparency = 0.2
	stock.TextColor3 = Color3.fromRGB(255, 230, 160)
	stock.Font = Enum.Font.GothamBold
	stock.TextScaled = true
	stock.AutoLocalize = false
	stock.Parent = bar
	local buttons: { [string]: TextButton } = {}
	local function paint()
		local locale = DefenseHud.locale()
		stock.Text = string.format(
			"%s %d   %s %d   %s %d   %s %d",
			i18n.t("Wood", locale),
			player:GetAttribute("Wood") or 0,
			i18n.t("Stone", locale),
			player:GetAttribute("Stone") or 0,
			i18n.t("Metal", locale),
			player:GetAttribute("Metal") or 0,
			i18n.t("Trap", locale),
			player:GetAttribute("Trap") or 0
		)
		for id, btn in buttons do
			btn.Text = pieceLabel(id)
			btn.BackgroundColor3 = if id == piece
				then Color3.fromRGB(196, 30, 58)
				else Color3.fromRGB(24, 24, 28)
		end
	end
	for _, id in Balance.PieceOrder do
		local btn = Instance.new("TextButton")
		btn.Name = id
		btn.Size = UDim2.fromScale(0.18, 1)
		btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		btn.TextColor3 = Color3.fromRGB(245, 245, 245)
		btn.Font = Enum.Font.GothamBold
		btn.TextScaled = true
		btn.AutoLocalize = false
		btn.Parent = bar
		buttons[id] = btn
		btn.MouseButton1Click:Connect(function()
			piece = id
			paint()
		end)
	end
	player.AttributeChanged:Connect(function(name)
		if name == "Wood" or name == "Stone" or name == "Metal" or name == "Trap" then
			paint()
		end
	end)
	paint()

	local function setBuilding(value: boolean)
		building = value
		bar.Visible = value
		DefenseHud.setBuildLabel(value)
		if not value then
			hideGhost()
		end
		paint()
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
		local spec = (Balance.Pieces :: any)[piece]
		local preview = ensureGhost()
		preview.Size = spec.size
		preview.CFrame = ghostCFrame(hit.Position, spec.size)
	end)
end

return BuildClient
