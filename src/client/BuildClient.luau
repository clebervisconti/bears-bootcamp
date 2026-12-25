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
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local Placement = require(Shared:WaitForChild("Defense"):WaitForChild("Placement"))
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local DefenseHud = require(script.Parent.DefenseHud)
local MenuGate = require(script.Parent.MenuGate)

local BuildClient = {}

-- Cheapest material first: wood, then stone, then metal, then the trap (QA B3).
local ORDER = { WoodDoor = 1, Stairs = 2, StoneWall = 3, MetalDoor = 4, Trap = 5, BearPost = 6 }
local VALID = Color3.fromRGB(245, 245, 245)
local INVALID = Color3.fromRGB(230, 40, 50)

local player = Players.LocalPlayer
local building = false
local piece = "WoodDoor"
local turn: number? = nil
local ghost: Part? = nil
local ring: Part? = nil
local stain: Part? = nil
local stainRead: TextLabel? = nil
local arrow: Part? = nil
local chosen: Vector3? = nil
local listeners: { (boolean) -> () } = {}
local paintButtons: () -> () = function() end
local setBuildingFn: (boolean) -> () = function(_on: boolean) end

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

local function marker(name: string, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Parent = Workspace
	return part
end

local function ensureRing(): Part
	if ring and ring.Parent then
		return ring
	end
	local part = marker("PlaceRing", VALID)
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.15, 7, 7)
	part.Transparency = 0.25
	ring = part
	return part
end

local function ensureStain(): Part
	if stain and stain.Parent then
		return stain
	end
	local part = marker("PlaceStain", INVALID)
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.12, 5, 5)
	part.Transparency = 0.35
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(140, 28)
	board.StudsOffset = Vector3.new(0, 1.6, 0)
	board.AlwaysOnTop = false
	board.MaxDistance = 80
	board.Parent = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 0.2
	text.BackgroundColor3 = Color3.fromRGB(40, 8, 10)
	text.TextColor3 = Color3.fromRGB(255, 230, 230)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.AutoLocalize = false
	text.Parent = board
	stainRead = text
	stain = part
	return part
end

local function ensureArrow(): Part
	if arrow and arrow.Parent then
		return arrow
	end
	local part = marker("HintArrow", Color3.fromRGB(255, 214, 70))
	part.Size = Vector3.new(1.2, 0.4, 2.2)
	part.Transparency = 0.05
	arrow = part
	return part
end

local function hidePreview()
	if ghost then
		ghost.Parent = nil
	end
	if ring then
		ring.Parent = nil
	end
	if stain then
		stain.Parent = nil
	end
	if arrow then
		arrow.Parent = nil
	end
end

local function hideGhost()
	hidePreview()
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

local function canAfford(id: string): boolean
	if id == "Trap" then
		return (player:GetAttribute("Trap") or 0) >= 1
			or (player:GetAttribute("Metal") or 0) >= Balance.TrapMetalCost
	end
	local spec = (Balance.Pieces :: any)[id]
	if not spec then
		return false
	end
	return (player:GetAttribute(spec.material) or 0) >= spec.cost
end

local function haveMaterial(): boolean
	return canAfford(piece)
end

local function reasonText(reason: string): string
	local locale = DefenseHud.locale()
	if reason == "Door" then
		return i18n.t("Door", locale)
	elseif reason == "Trophy" then
		return i18n.t("Trophy", locale)
	elseif reason == "OnPlayer" then
		return i18n.t("OnPlayerShort", locale)
	elseif reason == "Outside" then
		return i18n.t("Outside", locale)
	elseif reason == "TooFar" then
		return i18n.t("TooFar", locale)
	elseif
		reason == "NoWood"
		or reason == "NoStone"
		or reason == "NoMetal"
		or reason == "NoTrap"
	then
		return i18n.t(reason, locale)
	end
	return i18n.t("ReasonFit", locale)
end

local function ignoreList(): { Instance }
	local list = {}
	if player.Character then
		table.insert(list, player.Character)
	end
	if ghost then
		table.insert(list, ghost)
	end
	if ring then
		table.insert(list, ring)
	end
	if stain then
		table.insert(list, stain)
	end
	if arrow then
		table.insert(list, arrow)
	end
	return list
end

