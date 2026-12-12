--!strict
--[[
	Plugin-free greybox campus builder.
	Runs once on server start; creates Workspace.Campus with stable names
	for Hub / CTF binding. Inspired Leopoldina massing (red / white / black) —
	not photoreal, no trademarks.
]]

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Names = require(Shared:WaitForChild("Greybox"):WaitForChild("Names"))

local Colors = Config.Colors

local GreyboxBuilder = {}

-- Layout: Z is the CTF axis (A south +, B north −). School sits at origin.
local LAYOUT = {
	PlayfieldSize = Vector3.new(220, 1, 320),
	PlayfieldY = 0.5,

	SchoolMain = Vector3.new(72, 28, 48),
	SchoolUpper = Vector3.new(56, 14, 36),
	SchoolWing = Vector3.new(28, 18, 36),
	AccentTower = Vector3.new(8, 40, 8),

	CourtSize = Vector3.new(48, 1, 72),
	CourtCoverSize = Vector3.new(52, 1.5, 76),
	CourtY = 1,
	BaseZ = 110, -- |Z| for court/base centers

	CourtyardPad = Vector3.new(60, 1, 40),
	MidFight = Vector3.new(40, 1, 50),

	HubBoard = Vector3.new(10, 8, 1),
	HubSlot = Vector3.new(12, 6, 12),
	HubPad = Vector3.new(16, 1, 16),

	FlagStand = Vector3.new(6, 12, 6),
	CoverLow = Vector3.new(8, 6, 4),
	CoverTall = Vector3.new(4, 10, 10),
}

local function folder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	opts: { material: Enum.Material?, transparency: number?, canCollide: boolean? }?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = if opts and opts.material then opts.material else Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = true
	if opts and opts.transparency ~= nil then
		p.Transparency = opts.transparency
	end
	if opts and opts.canCollide ~= nil then
		p.CanCollide = opts.canCollide
	end
	p.Parent = parent
	return p
end

local function bindAttachment(parent: BasePart, name: string, offset: CFrame?): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = offset or CFrame.new()
	a.Parent = parent
	return a
end

local function setRole(inst: Instance, role: string, teamId: string?)
	inst:SetAttribute(Names.Attributes.Role, role)
	if teamId then
		inst:SetAttribute(Names.Attributes.TeamId, teamId)
	end
end

local function buildGround(root: Folder)
	local ground = folder(root, Names.Folders.Ground)
	part(
		ground,
		Names.Ground.Playfield,
		LAYOUT.PlayfieldSize,
		CFrame.new(0, LAYOUT.PlayfieldY, 0),
		Color3.fromRGB(90, 95, 88),
		{ material = Enum.Material.Concrete }
	)
	-- Thin perimeter ribbon (white wall vibe)
	local wallH = 8
	local halfZ = LAYOUT.PlayfieldSize.Z / 2
	local halfX = LAYOUT.PlayfieldSize.X / 2
	local thickness = 2
	local wallColor = Colors.SchoolWhite
	part(ground, Names.Ground.Perimeter .. "_N", Vector3.new(LAYOUT.PlayfieldSize.X, wallH, thickness), CFrame.new(0, wallH / 2, -halfZ), wallColor)
	part(ground, Names.Ground.Perimeter .. "_S", Vector3.new(LAYOUT.PlayfieldSize.X, wallH, thickness), CFrame.new(0, wallH / 2, halfZ), wallColor)
	part(ground, Names.Ground.Perimeter .. "_E", Vector3.new(thickness, wallH, LAYOUT.PlayfieldSize.Z), CFrame.new(halfX, wallH / 2, 0), wallColor)
	part(ground, Names.Ground.Perimeter .. "_W", Vector3.new(thickness, wallH, LAYOUT.PlayfieldSize.Z), CFrame.new(-halfX, wallH / 2, 0), wallColor)
	-- Red fence accents on north/south (readable Leopoldina cue)
	part(ground, "FenceAccent_N", Vector3.new(80, wallH + 4, 1), CFrame.new(0, (wallH + 4) / 2, -halfZ + 1), Colors.SchoolRed, { material = Enum.Material.Metal })
	part(ground, "FenceAccent_S", Vector3.new(80, wallH + 4, 1), CFrame.new(0, (wallH + 4) / 2, halfZ - 1), Colors.SchoolRed, { material = Enum.Material.Metal })
end

