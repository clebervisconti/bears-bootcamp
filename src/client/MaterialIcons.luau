--!strict
--[[
	Little 3D pictures of each material (wood, stone, metal, trap), drawn in a
	ViewportFrame so they match the pieces built in the world. Also the big
	pop-up a player sees when a chest gives them something.
]]

local Players = game:GetService("Players")
local TextService = game:GetService("TextService")

local MaterialIcons = {}

type Look = { color: Color3, material: Enum.Material }

local LOOKS: { [string]: Look } = {
	Wood = { color = Color3.fromRGB(160, 110, 60), material = Enum.Material.WoodPlanks },
	Stone = { color = Color3.fromRGB(140, 140, 146), material = Enum.Material.Slate },
	Metal = { color = Color3.fromRGB(170, 178, 190), material = Enum.Material.DiamondPlate },
	Trap = { color = Color3.fromRGB(90, 92, 98), material = Enum.Material.Metal },
}

local function block(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function scene(world: WorldModel, id: string)
	local look = LOOKS[id] or LOOKS.Wood
	if id == "Wood" then
		-- Three logs in a pile.
		block(
			world,
			Vector3.new(4, 1.2, 1.2),
			CFrame.new(0, -0.5, -0.65),
			look.color,
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		)
		block(
			world,
			Vector3.new(4, 1.2, 1.2),
			CFrame.new(0, -0.5, 0.65),
			look.color,
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		)
		block(
			world,
			Vector3.new(4, 1.2, 1.2),
			CFrame.new(0, 0.55, 0),
			Color3.fromRGB(140, 92, 50),
			Enum.Material.Wood,
			Enum.PartType.Cylinder
		)
	elseif id == "Stone" then
		block(
			world,
			Vector3.new(2.4, 1.8, 2.2),
			CFrame.Angles(0.2, 0.5, 0.1),
			look.color,
			look.material
		)
		block(
			world,
			Vector3.new(1.4, 1.2, 1.3),
			CFrame.new(1.2, -0.4, 0.8) * CFrame.Angles(0.4, 0.2, 0.3),
			Color3.fromRGB(115, 115, 122),
			look.material
		)
	elseif id == "Metal" then
		block(world, Vector3.new(3, 0.6, 1.6), CFrame.new(0, -0.5, 0), look.color, look.material)
		block(
			world,
			Vector3.new(3, 0.6, 1.6),
			CFrame.new(0.3, 0.15, 0.1) * CFrame.Angles(0, 0.25, 0),
			Color3.fromRGB(150, 158, 170),
			look.material
		)
		block(
			world,
			Vector3.new(3, 0.6, 1.6),
			CFrame.new(-0.2, 0.8, -0.1) * CFrame.Angles(0, -0.2, 0),
			look.color,
			look.material
		)
	else
		-- A round trap with steel teeth.
		block(
			world,
			Vector3.new(0.3, 3.2, 3.2),
			CFrame.Angles(0, 0, math.pi / 2),
			look.color,
			look.material,
			Enum.PartType.Cylinder
		)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			block(
				world,
				Vector3.new(0.25, 0.6, 0.25),
				CFrame.new(math.cos(a) * 1.3, 0.4, math.sin(a) * 1.3),
				Color3.fromRGB(210, 210, 220),
				Enum.Material.Metal
			)
		end
		block(
			world,
			Vector3.new(0.35, 0.9, 0.9),
			CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(200, 40, 40),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
	end
end

-- A square picture of the material, sized by the caller.
function MaterialIcons.make(id: string): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = id .. "Icon"
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(170, 170, 170)
	frame.LightColor = Color3.fromRGB(255, 255, 255)
	frame.LightDirection = Vector3.new(-1, -2, -1)
	local world = Instance.new("WorldModel")
	world.Parent = frame
	scene(world, id)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.CFrame = CFrame.lookAt(Vector3.new(4.5, 4, 6), Vector3.zero)
	camera.Parent = frame
	frame.CurrentCamera = camera
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.Parent = frame
	return frame
end

local popupGui: ScreenGui? = nil

-- Compact edge toast: the material's picture and "+5 madeira".
-- Never a center card. Top-right, under the wave pill and left of the rail,
-- or bottom-left when that corner would reach the center.
function MaterialIcons.popup(id: string, text: string)
	local player = Players.LocalPlayer
	if popupGui then
		popupGui:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "ChestPopup"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 25
	gui.IgnoreGuiInset = false
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	popupGui = gui

	local textSize = 15
	local measured =
		TextService:GetTextSize(text, textSize, Enum.Font.GothamBold, Vector2.new(168, 40))
	local textW = math.clamp(math.ceil(measured.X) + 8, 72, 176)
	local cardW = 8 + 32 + 8 + textW + 10
	local cardH = 44

	local card = Instance.new("Frame")
	card.Name = "Toast"
	card.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	card.BackgroundTransparency = 0.08
	card.BorderSizePixel = 0
	card.Size = UDim2.fromOffset(cardW, cardH)
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = card
	local icon = MaterialIcons.make(id)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.fromOffset(6, 22)
	icon.Size = UDim2.fromOffset(32, 32)
	icon.Parent = card
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(44, 2)
	label.Size = UDim2.new(1, -52, 1, -4)
	label.Font = Enum.Font.GothamBold
	label.TextSize = textSize
	label.TextScaled = false
	label.TextWrapped = false
	label.TextTruncate = Enum.TextTruncate.None
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.TextColor3 = Color3.fromRGB(255, 230, 160)
	label.AutoLocalize = false
	label.Text = text
	label.Parent = card

	local function place()
		local w = gui.AbsoluteSize.X
		local h = gui.AbsoluteSize.Y
		if w < 50 or h < 50 then
			return
		end
		local railW = if w >= 480 then 92 else 76
		local right = w - 8 - railW - 8
		local top = 40
		if right - cardW >= w * 0.62 then
			card.AnchorPoint = Vector2.new(1, 0)
			card.Position = UDim2.fromOffset(right, top)
		else
			card.AnchorPoint = Vector2.new(0, 1)
			card.Position = UDim2.fromOffset(8, h - 120)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	gui.Parent = player:WaitForChild("PlayerGui")
	place()
	task.defer(place)
	task.delay(2.2, function()
		if popupGui == gui then
			gui:Destroy()
			popupGui = nil
		end
	end)
end

return MaterialIcons
