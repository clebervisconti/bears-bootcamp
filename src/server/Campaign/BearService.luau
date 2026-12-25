--!strict
--[[
	The five bears in the campaign (E8, cycle 4 item 7). Server-side, so the
	look replicates to everyone.

	- StarterPlayer.LoadCharacterAppearance = false (campaign only, set by
	  init.server before anyone spawns): every body is the same default R15
	  body with no avatar parts, clothes or accessories. Defense keeps avatars.
	- On join a free bear is assigned (player attribute "Urso" = bear id) and
	  the player's Role follows the bear (Bears.List).
	- On every new body (spawn, respawn, revive, retry): body colours, the
	  bear body scale, then the costume parts (Bears.costume) welded on with
	  WeldConstraints. All costume parts are Massless and CanCollide /
	  CanQuery / CanTouch off, CastShadow off; PlayerState keeps every part of
	  the character in the Players collision group, so these join it too.
	  Nothing touches the hands (guns and melee grips), the root part or the
	  Humanoid state.
	- "bear <id>" (DefenseAction, rate-limited) switches bear while the
	  chapter is Resting (in a rest room) and the bear is free.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bears = require(Shared:WaitForChild("Campaign"):WaitForChild("Bears"))
local Toast = require(script.Parent.Parent.Defense.Toast)
local Playtest = require(script.Parent.Playtest)

local BearService = {}

local COSTUME = "TrajeUrso"

local function taken(except: Player?): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, other in Players:GetPlayers() do
		if other ~= except then
			local id = other:GetAttribute("Urso")
			if typeof(id) == "string" then
				out[id] = true
			end
		end
	end
	return out
end

-- Campaign only: same default body for everyone. Must run before spawns.
function BearService.init()
	pcall(function()
		local starter = game:GetService("StarterPlayer")
		starter.LoadCharacterAppearance = false
	end)
end

local function strip(character: Model)
	for _, d in character:GetChildren() do
		if
			d:IsA("Accessory")
			or d:IsA("Clothing")
			or d:IsA("ShirtGraphic")
			or d:IsA("CharacterMesh")
		then
			d:Destroy()
		end
	end
end

local SCALE_NAMES = {
	BodyHeightScale = "height",
	BodyWidthScale = "width",
	BodyDepthScale = "depth",
	HeadScale = "head",
}

-- With LoadCharacterAppearance off the Humanoid has no scale values, so
-- writing to them did nothing (cycle 5 item 1). Create the missing
-- NumberValues (the rig scales from them while AutomaticScalingEnabled is
-- on); if the head did not grow, fall back to a HumanoidDescription built in
-- code (scales + colours only, asset ids 0: no avatar lookup).
local function setScale(character: Model, humanoid: Humanoid, bear: Bears.Bear): number
	local head = character:FindFirstChild("Head") :: BasePart?
	local before = if head then head.Size.Y else 0
	local base = (character:GetAttribute("UrsoCabecaBase") :: number?) or before
	character:SetAttribute("UrsoCabecaBase", base)
	local scale = Bears.Scale :: { [string]: number }
	humanoid.AutomaticScalingEnabled = true
	for name, key in SCALE_NAMES do
		local v = humanoid:FindFirstChild(name)
		if not v then
			local n = Instance.new("NumberValue")
			n.Name = name
			n.Value = 1
			n.Parent = humanoid
			v = n
		end
		if v and v:IsA("NumberValue") and v.Value ~= scale[key] then
			v.Value = scale[key]
		end
	end
	task.wait(0.2)
	local grown = if head and base > 0 then head.Size.Y / base else 1
	if grown < 1 + (scale.head - 1) * 0.5 and character.Parent then
		local ok = pcall(function()
			local desc = Instance.new("HumanoidDescription")
			desc.HeightScale = scale.height
			desc.WidthScale = scale.width
			desc.DepthScale = scale.depth
			desc.HeadScale = scale.head
			desc.BodyTypeScale = 0
			desc.ProportionScale = 0
			local fur = Bears.colorOf(bear, "fur")
			desc.HeadColor = fur
			desc.TorsoColor = fur
			desc.LeftArmColor = fur
			desc.RightArmColor = fur
			desc.LeftLegColor = fur
			desc.RightLegColor = fur
			humanoid:ApplyDescription(desc)
		end)
		if ok and head and base > 0 then
			grown = head.Size.Y / base
		end
	end
	character:SetAttribute("UrsoEscala", math.floor(grown * 100 + 0.5) / 100)
	return grown
end

-- Waits (bounded) until the engine has parented the body to Workspace and
-- the Humanoid and the parts the costume welds to exist. CharacterAdded
-- fires before that (same cause as cycle 2 defect 1).
local function waitBody(player: Player, character: Model, timeout: number): Humanoid?
	local t0 = os.clock()
	while os.clock() - t0 < timeout do
		if player.Character ~= character or not player.Parent then
			return nil
		end
		if character:IsDescendantOf(Workspace) then
			local names = {}
			for _, c in character:GetChildren() do
				names[c.Name] = true
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and #Bears.missingParts(names) == 0 then
				return humanoid
			end
		end
		task.wait(0.1)
	end
	return nil
end

local function paintBody(character: Model, bear: Bears.Bear)
	local colors = character:FindFirstChildOfClass("BodyColors")
	if not colors then
		colors = Instance.new("BodyColors")
		colors.Parent = character
	end
	local c = colors :: BodyColors
	local fur = Bears.colorOf(bear, "fur")
	c.HeadColor3 = fur
	c.TorsoColor3 = fur
	c.LeftArmColor3 = fur
	c.RightArmColor3 = fur
	c.LeftLegColor3 = fur
	c.RightLegColor3 = fur
end

local function makePart(spec: Bears.PartSpec, target: BasePart, bear: Bears.Bear): BasePart
	local sz = target.Size
	local size = Vector3.new(sz.X * spec.size[1], sz.Y * spec.size[2], sz.Z * spec.size[3])
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = false
	part.Massless = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Bears.colorOf(bear, spec.color)
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local rot = CFrame.identity
	if spec.kind == "ellipsoid" then
		part.Size = size
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	elseif spec.kind == "cylV" then
		-- A cylinder's axis is X: stand it up (length = the Y fraction).
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(size.Y, math.max(size.X, size.Z), math.max(size.X, size.Z))
		rot = CFrame.Angles(0, 0, math.rad(90))
	elseif spec.kind == "cylX" then
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(size.X, math.max(size.Y, size.Z), math.max(size.Y, size.Z))
	else
		part.Size = size
	end
	if spec.rotX then
		rot = rot * CFrame.Angles(math.rad(spec.rotX), 0, 0)
	end
	part.CFrame = target.CFrame
		* CFrame.new(sz.X * spec.offset[1], sz.Y * spec.offset[2], sz.Z * spec.offset[3])
		* rot
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = target
	weld.Part1 = part
	weld.Parent = part
	return part
end

local function build(character: Model, bear: Bears.Bear): number
	local old = character:FindFirstChild(COSTUME)
	if old then
		old:SetAttribute("Trocando", true)
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = COSTUME
	local count = 0
	for _, spec in Bears.costume(bear) do
		local target = character:FindFirstChild(spec.target)
		if target and target:IsA("BasePart") then
			makePart(spec, target, bear).Parent = folder
			count += 1
		end
	end
	folder:SetAttribute("Urso", bear.id)
	folder:SetAttribute("Pecas", count)
	folder.Parent = character
	character:SetAttribute("Urso", bear.id)
	return count
end

-- Builds (or rebuilds) the costume on this body once it is really in the
-- world. Retries while parts are missing. Returns the part count.
local dressing: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

function BearService.dress(player: Player, character: Model): number
	local ticket = (dressing[character] or 0) + 1
	dressing[character] = ticket
	local count = 0
	for _ = 1, 3 do
		local humanoid = waitBody(player, character, 10)
		if not humanoid or dressing[character] ~= ticket then
			return count
		end
		local bear = Bears.get(player:GetAttribute("Urso"))
		if not bear then
			return 0
		end
		strip(character)
		paintBody(character, bear)
		setScale(character, humanoid, bear)
		if player.Character ~= character or dressing[character] ~= ticket then
			return count
		end
		count = build(character, bear)
		if count >= #Bears.costume(bear) then
			return count
		end
		task.wait(0.5)
	end
	return count
end

-- Character hook (PlayerState.bindCharacter chain). Also strips anything an
-- avatar might still add later.
function BearService.onCharacter(player: Player, character: Model)
	character.ChildAdded:Connect(function(child)
		if
			child:IsA("Accessory")
			or child:IsA("Clothing")
			or child:IsA("ShirtGraphic")
			or child:IsA("CharacterMesh")
		then
			task.defer(function()
				if child.Parent then
					child:Destroy()
				end
			end)
		end
	end)
	-- Dress again if the costume folder disappears while this body is alive.
	character.ChildRemoved:Connect(function(child)
		if child.Name == COSTUME and not child:GetAttribute("Trocando") then
			task.defer(function()
				if player.Character == character and character.Parent then
					local h = character:FindFirstChildOfClass("Humanoid")
					if h and h.Health > 0 and not character:FindFirstChild(COSTUME) then
						BearService.dress(player, character)
					end
				end
			end)
		end
	end)
	task.spawn(function()
		local count = BearService.dress(player, character)
		if Playtest.active() then
			BearService.check(player, character, count)
		end
	end)
end

-- Studio harness line: bear_costume_<name> PASS/FAIL.
function BearService.check(player: Player, character: Model, count: number)
	local bear = Bears.get(player:GetAttribute("Urso"))
	local name = if bear then bear.id else "?"
	local problems = {}
	if not bear then
		table.insert(problems, "sem urso")
	end
	local folder = character:FindFirstChild(COSTUME)
	local want = if bear then #Bears.costume(bear) else 0
	if not folder or count ~= want then
		table.insert(problems, string.format("pecas %d de %d", count, want))
	end
	if folder then
		for _, p in folder:GetDescendants() do
			if p:IsA("BasePart") then
				if p.CanCollide or p.CanQuery or p.CanTouch or not p.Massless or p.Anchored then
					table.insert(problems, p.Name .. " colide/consulta/toca/massa")
				end
				if p.CollisionGroup ~= "Players" then
					table.insert(problems, p.Name .. " grupo " .. p.CollisionGroup)
				end
			end
		end
	end
	local grown = character:GetAttribute("UrsoEscala")
	if typeof(grown) ~= "number" or grown < 1.05 then
		table.insert(problems, "cabeca sem escala (" .. tostring(grown) .. ")")
	end
	for _, d in character:GetChildren() do
		if d:IsA("Accessory") or d:IsA("Clothing") then
			table.insert(problems, "avatar: " .. d.ClassName)
		end
	end
	-- Through Playtest so the line is in the PLAYTEST END totals (item 2).
	Playtest.check("bear_costume_" .. name, #problems == 0, table.concat(problems, "; "))
	print(string.format("[Urso] %s pecas=%d escala=%s", name, count, tostring(grown)))
end

-- Assign a free bear on join and set the role it carries.
function BearService.join(player: Player)
	local current = Bears.get(player:GetAttribute("Urso"))
	local free = taken(player)
	if current and not free[current.id] then
		player:SetAttribute("Role", current.role)
		return
	end
	local id = Bears.firstFree(free)
	local bear = Bears.get(id)
	if not bear then
		return
	end
	player:SetAttribute("Urso", bear.id)
	player:SetAttribute("Role", bear.role)
end

-- "bear <id>": switch while resting. Returns a block reason or nil.
function BearService.choose(player: Player, id: any, resting: boolean): string?
	local why = Bears.canChoose(id, player:GetAttribute("Urso") :: string?, taken(player), resting)
	if why ~= "" then
		if why ~= "BearSame" then
			Toast.send(player, why)
		end
		return "Blocked"
	end
	local bear = Bears.get(id) :: Bears.Bear
	player:SetAttribute("Urso", bear.id)
	player:SetAttribute("Role", bear.role)
	local character = player.Character
	if character then
		task.spawn(BearService.dress, player, character)
	end
	Toast.send(player, "BearPicked")
	return nil
end

return BearService