local function buildSchool(root: Folder)
	local school = folder(root, Names.Folders.School)
	local floorY = LAYOUT.PlayfieldY + LAYOUT.PlayfieldSize.Y / 2

	local main = part(
		school,
		Names.School.MainBlock,
		LAYOUT.SchoolMain,
		CFrame.new(0, floorY + LAYOUT.SchoolMain.Y / 2, 0),
		Colors.SchoolWhite
	)
	setRole(main, "SchoolMass")

	local upper = part(
		school,
		Names.School.UpperFloor,
		LAYOUT.SchoolUpper,
		CFrame.new(0, floorY + LAYOUT.SchoolMain.Y + LAYOUT.SchoolUpper.Y / 2, -4),
		Colors.SchoolWhite
	)
	setRole(upper, "SchoolMass")

	part(
		school,
		Names.School.WingEast,
		LAYOUT.SchoolWing,
		CFrame.new(LAYOUT.SchoolMain.X / 2 + LAYOUT.SchoolWing.X / 2 - 4, floorY + LAYOUT.SchoolWing.Y / 2, 8),
		Colors.SchoolWhite
	)
	part(
		school,
		Names.School.WingWest,
		LAYOUT.SchoolWing,
		CFrame.new(-(LAYOUT.SchoolMain.X / 2 + LAYOUT.SchoolWing.X / 2 - 4), floorY + LAYOUT.SchoolWing.Y / 2, 8),
		Colors.SchoolWhite
	)

	-- Red accent stair/elevator tower (Leopoldina silhouette cue)
	local tower = part(
		school,
		Names.School.AccentTower,
		LAYOUT.AccentTower,
		CFrame.new(-(LAYOUT.SchoolMain.X / 2) + 2, floorY + LAYOUT.AccentTower.Y / 2, -LAYOUT.SchoolMain.Z / 2 + 2),
		Colors.SchoolRed
	)
	setRole(tower, "SchoolAccent")

	-- Black window grid strips on street-facing (+Z) façade
	for i = 1, 3 do
		local y = floorY + 6 + (i - 1) * 8
		local strip = part(
			school,
			Names.School.WindowStrip .. "_" .. tostring(i),
			Vector3.new(LAYOUT.SchoolMain.X - 8, 3, 1.2),
			CFrame.new(0, y, LAYOUT.SchoolMain.Z / 2 + 0.2),
			Colors.SchoolBlack
		)
		setRole(strip, "WindowDetail")
	end

	-- Entrance canopy (white + black edge)
	local entrance = part(
		school,
		Names.School.Entrance,
		Vector3.new(24, 2, 14),
		CFrame.new(0, floorY + 10, LAYOUT.SchoolMain.Z / 2 + 8),
		Colors.SchoolWhite
	)
	setRole(entrance, "SchoolEntrance")
	part(
		school,
		"School_EntranceEdge",
		Vector3.new(24, 0.6, 0.8),
		CFrame.new(0, floorY + 9, LAYOUT.SchoolMain.Z / 2 + 15),
		Colors.SchoolBlack
	)
end

local function buildCourtyard(root: Folder)
	local courtyard = folder(root, Names.Folders.Courtyard)
	local y = LAYOUT.PlayfieldY + 0.55

	local pad = part(
		courtyard,
		Names.Courtyard.Pad,
		LAYOUT.CourtyardPad,
		CFrame.new(0, y, 48),
		Color3.fromRGB(210, 160, 90), -- play rubber vibe, not school brand
		{ material = Enum.Material.Plastic }
	)
	setRole(pad, "Courtyard")

	local mid = part(
		courtyard,
		Names.Courtyard.MidFight,
		LAYOUT.MidFight,
		CFrame.new(0, y, 0),
		Color3.fromRGB(120, 110, 95),
		{ material = Enum.Material.Concrete }
	)
	setRole(mid, "MidFight")

	part(
		courtyard,
		Names.Courtyard.PlayStrip,
		Vector3.new(36, 1, 24),
		CFrame.new(36, y, 20),
		Color3.fromRGB(180, 140, 70)
	)
end

