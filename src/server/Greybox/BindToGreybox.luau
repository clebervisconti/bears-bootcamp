--!strict
--[[
	Resolves Workspace.Campus named parts for Hub/CTF.
	Tolerates a missing campus map by creating minimal test pads with the same
	stable names the greybox campus worker uses (see Shared.Greybox.Names).
	Does not build the full campus — that belongs to GreyboxBuilder on the map branch.
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Names = require(Shared:WaitForChild("Greybox"):WaitForChild("Names"))

local BindToGreybox = {}

local root: Folder? = nil
local parts: { [string]: BasePart } = {}

type PadSpec = {
	name: string,
	position: Vector3,
	size: Vector3,
	color: Color3,
	label: string,
	role: string?,
	teamId: string?,
}

local PAD_SPECS: { PadSpec } = {
	{
		name = Names.MissionHub.WelcomeBoard,
		position = Vector3.new(0, 6, 40),
		size = Vector3.new(10, 8, 1),
		color = Config.Colors.SchoolWhite,
		label = "Welcome",
		role = "MissionSlot",
	},
	{
		name = Names.MissionHub.MissionSlot1,
		position = Vector3.new(-16, 4, 36),
		size = Vector3.new(12, 6, 12),
		color = Config.Colors.SchoolRed,
		label = "Mission 1",
		role = "MissionSlot",
	},
	{
		name = Names.MissionHub.MissionSlot2,
		position = Vector3.new(16, 4, 36),
		size = Vector3.new(12, 6, 12),
		color = Config.Colors.TeamB,
		label = "Mission 2",
		role = "MissionSlot",
	},
	{
		name = Names.MissionHub.ProgressionPad,
		position = Vector3.new(0, 1.5, 52),
		size = Vector3.new(16, 1, 16),
		color = Config.Colors.SchoolWhite,
		label = "Hub",
		role = "HubSpawn",
	},
	{
		name = Names.School.Entrance,
		position = Vector3.new(0, 6, 28),
		size = Vector3.new(24, 2, 14),
		color = Config.Colors.SchoolWhite,
		label = "Entrance",
		role = "SchoolEntrance",
	},
	{
		name = Names.Court.FloorA,
		position = Vector3.new(0, 1.5, 110),
		size = Vector3.new(48, 1, 72),
		color = Color3.fromRGB(70, 130, 200),
		label = "Court A",
		role = "Court",
		teamId = "A",
	},
	{
		name = Names.Courtyard.Pad,
		position = Vector3.new(0, 1.5, 55),
		size = Vector3.new(60, 1, 40),
		color = Color3.fromRGB(220, 200, 120),
		label = "Courtyard",
		role = "Courtyard",
	},
	{
		name = Names.CTF.BaseFloorA,
		position = Vector3.new(0, 1.5, 120),
		size = Vector3.new(28, 1, 28),
		color = Config.Colors.TeamA,
		label = "Base A",
		role = "Base",
		teamId = "A",
	},
	{
		name = Names.CTF.BaseFloorB,
		position = Vector3.new(0, 1.5, -120),
		size = Vector3.new(28, 1, 28),
		color = Config.Colors.TeamB,
		label = "Base B",
		role = "Base",
		teamId = "B",
	},
	{
		name = Names.CTF.FlagStandA,
		position = Vector3.new(0, 7, 120),
		size = Vector3.new(6, 12, 6),
		color = Config.Colors.SchoolWhite,
		label = "Flag A",
		role = "FlagStand",
		teamId = "A",
	},
	{
		name = Names.CTF.FlagStandB,
		position = Vector3.new(0, 7, -120),
		size = Vector3.new(6, 12, 6),
		color = Config.Colors.SchoolWhite,
		label = "Flag B",
		role = "FlagStand",
		teamId = "B",
	},
	-- Spawns sit behind each base (away from mid) so respawns are harder to camp
	{
		name = Names.Spawns.PrefixA .. "1",
		position = Vector3.new(-22, 3, 178),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamA,
		label = "Spawn A1",
		role = "Spawn",
		teamId = "A",
	},
	{
		name = Names.Spawns.PrefixA .. "2",
		position = Vector3.new(22, 3, 178),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamA,
		label = "Spawn A2",
		role = "Spawn",
		teamId = "A",
	},
	{
		name = Names.Spawns.PrefixA .. "3",
		position = Vector3.new(-28, 3, 168),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamA,
		label = "Spawn A3",
		role = "Spawn",
		teamId = "A",
	},
	{
		name = Names.Spawns.PrefixA .. "4",
		position = Vector3.new(28, 3, 168),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamA,
		label = "Spawn A4",
		role = "Spawn",
		teamId = "A",
	},
	{
		name = Names.Spawns.PrefixB .. "1",
		position = Vector3.new(-22, 3, -178),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamB,
		label = "Spawn B1",
		role = "Spawn",
		teamId = "B",
	},
	{
		name = Names.Spawns.PrefixB .. "2",
		position = Vector3.new(22, 3, -178),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamB,
		label = "Spawn B2",
		role = "Spawn",
		teamId = "B",
	},
	{
		name = Names.Spawns.PrefixB .. "3",
		position = Vector3.new(-28, 3, -168),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamB,
		label = "Spawn B3",
		role = "Spawn",
		teamId = "B",
	},
	{
		name = Names.Spawns.PrefixB .. "4",
		position = Vector3.new(28, 3, -168),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.TeamB,
		label = "Spawn B4",
		role = "Spawn",
		teamId = "B",
	},
	{
		name = Names.CTF.QueuePad,
		position = Vector3.new(24, 1.5, 52),
		size = Vector3.new(10, 1, 10),
		color = Config.Colors.SchoolRed,
		label = "CTF Queue",
		role = "CtfQueue",
	},
	{
		name = Names.CTF.RematchPad,
		position = Vector3.new(-24, 1.5, 52),
		size = Vector3.new(8, 1, 8),
		color = Config.Colors.SchoolBlack,
		label = "Rematch",
		role = "Rematch",
	},
}

local function ensureRoot(): Folder
	if root and root.Parent then
		return root
	end
	local existing = Workspace:FindFirstChild(Names.Root)
	if existing and existing:IsA("Folder") then
		root = existing
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = Names.Root
	created:SetAttribute(Names.Attributes.GreyboxBuilt, false)
	created:SetAttribute("BindFallback", true)
	created.Parent = Workspace
	root = created
	return created
end

local function findAnywhere(name: string): BasePart?
	local campus = Workspace:FindFirstChild(Names.Root)
	if campus then
		local under = campus:FindFirstChild(name, true)
		if under and under:IsA("BasePart") then
			return under
		end
		-- SpawnLocations are BaseParts
		if under and under:IsA("SpawnLocation") then
			return under
		end
	end
	local direct = Workspace:FindFirstChild(name, true)
	if direct and (direct:IsA("BasePart") or direct:IsA("SpawnLocation")) then
		return direct :: BasePart
	end
	return nil
end

local function makePad(spec: PadSpec): BasePart
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.CanCollide = true
	part.Size = spec.size
	part.Position = spec.position
	part.Color = spec.color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part:SetAttribute("BindPad", true)
	if spec.role then
		part:SetAttribute(Names.Attributes.Role, spec.role)
	end
	if spec.teamId then
		part:SetAttribute(Names.Attributes.TeamId, spec.teamId)
	end
	part.Parent = ensureRoot()

	local bb = Instance.new("BillboardGui")
	bb.Name = "PadLabel"
	bb.Size = UDim2.fromOffset(140, 28)
	bb.StudsOffset = Vector3.new(0, math.max(3, spec.size.Y / 2 + 2), 0)
	bb.AlwaysOnTop = true
	bb.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.35
	label.BackgroundColor3 = Config.Colors.SchoolBlack
	label.TextColor3 = Config.Colors.SchoolWhite
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = spec.label
	label.Parent = bb

	return part
end

function BindToGreybox.init()
	ensureRoot()
	local created = 0
	local campusBuilt = root and root:GetAttribute(Names.Attributes.GreyboxBuilt) == true
	for _, spec in PAD_SPECS do
		local found = findAnywhere(spec.name)
		if found then
			parts[spec.name] = found
		elseif Config.Greybox.CreateTestPadsIfMissing then
			-- If full campus already built, only add gameplay-only pads (queue/rematch)
			local gameplayOnly = spec.name == Names.CTF.QueuePad or spec.name == Names.CTF.RematchPad
			if not campusBuilt or gameplayOnly then
				parts[spec.name] = makePad(spec)
				created += 1
			end
		end
	end
	-- Prefer ProgressionPad as hub spawn alias
	if not parts[Names.MissionHub.ProgressionPad] then
		local welcome = parts[Names.MissionHub.WelcomeBoard] or findAnywhere(Names.MissionHub.WelcomeBoard)
		if welcome then
			parts[Names.MissionHub.ProgressionPad] = welcome
		end
	end
	print(string.format(
		"[BindToGreybox] campus=%s bound=%d testPads=%d",
		tostring(campusBuilt == true),
		(function()
			local n = 0
			for _ in parts do
				n += 1
			end
			return n
		end)(),
		created
	))
end

function BindToGreybox.getPart(name: string): BasePart?
	local cached = parts[name]
	if cached and cached.Parent then
		return cached
	end
	local found = findAnywhere(name)
	if found then
		parts[name] = found
		return found
	end
	return nil
end

function BindToGreybox.getSpawnParts(teamId: "A" | "B"): { BasePart }
	local prefix = if teamId == "B" then Names.Spawns.PrefixB else Names.Spawns.PrefixA
	local list: { BasePart } = {}
	for i = 1, Names.Spawns.CountPerTeam do
		local part = BindToGreybox.getPart(prefix .. tostring(i))
		if part then
			table.insert(list, part)
		end
	end
	return list
end

function BindToGreybox.getSpawnPart(teamId: "A" | "B"): BasePart?
	local list = BindToGreybox.getSpawnParts(teamId)
	if #list == 0 then
		return nil
	end
	-- Rotate / randomize so enemies can't pre-aim one pad
	return list[math.random(1, #list)]
end

function BindToGreybox.getCFrame(name: string): CFrame?
	local part = BindToGreybox.getPart(name)
	if part then
		return part.CFrame + Vector3.new(0, part.Size.Y / 2 + 3, 0)
	end
	return nil
end

function BindToGreybox.getSpawnCFrame(teamId: "A" | "B"): CFrame?
	local part = BindToGreybox.getSpawnPart(teamId)
	if part then
		-- Face toward midfield (school / Z=0) so players leave the base, not camp
		local pos = part.Position + Vector3.new(0, 3, 0)
		local lookAt = Vector3.new(0, pos.Y, 0)
		return CFrame.lookAt(pos, lookAt)
	end
	return BindToGreybox.getCFrame(Names.MissionHub.ProgressionPad)
		or BindToGreybox.getCFrame(Names.MissionHub.WelcomeBoard)
end

function BindToGreybox.getFlagStandCFrame(teamId: "A" | "B"): CFrame?
	local standName = if teamId == "B" then Names.CTF.FlagStandB else Names.CTF.FlagStandA
	local stand = BindToGreybox.getPart(standName)
	if not stand then
		return nil
	end
	local anchor = stand:FindFirstChild(Names.CTF.FlagAnchor)
	if anchor and anchor:IsA("Attachment") then
		return stand.CFrame * anchor.CFrame
	end
	return stand.CFrame + Vector3.new(0, stand.Size.Y / 2 + 2, 0)
end

function BindToGreybox.getPosition(name: string): Vector3?
	local cf = BindToGreybox.getCFrame(name)
	return if cf then cf.Position else nil
end

function BindToGreybox.isNear(character: Model, padName: string, radius: number): boolean
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return false
	end
	local pad = BindToGreybox.getPart(padName)
	if not pad then
		return false
	end
	-- Expand by horizontal half-extents so large court/base pads count as "on pad"
	local half = Vector3.new(pad.Size.X, 0, pad.Size.Z) / 2
	local localPos = pad.CFrame:PointToObjectSpace(hrp.Position)
	local dx = math.max(math.abs(localPos.X) - half.X, 0)
	local dz = math.max(math.abs(localPos.Z) - half.Z, 0)
	local horizontal = math.sqrt(dx * dx + dz * dz)
	local vertical = math.abs(localPos.Y) - pad.Size.Y / 2
	if vertical < 0 then
		vertical = 0
	end
	return horizontal <= radius and vertical <= radius + 4
end

function BindToGreybox.getHubSpawnCFrame(): CFrame?
	return BindToGreybox.getCFrame(Names.MissionHub.ProgressionPad)
		or BindToGreybox.getCFrame(Names.MissionHub.WelcomeBoard)
		or BindToGreybox.getCFrame(Names.School.Entrance)
end

return BindToGreybox