local function flatRing(part: Part, at: CFrame)
	part.CFrame = CFrame.new(at.Position.X, 1.05, at.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
end

local function pieceLabel(id: string): string
	local spec = (Balance.Pieces :: any)[id]
	local locale = DefenseHud.locale()
	if id == "Trap" then
		-- One trap in hand, or metal to make one.
		return string.format(
			"%s\n%d %s",
			i18n.t(id, locale),
			Balance.TrapMetalCost,
			i18n.t("Metal", locale)
		)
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

local function placeStep(): boolean
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	-- Cycle 4 finding 10: the defense build tutorial follows the cursor (or
	-- the screen centre on gamepad) outside build mode. In the campaign rest
	-- rooms are not build pads, so it drew the red "refused cell" disc
	-- (PlaceStain) next to the bear in Descanso0/1/2. The campaign teaches
	-- building through the radio; no cursor preview there.
	if state and state:GetAttribute("Mode") == "campanha" then
		return false
	end
	local phase = if state then state:GetAttribute("Phase") else ""
	if phase ~= "build" and phase ~= "break" then
		return false
	end
	if player:GetAttribute("TutorialDone") == true then
		return false
	end
	local wood = player:GetAttribute("Wood")
	return typeof(wood) == "number" and wood > 0 and player:GetAttribute("BuiltOnce") ~= true
end

local function showLegal(cf: CFrame)
	local spec = (Balance.Pieces :: any)[piece]
	local part = ensureGhost()
	part.Size = spec.size
	part.CFrame = cf
	part.Color = spec.color
	part.Transparency = 0.55
	local band = ensureRing()
	flatRing(band, cf)
	local mark = ensureArrow()
	mark.CFrame = CFrame.new(cf.Position.X, 2.4, cf.Position.Z - 1.2)
	if stain then
		stain.Parent = nil
	end
end

local lastRefusal = ""
local lastRefusalAt = 0

local function showStain(cf: CFrame, reason: string, announce: boolean)
	-- The white ring stays on the legal cell. This stain only marks the refused one.
	local pad = ensureStain()
	flatRing(pad, cf)
	if stainRead then
		stainRead.Text = ""
		stainRead.Visible = false
	end
	-- The word sits on the HUD only after a place attempt. The tutorial preview
	-- follows the cursor, and a look across the doorway is outside the courtyard.
	if not announce then
		return
	end
	local said = reasonText(reason)
	local now = os.clock()
	if said ~= lastRefusal or now - lastRefusalAt > 2.4 then
		lastRefusal = said
		lastRefusalAt = now
		DefenseHud.toast(said)
	end
end

-- White ring, ghost and hint arrow share one legal cell. They hide together.
local function preview(screen: Vector2, announce: boolean?): (RaycastResult?, string)
	local root = rootPart()
	local origin = if root then root.Position else Vector3.zero
	local hit = groundAt(screen)
	local aimedOk = false
	local aimedCf: CFrame? = nil
	local aimedReason = "Blocked"
	if hit and root then
		local where = hit.Position
		if not haveMaterial() then
			aimedReason = if piece == "Trap"
				then "NoMetal"
				else "No" .. ((Balance.Pieces :: any)[piece].material :: string)
			local _, cf = Placement.check(piece, where, origin, turn, ignoreList())
			aimedCf = cf
		else
			aimedReason, aimedCf = Placement.check(piece, where, origin, turn, ignoreList())
			aimedOk = aimedReason == "ok" and aimedCf ~= nil
		end
	end
	local legal = if aimedOk then aimedCf else Placement.suggest(piece, ignoreList())
	local showGuide = building or placeStep()
	if showGuide and legal and haveMaterial() then
		showLegal(legal)
	else
		if ghost then
			ghost.Parent = nil
		end
		if ring then
			ring.Parent = nil
		end
		if arrow then
			arrow.Parent = nil
		end
	end
	if hit and aimedCf and not aimedOk then
		showStain(aimedCf, aimedReason, announce == true)
	elseif stain then
		stain.Parent = nil
	end
	return hit, if aimedOk then "ok" else aimedReason
end

local function placeAt(screen: Vector2)
	local hit, reason = preview(screen, true)
	if not hit or reason ~= "ok" then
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

function BuildClient.close()
	if building and setBuildingFn then
		setBuildingFn(false)
	end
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
	DefenseHud.setPiece(piece)
	paintButtons()
	preview(aimScreen())
end

function BuildClient.mount(gui: ScreenGui)
	-- A slim rail on the right. Closed until Construir is pressed, so the
	-- six pieces never sit across the middle of a fight.
	local bar = Instance.new("ScrollingFrame")
	bar.Name = "BuildBar"
	bar.AnchorPoint = Vector2.new(1, 0)
	bar.Position = UDim2.new(1, -12, 0, 160)
	bar.Size = UDim2.fromOffset(168, 280)
	bar.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
	bar.BackgroundTransparency = 0.08
	bar.BorderSizePixel = 0
	bar.ScrollBarThickness = 4
	bar.AutomaticCanvasSize = Enum.AutomaticSize.Y
	bar.CanvasSize = UDim2.fromOffset(0, 0)
	bar.ScrollingDirection = Enum.ScrollingDirection.Y
	bar.Visible = false
	bar.Active = true
	bar.ZIndex = 7
	bar.Parent = gui
	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 8)
	barCorner.Parent = bar
	local barPad = Instance.new("UIPadding")
	barPad.PaddingTop = UDim.new(0, 6)
	barPad.PaddingBottom = UDim.new(0, 6)
	barPad.PaddingLeft = UDim.new(0, 6)
	barPad.PaddingRight = UDim.new(0, 6)
	barPad.Parent = bar
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar
	local buttons: { [string]: TextButton } = {}
	local function paint()
		for id, btn in buttons do
			btn.Text = pieceLabel(id)
			local affordable = canAfford(id)
			btn.BackgroundColor3 = if id == piece
				then Color3.fromRGB(196, 30, 58)
				else Color3.fromRGB(24, 24, 28)
			btn.TextColor3 = if affordable
				then Color3.fromRGB(255, 255, 255)
				else Color3.fromRGB(150, 150, 156)
			btn.TextTransparency = if affordable then 0 else 0.25
			btn.BackgroundTransparency = if affordable then 0 else 0.35
		end
	end
	paintButtons = paint
	for _, id in Balance.PieceOrder do
		local btn = Instance.new("TextButton")
		btn.Name = id
		btn.LayoutOrder = ORDER[id] or 9
		btn.Size = UDim2.new(1, 0, 0, 58)
		btn.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
		btn.TextColor3 = Color3.fromRGB(245, 245, 245)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 14
		btn.TextScaled = false
		btn.TextWrapped = true
		btn.TextTruncate = Enum.TextTruncate.None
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
			DefenseHud.setPiece(piece)
			paint()
		end)
	end
	paint()
	player.AttributeChanged:Connect(function(attr)
		if attr == "Wood" or attr == "Stone" or attr == "Metal" or attr == "Trap" then
			paintButtons()
		end
	end)

	local function setBuilding(value: boolean)
		building = value
		bar.Visible = value
		DefenseHud.setBuildLabel(value)
		if not value and not placeStep() then
			hideGhost()
			turn = nil
			chosen = nil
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
			-- Touch: first tap chooses the cell, the second tap places it.
			if input.UserInputType == Enum.UserInputType.Touch then
				local hit = groundAt(screen)
				if hit and chosen and (hit.Position - chosen).Magnitude < 4 then
					placeAt(screen)
					chosen = nil
				elseif hit then
					chosen = hit.Position
					preview(screen, true)
				end
			else
				placeAt(screen)
			end
		end
	end)

	-- Keep the ghost under the cursor, or in the middle of the screen for
	-- gamepad and touch, ten times a second.
	local since = 0
	RunService.Heartbeat:Connect(function(dt)
		if MenuGate.isOpen() then
			return
		end
		if not building and not placeStep() then
			-- Hide every preview piece, not only when the ring is up: the
			-- red stain could stay behind on its own (finding 10).
			if
				(ring and ring.Parent)
				or (stain and stain.Parent)
				or (ghost and ghost.Parent)
				or (arrow and arrow.Parent)
			then
				hidePreview()
			end
			return
		end
		since += dt
		if since < 0.1 then
			return
		end
		since = 0
		preview(aimScreen())
	end)
	DefenseHud.setPiece(piece)
end

return BuildClient
