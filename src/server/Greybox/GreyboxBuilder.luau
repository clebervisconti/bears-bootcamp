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
-- Courtyard / hub face +Z so kids read the Leopoldina façade from mid-map.
local LAYOUT = {
	PlayfieldSize = Vector3.new(220, 1, 320),
	PlayfieldY = 0.5,

	-- School massing (inspired Leopoldina: white body, red accents, black grids)
	SchoolMain = Vector3.new(72, 28, 48), -- X width, Y wall height, Z depth
	SchoolUpper = Vector3.new(56, 12, 34),
	SchoolWing = Vector3.new(26, 18, 34),
	AccentTower = Vector3.new(9, 44, 9),
	WallThickness = 2.2,
	DoorWidth = 14,
	DoorHeight = 11,
	GlassBandHeight = 7,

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
	local W = LAYOUT.SchoolMain.X
	local H = LAYOUT.SchoolMain.Y
	local D = LAYOUT.SchoolMain.Z
	local t = LAYOUT.WallThickness
	local faceZ = D / 2 -- courtyard-facing outer face (+Z)
	local halfDoor = LAYOUT.DoorWidth / 2

	-- Playable lobby floor (keeps School_MainBlock bind name; hollow shell around it)
	local main = part(
		school,
		Names.School.MainBlock,
		Vector3.new(W - t * 2, 1, D - t * 2),
		CFrame.new(0, floorY + 0.5, 0),
		Color3.fromRGB(232, 232, 228),
		{ material = Enum.Material.Concrete }
	)
	setRole(main, "SchoolMass")

	-- Courtyard façade (+Z): split white walls with a door gap kids can walk through
	local sideWallWidth = (W - LAYOUT.DoorWidth) / 2
	local facadeLeft = part(
		school,
		Names.School.FacadeWall .. "_L",
		Vector3.new(sideWallWidth, H, t),
		CFrame.new(-(halfDoor + sideWallWidth / 2), floorY + H / 2, faceZ - t / 2),
		Colors.SchoolWhite
	)
	setRole(facadeLeft, "SchoolMass")
	local facadeRight = part(
		school,
		Names.School.FacadeWall .. "_R",
		Vector3.new(sideWallWidth, H, t),
		CFrame.new(halfDoor + sideWallWidth / 2, floorY + H / 2, faceZ - t / 2),
		Colors.SchoolWhite
	)
	setRole(facadeRight, "SchoolMass")
	-- Lintel above door
	part(
		school,
		Names.School.FacadeWall .. "_Lintel",
		Vector3.new(LAYOUT.DoorWidth + 2, H - LAYOUT.DoorHeight, t),
		CFrame.new(0, floorY + LAYOUT.DoorHeight + (H - LAYOUT.DoorHeight) / 2, faceZ - t / 2),
		Colors.SchoolWhite
	)

	-- Rear + side shells (simple playable interior volume)
	part(
		school,
		"School_Wall_Rear",
		Vector3.new(W, H, t),
		CFrame.new(0, floorY + H / 2, -faceZ + t / 2),
		Colors.SchoolWhite
	)
	part(
		school,
		"School_Wall_East",
		Vector3.new(t, H, D - t * 2),
		CFrame.new(W / 2 - t / 2, floorY + H / 2, 0),
		Colors.SchoolWhite
	)
	part(
		school,
		"School_Wall_West",
		Vector3.new(t, H, D - t * 2),
		CFrame.new(-(W / 2 - t / 2), floorY + H / 2, 0),
		Colors.SchoolWhite
	)
	-- Roof slab over main (ceiling for interior)
	part(
		school,
		"School_Roof_Main",
		Vector3.new(W, 1.5, D),
		CFrame.new(0, floorY + H + 0.75, 0),
		Colors.SchoolWhite
	)

	-- Ground-floor dark glass band (split at door so lobby stays walkable)
	local glassWidth = sideWallWidth - 2
	local glassL = part(
		school,
		Names.School.FacadeGlass .. "_L",
		Vector3.new(glassWidth, LAYOUT.GlassBandHeight, 1.1),
		CFrame.new(-(halfDoor + 1 + glassWidth / 2), floorY + LAYOUT.GlassBandHeight / 2 + 1, faceZ + 0.35),
		Color3.fromRGB(36, 40, 48),
		{ material = Enum.Material.Glass, transparency = 0.35 }
	)
	setRole(glassL, "WindowDetail")
	local glassR = part(
		school,
		Names.School.FacadeGlass .. "_R",
		Vector3.new(glassWidth, LAYOUT.GlassBandHeight, 1.1),
		CFrame.new(halfDoor + 1 + glassWidth / 2, floorY + LAYOUT.GlassBandHeight / 2 + 1, faceZ + 0.35),
		Color3.fromRGB(36, 40, 48),
		{ material = Enum.Material.Glass, transparency = 0.35 }
	)
	setRole(glassR, "WindowDetail")
	-- Door frame posts (opening stays clear for play + welcome_tour)
	part(
		school,
		"School_DoorFrame_L",
		Vector3.new(1.2, LAYOUT.DoorHeight, 1.4),
		CFrame.new(-halfDoor, floorY + LAYOUT.DoorHeight / 2, faceZ + 0.4),
		Colors.SchoolBlack
	)
	part(
		school,
		"School_DoorFrame_R",
		Vector3.new(1.2, LAYOUT.DoorHeight, 1.4),
		CFrame.new(halfDoor, floorY + LAYOUT.DoorHeight / 2, faceZ + 0.4),
		Colors.SchoolBlack
	)

	-- Black horizontal window strips + vertical mullions (Leopoldina grid cue)
	for i = 1, 3 do
		local y = floorY + 10 + (i - 1) * 6
		local strip = part(
			school,
			Names.School.WindowStrip .. "_" .. tostring(i),
			Vector3.new(W - 10, 2.4, 1.15),
			CFrame.new(0, y, faceZ + 0.45),
			Colors.SchoolBlack
		)
		setRole(strip, "WindowDetail")
	end
	local mullionIndex = 0
	for i = 1, 7 do
		local x = -28 + (i - 1) * 9.3
		if math.abs(x) >= halfDoor + 2 then
			mullionIndex += 1
			local mullion = part(
				school,
				Names.School.Mullion .. "_" .. tostring(mullionIndex),
				Vector3.new(0.7, H - 10, 1.05),
				CFrame.new(x, floorY + 10 + (H - 10) / 2, faceZ + 0.4),
				Colors.SchoolBlack
			)
			setRole(mullion, "WindowDetail")
		end
	end

	-- Bold red geometric feature panel (inspired branding accent — not a trademark leaf)
	local feature = part(
		school,
		Names.School.FeaturePanel,
		Vector3.new(16, 18, 1.3),
		CFrame.new(-(W / 2) + 14, floorY + 8 + 9, faceZ + 0.7),
		Colors.SchoolRed
	)
	setRole(feature, "SchoolAccent")
	-- Nested white inset so it reads as a composed façade mark, not a logo
	part(
		school,
		Names.School.FeaturePanel .. "_Inset",
		Vector3.new(10, 10, 1.1),
		CFrame.new(-(W / 2) + 14, floorY + 8 + 9, faceZ + 1.2),
		Colors.SchoolWhite
	)
	part(
		school,
		Names.School.FeaturePanel .. "_Core",
		Vector3.new(5, 5, 1.05),
		CFrame.new(-(W / 2) + 14, floorY + 8 + 9, faceZ + 1.6),
		Colors.SchoolRed
	)

	-- Red cornice / roof parapet line (courtyard-readable)
	local parapet = part(
		school,
		Names.School.RoofParapet,
		Vector3.new(W + 2, 1.4, 1.6),
		CFrame.new(0, floorY + H + 1.4, faceZ + 0.2),
		Colors.SchoolRed
	)
	setRole(parapet, "SchoolAccent")

	-- Upper storey expansion (set back; silhouette from courtyard)
	local upperY = floorY + H + 1.5
	local upper = part(
		school,
		Names.School.UpperFloor,
		LAYOUT.SchoolUpper,
		CFrame.new(0, upperY + LAYOUT.SchoolUpper.Y / 2, -3),
		Colors.SchoolWhite
	)
	setRole(upper, "SchoolMass")
	part(
		school,
		Names.School.RoofParapet .. "_Upper",
		Vector3.new(LAYOUT.SchoolUpper.X + 1, 1.1, 1.4),
		CFrame.new(0, upperY + LAYOUT.SchoolUpper.Y + 0.4, LAYOUT.SchoolUpper.Z / 2 - 3 + 0.2),
		Colors.SchoolRed
	)
	-- Upper black window strip facing courtyard
	part(
		school,
		Names.School.WindowStrip .. "_Upper",
		Vector3.new(LAYOUT.SchoolUpper.X - 8, 3, 1.1),
		CFrame.new(0, upperY + LAYOUT.SchoolUpper.Y / 2, LAYOUT.SchoolUpper.Z / 2 - 3 + 0.4),
		Colors.SchoolBlack
	)

	-- Simple roof-garden pads (green cue from Leopoldina aerial, not detailed landscaping)
	for i, x in { -16, 16 } do
		local garden = part(
			school,
			Names.School.RoofGarden .. "_" .. tostring(i),
			Vector3.new(14, 1.2, 12),
			CFrame.new(x, upperY + LAYOUT.SchoolUpper.Y + 0.8, -6),
			Color3.fromRGB(70, 120, 72),
			{ material = Enum.Material.Grass }
		)
		setRole(garden, "RoofDetail")
	end

	-- East / west classroom wings (courtyard-forward, white body + black strip)
	local wingZ = 6
	local wingEast = part(
		school,
		Names.School.WingEast,
		LAYOUT.SchoolWing,
		CFrame.new(W / 2 + LAYOUT.SchoolWing.X / 2 - 3, floorY + LAYOUT.SchoolWing.Y / 2, wingZ),
		Colors.SchoolWhite
	)
	setRole(wingEast, "SchoolMass")
	local wingWest = part(
		school,
		Names.School.WingWest,
		LAYOUT.SchoolWing,
		CFrame.new(-(W / 2 + LAYOUT.SchoolWing.X / 2 - 3), floorY + LAYOUT.SchoolWing.Y / 2, wingZ),
		Colors.SchoolWhite
	)
	setRole(wingWest, "SchoolMass")
	part(
		school,
		Names.School.WindowStrip .. "_WingE",
		Vector3.new(LAYOUT.SchoolWing.X - 4, 3, 1.1),
		CFrame.new(W / 2 + LAYOUT.SchoolWing.X / 2 - 3, floorY + 10, wingZ + LAYOUT.SchoolWing.Z / 2 + 0.3),
		Colors.SchoolBlack
	)
	part(
		school,
		Names.School.WindowStrip .. "_WingW",
		Vector3.new(LAYOUT.SchoolWing.X - 4, 3, 1.1),
		CFrame.new(-(W / 2 + LAYOUT.SchoolWing.X / 2 - 3), floorY + 10, wingZ + LAYOUT.SchoolWing.Z / 2 + 0.3),
		Colors.SchoolBlack
	)
	-- Thin red band on wing fronts
	part(
		school,
		"School_WingBand_E",
		Vector3.new(LAYOUT.SchoolWing.X - 2, 1, 1.05),
		CFrame.new(W / 2 + LAYOUT.SchoolWing.X / 2 - 3, floorY + LAYOUT.SchoolWing.Y - 1, wingZ + LAYOUT.SchoolWing.Z / 2 + 0.25),
		Colors.SchoolRed
	)
	part(
		school,
		"School_WingBand_W",
		Vector3.new(LAYOUT.SchoolWing.X - 2, 1, 1.05),
		CFrame.new(-(W / 2 + LAYOUT.SchoolWing.X / 2 - 3), floorY + LAYOUT.SchoolWing.Y - 1, wingZ + LAYOUT.SchoolWing.Z / 2 + 0.25),
		Colors.SchoolRed
	)

	-- Red accent stair/elevator tower (Leopoldina vertical silhouette) — courtyard-visible NW corner
	local tower = part(
		school,
		Names.School.AccentTower,
		LAYOUT.AccentTower,
		CFrame.new(-(W / 2) + 3, floorY + LAYOUT.AccentTower.Y / 2, -faceZ + 4),
		Colors.SchoolRed
	)
	setRole(tower, "SchoolAccent")
	part(
		school,
		"School_AccentTower_Cap",
		Vector3.new(LAYOUT.AccentTower.X + 1.5, 2, LAYOUT.AccentTower.Z + 1.5),
		CFrame.new(-(W / 2) + 3, floorY + LAYOUT.AccentTower.Y + 1, -faceZ + 4),
		Colors.SchoolBlack
	)
	part(
		school,
		"School_AccentTower_Stripe",
		Vector3.new(LAYOUT.AccentTower.X + 0.4, 3, LAYOUT.AccentTower.Z + 0.4),
		CFrame.new(-(W / 2) + 3, floorY + 22, -faceZ + 4),
		Colors.SchoolWhite
	)

	-- Entrance canopy (stable Hub touch name) + red posts + black edge
	local entrance = part(
		school,
		Names.School.Entrance,
		Vector3.new(26, 2, 16),
		CFrame.new(0, floorY + LAYOUT.DoorHeight + 1, faceZ + 9),
		Colors.SchoolWhite
	)
	setRole(entrance, "SchoolEntrance")
	part(
		school,
		"School_EntranceEdge",
		Vector3.new(26, 0.7, 0.9),
		CFrame.new(0, floorY + LAYOUT.DoorHeight + 0.2, faceZ + 16.5),
		Colors.SchoolBlack
	)
	for _, x in { -10, 10 } do
		part(
			school,
			string.format("School_EntrancePost_%d", x),
			Vector3.new(1.4, LAYOUT.DoorHeight, 1.4),
			CFrame.new(x, floorY + LAYOUT.DoorHeight / 2, faceZ + 14),
			Colors.SchoolRed,
			{ material = Enum.Material.Metal }
		)
	end

	-- Low interior partition (keeps lobby readable without blocking play)
	part(
		school,
		"School_InteriorPartition",
		Vector3.new(28, 8, 1.5),
		CFrame.new(10, floorY + 4.5, -6),
		Colors.SchoolWhite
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

	-- Spawns behind the flag (toward map edge) — reduces base camping vs mid approach
	local back = if teamId == "A" then 22 else -22
	local spawnOffsets = {
		Vector3.new(-22, 3, back),
		Vector3.new(22, 3, back),
		Vector3.new(-28, 3, if teamId == "A" then 12 else -12),
		Vector3.new(28, 3, if teamId == "A" then 12 else -12),
	}
	local spawnsFolder = folder(base, Names.Folders.Spawns)
	local flagZ = centerZ + (if teamId == "A" then 52 else -52)
	for i, offset in spawnOffsets do
		local spawn = Instance.new("SpawnLocation")
		spawn.Name = spawnPrefix .. tostring(i)
		spawn.Anchored = true
		spawn.Size = Vector3.new(6, 1, 6)
		local spawnPos = Vector3.new(offset.X, y + offset.Y, flagZ + offset.Z)
		-- Face midfield so respawns leave the nest instead of staring at the flag
		spawn.CFrame = CFrame.lookAt(spawnPos, Vector3.new(0, spawnPos.Y, 0))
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

	print("[Greybox] Campus built — Leopoldina façade school mid, courts/bases A/B, hub volumes, cover")
	return root
end

return GreyboxBuilder