local function buildMissionHub(root: Folder)
	local hub = folder(root, Names.Folders.MissionHub)
	local floorY = LAYOUT.PlayfieldY + LAYOUT.PlayfieldSize.Y / 2

	-- Welcome board facing courtyard (south of school entrance)
	local board = part(
		hub,
		Names.MissionHub.WelcomeBoard,
		LAYOUT.HubBoard,
		CFrame.new(18, floorY + LAYOUT.HubBoard.Y / 2 + 2, 42) * CFrame.Angles(0, math.rad(-25), 0),
		Colors.SchoolRed
	)
	setRole(board, "MissionHub")
	bindAttachment(board, Names.MissionHub.BindAttachment, CFrame.new(0, 0, -0.6))

	local slot1 = part(
		hub,
		Names.MissionHub.MissionSlot1,
		LAYOUT.HubSlot,
		CFrame.new(-22, floorY + LAYOUT.HubSlot.Y / 2, 38),
		Colors.SchoolWhite
	)
	setRole(slot1, "MissionSlot")
	slot1:SetAttribute("MissionId", "welcome_tour")
	bindAttachment(slot1, Names.MissionHub.BindAttachment)

	local slot2 = part(
		hub,
		Names.MissionHub.MissionSlot2,
		LAYOUT.HubSlot,
		CFrame.new(-38, floorY + LAYOUT.HubSlot.Y / 2, 28),
		Colors.SchoolWhite
	)
	setRole(slot2, "MissionSlot")
	slot2:SetAttribute("MissionId", "courtyard_delivery")
	bindAttachment(slot2, Names.MissionHub.BindAttachment)

	local prog = part(
		hub,
		Names.MissionHub.ProgressionPad,
		LAYOUT.HubPad,
		CFrame.new(0, floorY + 0.55, 36),
		Colors.SchoolBlack
	)
	setRole(prog, "ProgressionPad")
	bindAttachment(prog, Names.MissionHub.BindAttachment, CFrame.new(0, 1, 0))
end

local function buildCourtAndBase(
	parent: Folder,
	teamId: "A" | "B",
	centerZ: number,
	courtFloorName: string,
	courtCoverName: string,
	baseFloorName: string,
	flagStandName: string,
	spawnPrefix: string,
	coverPrefix: string
)
	local teamFolderName = if teamId == "A" then Names.Folders.BaseA else Names.Folders.BaseB
	local base = folder(parent, teamFolderName)
	local y = LAYOUT.CourtY

	local courtColor = if teamId == "A" then Color3.fromRGB(50, 110, 170) else Color3.fromRGB(45, 100, 160)
	local floor = part(
		base,
		courtFloorName,
		LAYOUT.CourtSize,
		CFrame.new(0, y, centerZ),
		courtColor,
		{ material = Enum.Material.SmoothPlastic }
	)
	setRole(floor, "CourtFloor", teamId)

	local cover = part(
		base,
		courtCoverName,
		LAYOUT.CourtCoverSize,
		CFrame.new(0, y + 18, centerZ),
		Colors.SchoolWhite,
		{ transparency = 0.35 }
	)
	setRole(cover, "CourtCover", teamId)

	-- Red frame posts under cover
	for _, x in { -22, 22 } do
		for _, zOff in { -30, 30 } do
			part(
				base,
				string.format("Court_%s_Post_%d_%d", teamId, x, zOff),
				Vector3.new(2, 18, 2),
				CFrame.new(x, y + 9, centerZ + zOff),
				Colors.SchoolRed,
				{ material = Enum.Material.Metal }
			)
		end
	end

	local baseFloor = part(
		base,
		baseFloorName,
		Vector3.new(64, 1, 40),
		CFrame.new(0, y - 0.05, centerZ + (if teamId == "A" then 48 else -48)),
		if teamId == "A" then Colors.TeamA else Colors.TeamB
	)
	setRole(baseFloor, "BaseFloor", teamId)

	local stand = part(
		base,
		flagStandName,
		LAYOUT.FlagStand,
		CFrame.new(0, y + LAYOUT.FlagStand.Y / 2, centerZ + (if teamId == "A" then 52 else -52)),
		Colors.SchoolBlack
	)
	setRole(stand, "FlagStand", teamId)
	local anchor = bindAttachment(stand, Names.CTF.FlagAnchor, CFrame.new(0, LAYOUT.FlagStand.Y / 2 + 1, 0))
	anchor:SetAttribute(Names.Attributes.TeamId, teamId)

	-- Spawns around the stand (4 per team — matches Config Teams max)
	local spawnOffsets = {
		Vector3.new(-14, 3, 0),
		Vector3.new(14, 3, 0),
		Vector3.new(-8, 3, if teamId == "A" then 12 else -12),
		Vector3.new(8, 3, if teamId == "A" then 12 else -12),
	}
	local spawnsFolder = folder(base, Names.Folders.Spawns)
	for i, offset in spawnOffsets do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = spawnPrefix .. tostring(i)
		spawn.Anchored = true
		spawn.Size = Vector3.new(6, 1, 6)
		spawn.CFrame = CFrame.new(offset + Vector3.new(0, y, centerZ + (if teamId == "A" then 52 else -52)))
		spawn.Color = if teamId == "A" then Colors.TeamA else Colors.TeamB
		spawn.Material = Enum.Material.Neon
		spawn.Duration = 0
		spawn.Neutral = false
		spawn.Enabled = true
		spawn.Parent = spawnsFolder
		setRole(spawn, "Spawn", teamId)
	end

	-- Cover near base approach
	local coverFolder = folder(base, Names.Folders.Cover)
	local coverSpecs = {
		{ Vector3.new(-18, 0, if teamId == "A" then -28 else 28), LAYOUT.CoverLow },
		{ Vector3.new(18, 0, if teamId == "A" then -28 else 28), LAYOUT.CoverLow },
		{ Vector3.new(-10, 0, if teamId == "A" then -40 else 40), LAYOUT.CoverTall },
		{ Vector3.new(10, 0, if teamId == "A" then -40 else 40), LAYOUT.CoverTall },
	}
	for i, spec in coverSpecs do
		local c = part(
			coverFolder,
			coverPrefix .. tostring(i),
			spec[2] :: Vector3,
			CFrame.new((spec[1] :: Vector3) + Vector3.new(0, y + (spec[2] :: Vector3).Y / 2, centerZ)),
			Colors.SchoolBlack
		)
		setRole(c, "Cover", teamId)
	end
