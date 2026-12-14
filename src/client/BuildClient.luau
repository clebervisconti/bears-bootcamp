--!strict
--[[
	Local ghost, server-checked placement. Mouse and touch tap the ground; a
	gamepad places at the middle of the screen (L2). The ghost turns red where the
	server would refuse the piece. R / B / the rotate button turn the piece.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DefenseHud = require(script.Parent.DefenseHud)
local MenuGate = require(script.Parent.MenuGate)

local BuildClient = {}

local REACH = 24
-- Cheapest material first: wood, then stone, then metal, then the trap (QA B3).
local ORDER = { WoodDoor = 1, Stairs = 2, StoneWall = 3, MetalDoor = 4, Trap = 5 }
local VALID = Color3.fromRGB(245, 245, 245)
local INVALID = Color3.fromRGB(230, 40, 50)

local player = Players.LocalPlayer
local building = false
local piece = "StoneWall"
local turn: number? = nil
local ghost: Part? = nil
local listeners: { (boolean) -> () } = {}
local paintButtons: () -> () = function() end
local setBuildingFn: (boolean) -> () = function() end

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
	part.CanTouch = false
	part.Transparency = 0.55
	part.Color = VALID
	part.Parent = Workspace
	ghost = part
	return part
end

local function hideGhost()
	if ghost then
		ghost.Parent = nil
	end
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function autoYaw(base: Vector3): number
	local root = rootPart()
	if root then
		local toward = Vector3.new(root.Position.X - base.X, 0, root.Position.Z - base.Z)
		if toward.Magnitude > 0.1 then
			return math.round(math.atan2(-toward.X, -toward.Z) / (math.pi / 2)) % 4
		end
	end
	return 0
end

-- Same snapping as the server.
local function ghostCFrame(hitPos: Vector3, size: Vector3): CFrame
	local base = Vector3.new(math.round(hitPos.X / 4) * 4, hitPos.Y, math.round(hitPos.Z / 4) * 4)
	local quarter = turn or autoYaw(base)
	return CFrame.new(base + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, quarter * (math.pi / 2), 0)
end

local function haveMaterial(): boolean
	if piece == "Trap" then
		return (player:GetAttribute("Trap") or 0) >= 1 or (player:GetAttribute("Metal") or 0) >= Balance.TrapMetalCost
	end
	local spec = (Balance.Pieces :: any)[piece]
	return (player:GetAttribute(spec.material) or 0) >= spec.cost
end

-- A rough copy of the server's checks, only to colour the ghost.
local function valid(hitPos: Vector3, cf: CFrame, size: Vector3): boolean
	local root = rootPart()
	if not root or (root.Position - hitPos).Magnitude > REACH or not haveMaterial() then
		return false
	end
	local spec = (Balance.Pieces :: any)[piece]
	if spec.trap then
		return true
	end
	local bodies = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(bodies, other.Character)
		end
	end
	local only = OverlapParams.new()
	only.FilterType = Enum.RaycastFilterType.Include
	only.FilterDescendantsInstances = bodies
	if #Workspace:GetPartBoundsInBox(cf, size + Vector3.new(0.5, 0, 0.5), only) > 0 then
		return false
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = bodies
	local shrink = Vector3.new(size.X * 0.75, size.Y * 0.6, size.Z * 0.75)
	for _, hit in Workspace:GetPartBoundsInBox(cf + Vector3.new(0, size.Y * 0.1, 0), shrink, params) do
		if hit.CanCollide and hit.Transparency < 1 and not string.find(hit.Name, "Head") and hit ~= ghost then
			return false
		end
	end
	return true
end

local function pieceLabel(id: string): string
	local spec = (Balance.Pieces :: any)[id]
	local locale = DefenseHud.locale()
	if id == "Trap" then
		-- One trap in hand, or metal to make one.
		return string.format("%s\n%d %s", i18n.t(id, locale), Balance.TrapMetalCost, i18n.t("Metal", locale))
	end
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

local function groundAt(screen: Vector2): RaycastResult?
	local ray = rayFrom(screen)
	if not ray then
		return nil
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
	return Workspace:Raycast(ray.Origin, ray.Direction * 200, params)
end

local function preview(screen: Vector2): RaycastResult?
	local hit = groundAt(screen)
	if not hit then
		hideGhost()
		return nil
	end
	local spec = (Balance.Pieces :: any)[piece]
	local part = ensureGhost()
	part.Size = spec.size
	part.CFrame = ghostCFrame(hit.Position, spec.size)
	part.Color = if valid(hit.Position, part.CFrame, spec.size) then VALID else INVALID
	return hit
end

local function placeAt(screen: Vector2)
	local hit = preview(screen)
	if not hit then
		return
	end
	local ev = remote()
	if ev then
		ev:FireServer("place", piece, hit.Position, turn)
	end
end

function BuildClient.isBuilding(): boolean
	return building
end

function BuildClient.onChanged(fn: (boolean) -> ())
	table.insert(listeners, fn)
end

function BuildClient.toggle()
	if MenuGate.isOpen() then
		return
	end
	setBuildingFn(not building)
end

-- Gamepad L2: place at the middle of the screen.
function BuildClient.placeCenter()
	if building and not MenuGate.isOpen() then
		placeAt(aimScreen())
	end
end

-- A quarter turn each press. The first press starts from the automatic facing.
function BuildClient.rotate()
	if not building then
		return
	end
	if turn == nil then
		local part = ghost
		local base = if part then part.Position else Vector3.zero
		turn = autoYaw(base)
	end
	turn = ((turn :: number) + 1) % 4
	preview(aimScreen())
end

function BuildClient.cycle(step: number)
	if not building then
		return
	end
	local list = table.clone(Balance.PieceOrder)
	table.sort(list, function(a, b)
		return (ORDER[a] or 9) < (ORDER[b] or 9)
	end)
	local index = table.find(list, piece) or 1
	piece = list[((index - 1 + step) % #list) + 1]
	paintButtons()
	preview(aimScreen())
end

function BuildClient.mount(gui: ScreenGui)
	-- Higher and narrower than before so it clears the thumbstick and jump button (QA B3).
	local bar = Instance.new("Frame")
	bar.Name = "BuildBar"
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.fromScale(0.5, 0.8)
	bar.Size = UDim2.fromScale(0.56, 0.12)
	bar.BackgroundTransparency = 1
	bar.Visible = false
	bar.Parent = gui
	local barMin = Instance.new("UISizeConstraint")
	barMin.MinSize = Vector2.new(0, 44)
	barMin.Parent = bar
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0.015, 0)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar
	local buttons: { [string]: TextButton } = {}
	local function paint()
		for id, btn in buttons do
			btn.Text = pieceLabel(id)
			btn.BackgroundColor3 = if id == piece
				then Color3.fromRGB(196, 30, 58)
				else Color3.fromRGB(24, 24, 28)
		end
	end
	paintButtons = paint
	for _, id in Balance.PieceOrder do
		local btn = Instance.new("TextButton")
		btn.Name = id
		btn.LayoutOrder = ORDER[id] or 9
		btn.Size = UDim2.fromScale(0.185, 1)
		btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		btn.TextColor3 = Color3.fromRGB(245, 245, 245)
		btn.Font = Enum.Font.GothamBold
		btn.TextScaled = true
		btn.AutoLocalize = false
		btn.Parent = bar
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = Color3.fromRGB(196, 30, 58)
		stroke.Thickness = 1
		stroke.Parent = btn
		-- One text size for every button (QA).
		local cap = Instance.new("UITextSizeConstraint")
		cap.MinTextSize = 10
		cap.MaxTextSize = 18
		cap.Parent = btn
		buttons[id] = btn
		btn.Activated:Connect(function()
			piece = id
			paint()
		end)
	end
	paint()

	local function setBuilding(value: boolean)
		building = value
		bar.Visible = value
		DefenseHud.setBuildLabel(value)
		if not value then
			hideGhost()
			turn = nil
		end
		paint()
		for _, fn in listeners do
			task.spawn(fn, value)
		end
	end
	setBuildingFn = setBuilding

	DefenseHud.on("build", BuildClient.toggle)
	-- The shop (or any window) closes the build bar so they never overlap (QA).
	MenuGate.onChanged(function(open)
		if open and building then
			setBuilding(false)
		end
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

	-- Keep the ghost under the cursor, or in the middle of the screen for
	-- gamepad and touch, ten times a second.
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		if not building or MenuGate.isOpen() then
			return
		end
		since += dt
		if since < 0.1 then
			return
		end
		since = 0
		preview(aimScreen())
	end)
end

return BuildClient
