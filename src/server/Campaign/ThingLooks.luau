--!strict
--[[
	Builds Campaign/ThingLook on a main part (cycle 5 item 6): resizes and
	recolours the main part (its bottom stays where it was), welds the
	pieces to it as children (unanchored, massless, no collide/query/touch,
	no shadow) and adds one soft PointLight. Carried things stay whole
	because every piece is welded; moving the main part by CFrame moves all.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ThingLook = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Campaign"):WaitForChild("ThingLook")
)

local ThingLooks = {}

local function material(name: string?): Enum.Material
	if name and name ~= "" then
		local ok, m = pcall(function()
			return (Enum.Material :: any)[name]
		end)
		if ok and m then
			return m
		end
	end
	return Enum.Material.SmoothPlastic
end

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function shapeOf(name: string?): Enum.PartType
	if name == "ball" then
		return Enum.PartType.Ball
	elseif name == "cyl" then
		return Enum.PartType.Cylinder
	end
	return Enum.PartType.Block
end

function ThingLooks.apply(main: BasePart, kind: string): boolean
	local look = ThingLook.get(kind)
	if not look then
		return false
	end
	local b = look.body
	if b.size[1] > 0 then
		local bottom = main.CFrame * CFrame.new(0, -main.Size.Y / 2, 0)
		if main:IsA("Part") then
			main.Shape = shapeOf(b.shape)
		end
		main.Size = Vector3.new(b.size[1], b.size[2], b.size[3])
		main.CFrame = bottom * CFrame.new(0, main.Size.Y / 2, 0)
		main.Color = rgb(b.color)
		main.Material = material(b.material)
	end
	main:SetAttribute("Look", kind)
	for _, spec in look.pieces do
		local p = Instance.new("Part")
		p.Name = spec.name
		p.Shape = shapeOf(spec.shape)
		p.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		local rot = spec.rot or { 0, 0, 0 }
		p.CFrame = main.CFrame
			* CFrame.new(spec.at[1], spec.at[2], spec.at[3])
			* CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
		p.Color = rgb(spec.color)
		p.Material = material(spec.material)
		p.Transparency = spec.transparency or 0
		if spec.transparency then
			p:SetAttribute("BaseTransparency", spec.transparency)
		end
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = main
		weld.Part1 = p
		weld.Parent = p
		p.Parent = main
	end
	if look.light then
		local light = Instance.new("PointLight")
		light.Name = "Brilho"
		light.Color = rgb(look.light.color)
		light.Range = look.light.range
		light.Brightness = look.light.brightness
		light.Shadows = false
		light.Parent = main
	end
	return true
end

return ThingLooks