end

local function buildCTF(root: Folder)
	local ctf = folder(root, Names.Folders.CTF)

	buildCourtAndBase(
		ctf,
		"A",
		LAYOUT.BaseZ,
		Names.Court.FloorA,
		Names.Court.CoverA,
		Names.CTF.BaseFloorA,
		Names.CTF.FlagStandA,
		Names.Spawns.PrefixA,
		Names.Cover.BaseAPrefix
	)
	buildCourtAndBase(
		ctf,
		"B",
		-LAYOUT.BaseZ,
		Names.Court.FloorB,
		Names.Court.CoverB,
		Names.CTF.BaseFloorB,
		Names.CTF.FlagStandB,
		Names.Spawns.PrefixB,
		Names.Cover.BaseBPrefix
	)

	-- Mid-fight cover between school and fields (courtyard cylinders / walls)
	local midCover = folder(ctf, Names.Folders.Cover)
	local midSpecs = {
		{ CFrame.new(-16, 4, 55), LAYOUT.CoverLow },
		{ CFrame.new(16, 4, 55), LAYOUT.CoverLow },
		{ CFrame.new(-16, 4, -55), LAYOUT.CoverLow },
		{ CFrame.new(16, 4, -55), LAYOUT.CoverLow },
		{ CFrame.new(0, 5, 70), LAYOUT.CoverTall },
		{ CFrame.new(0, 5, -70), LAYOUT.CoverTall },
		{ CFrame.new(28, 4, 0), Vector3.new(6, 8, 6) },
		{ CFrame.new(-28, 4, 0), Vector3.new(6, 8, 6) },
	}
	for i, spec in midSpecs do
		local c = part(midCover, Names.Cover.MidPrefix .. tostring(i), spec[2] :: Vector3, spec[1] :: CFrame, Colors.SchoolBlack)
		setRole(c, "Cover")
	end
end

function GreyboxBuilder.build(force: boolean?): Folder
	local existing = Workspace:FindFirstChild(Names.Root)
	if existing and not force then
		if existing:GetAttribute(Names.Attributes.GreyboxBuilt) == true then
			print("[Greybox] Workspace.Campus already present — skip rebuild")
			return existing :: Folder
		end
		existing:Destroy()
	elseif existing and force then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = Names.Root
	root:SetAttribute(Names.Attributes.GreyboxBuilt, true)
	root:SetAttribute("InspiredBrandingOnly", true)
	root.Parent = Workspace

	buildGround(root)
	buildSchool(root)
	buildCourtyard(root)
	buildMissionHub(root)
	buildCTF(root)

	-- Hide default baseplate under our playfield if present
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Transparency = 1
		baseplate.CanCollide = false
	end

	print("[Greybox] Campus built — school mid, courts/bases A/B, hub volumes, cover")
	return root
end

return GreyboxBuilder
