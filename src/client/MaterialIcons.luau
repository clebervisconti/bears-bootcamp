--!strict
--[[
	Little 3D pictures of each material (wood, stone, metal, trap), drawn in a
	ViewportFrame so they match the pieces built in the world. Also the big
	pop-up a player sees when a chest gives them something.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local MaterialIcons = {}

type Look = { color: Color3, material: Enum.Material }

local LOOKS: { [string]: Look } = {
	Wood = { color = Color3.fromRGB(160, 110, 60), material = Enum.Material.WoodPlanks },
	Stone = { color = Color3.fromRGB(140, 140, 146), material = Enum.Material.Slate },
	Metal = { color = Color3.fromRGB(170, 178, 190), material = Enum.Material.DiamondPlate },
	Trap = { color = Color3.fromRGB(90, 92, 98), material = Enum.Material.Metal },
}

local function block(parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?)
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
		block(world, Vector3.new(4, 1.2, 1.2), CFrame.new(0, -0.5, -0.65), look.color, Enum.Material.Wood, Enum.PartType.Cylinder)
		block(world, Vector3.new(4, 1.2, 1.2), CFrame.new(0, -0.5, 0.65), look.color, Enum.Material.Wood, Enum.PartType.Cylinder)
		block(world, Vector3.new(4, 1.2, 1.2), CFrame.new(0, 0.55, 0), Color3.fromRGB(140, 92, 50), Enum.Material.Wood, Enum.PartType.Cylinder)
	elseif id == "Stone" then
		block(world, Vector3.new(2.4, 1.8, 2.2), CFrame.Angles(0.2, 0.5, 0.1), look.color, look.material)
		block(world, Vector3.new(1.4, 1.2, 1.3), CFrame.new(1.2, -0.4, 0.8) * CFrame.Angles(0.4, 0.2, 0.3), Color3.fromRGB(115, 115, 122), look.material)
	elseif id == "Metal" then
		block(world, Vector3.new(3, 0.6, 1.6), CFrame.new(0, -0.5, 0), look.color, look.material)
		block(world, Vector3.new(3, 0.6, 1.6), CFrame.new(0.3, 0.15, 0.1) * CFrame.Angles(0, 0.25, 0), Color3.fromRGB(150, 158, 170), look.material)
		block(world, Vector3.new(3, 0.6, 1.6), CFrame.new(-0.2, 0.8, -0.1) * CFrame.Angles(0, -0.2, 0), look.color, look.material)
	else
		-- A round trap with steel teeth.
		block(world, Vector3.new(0.3, 3.2, 3.2), CFrame.Angles(0, 0, math.pi / 2), look.color, look.material, Enum.PartType.Cylinder)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			block(world, Vector3.new(0.25, 0.6, 0.25), CFrame.new(math.cos(a) * 1.3, 0.4, math.sin(a) * 1.3), Color3.fromRGB(210, 210, 220), Enum.Material.Metal)
		end
		block(world, Vector3.new(0.35, 0.9, 0.9), CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(200, 40, 40), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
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

-- Big centered card: the material's picture and "+5 Madeira".
function MaterialIcons.popup(id: string, text: string)
	local player = Players.LocalPlayer
	if popupGui then
		popupGui:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "ChestPopup"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	popupGui = gui
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	-- Low and small, out of the crosshair (QA).
	card.Position = UDim2.fromScale(0.5, 0.7)
	card.Size = UDim2.fromScale(0.14, 0.16)
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.2
	aspect.Parent = card
	card.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	card.BackgroundTransparency = 0.15
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.08, 0)
	corner.Parent = card
	local icon = MaterialIcons.make(id)
	icon.AnchorPoint = Vector2.new(0.5, 0)
	icon.Position = UDim2.fromScale(0.5, 0.05)
	icon.Size = UDim2.fromScale(0.9, 0.68)
	icon.Parent = card
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.fromScale(0.5, 0.95)
	label.Size = UDim2.fromScale(0.9, 0.22)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 230, 160)
	label.AutoLocalize = false
	label.Text = text
	label.Parent = card
	local scale = Instance.new("UIScale")
	scale.Scale = 0.6
	scale.Parent = card
	gui.Parent = player:WaitForChild("PlayerGui")
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(2.2, function()
		if popupGui == gui then
			gui:Destroy()
			popupGui = nil
		end
	end)
end

return MaterialIcons
