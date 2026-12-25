--!strict
--[[
	The five original bears of the campaign (scope §3, E8, cycle 4 item 7).
	Pure data and rules, Lune-tested.

	Look: one consistent R15 body for everyone (StarterPlayer
	LoadCharacterAppearance = false in the campaign, so no avatar parts,
	clothes or accessories), the bear's fur colour on the body, and simple
	original parts welded on top: round ears, snout with a nose, belly patch,
	tail, and one identifying accessory each (Téo cap, Lia care bag with a
	red heart (never a red cross: protected emblem),
	Bento headband, Nina backpack with a torch, Dudu whistle).

	Role perks: scope §3 gives Téo, Lia and Bento today's roles (Construtor,
	Médica, Atirador), which are clear and safe. Nina's and Dudu's new perks
	(item outlines, a whistle that pulls zombies) would change zombie
	behaviour or add systems, so they map to today's roles: Nina explores and
	opens chests -> Construtor (personal chests pay double); Dudu helps
	fallen friends -> Médico (takes less damage, better kit). Working
	default until Cleber tests.
]]

local Bears = {}

export type Accessory = "bone" | "bolsa" | "faixa" | "mochila" | "apito"

export type Bear = {
	id: string,
	name: string,
	role: string, -- today's role id: "Builder" | "Medic" | "Shooter"
	roleKey: string, -- i18n key of the role name
	-- RGB triples (Color3 is built by colorOf at run time, so Lune can
	-- load this module).
	fur: { number },
	light: { number }, -- snout and belly
	accent: { number }, -- accessory colour (scope §3 highlight)
	accessory: Accessory,
}

local function rgb(r: number, g: number, b: number): { number }
	return { r, g, b }
end

Bears.List = {
	{
		id = "Teo",
		name = "Téo",
		role = "Builder",
		roleKey = "RoleBuilder",
		fur = rgb(170, 105, 60),
		light = rgb(232, 196, 150),
		accent = rgb(200, 40, 45),
		accessory = "bone",
	},
	{
		id = "Lia",
		name = "Lia",
		role = "Medic",
		roleKey = "RoleMedic",
		fur = rgb(236, 228, 214),
		light = rgb(240, 196, 190),
		accent = rgb(210, 40, 45),
		accessory = "bolsa",
	},
	{
		id = "Bento",
		name = "Bento",
		role = "Shooter",
		roleKey = "RoleShooter",
		fur = rgb(62, 48, 42),
		light = rgb(150, 120, 100),
		accent = rgb(25, 25, 28),
		accessory = "faixa",
	},
	{
		id = "Nina",
		name = "Nina",
		role = "Builder",
		roleKey = "RoleBuilder",
		fur = rgb(214, 160, 70),
		light = rgb(245, 214, 150),
		accent = rgb(245, 200, 40),
		accessory = "mochila",
	},
	{
		id = "Dudu",
		name = "Dudu",
		role = "Medic",
		roleKey = "RoleMedic",
		fur = rgb(120, 136, 168),
		light = rgb(200, 210, 228),
		accent = rgb(40, 100, 210),
		accessory = "apito",
	},
} :: { Bear }

-- Body scale for every bear (HumanoidDescription-style R15 scales): a bit
-- wider, shorter, and a clearly bigger head (cub proportions). Silhouettes
-- match across players. BearService creates the NumberValues (the default
-- body has none when LoadCharacterAppearance is off).
Bears.Scale = { height = 0.92, width = 1.15, depth = 1.15, head = 1.3 }

-- Parts the costume welds to; the server waits for all of them.
Bears.Required = { "Humanoid", "Head", "UpperTorso", "LowerTorso" }

-- Which of the required children are missing (names = set of child names).
function Bears.missingParts(names: { [string]: boolean }): { string }
	local out = {}
	for _, n in Bears.Required do
		if not names[n] then
			table.insert(out, n)
		end
	end
	return out
end

function Bears.get(id: any): Bear?
	if typeof(id) ~= "string" then
		return nil
	end
	for _, bear in Bears.List do
		if bear.id == id then
			return bear
		end
	end
	return nil
end

-- First free bear in list order; taken maps bear id -> true. Nil if all 5
-- are taken (the server cap is 5, so that only happens on a bad state).
function Bears.firstFree(taken: { [string]: boolean }): string?
	for _, bear in Bears.List do
		if not taken[bear.id] then
			return bear.id
		end
	end
	return nil
end

-- Can this player switch to bear id now? restRoom: the chapter is Resting.
-- Returns "" when allowed, else the reason key.
function Bears.canChoose(
	id: any,
	current: string?,
	taken: { [string]: boolean },
	restRoom: boolean
): string
	if not Bears.get(id) then
		return "BearUnknown"
	end
	if id == current then
		return "BearSame"
	end
	if not restRoom then
		return "BearOnlyRest"
	end
	if taken[id] then
		return "BearTaken"
	end
	return ""
end

-- Costume parts, as fractions of the part they are welded to (so they
-- follow the body scale). Front of an R15 part is -Z. kind:
-- "ellipsoid" = block with a built-in Sphere SpecialMesh (no asset),
-- "block", "cylV" = cylinder standing up (axis Y), "cylX" = axis X.
-- size and offset are fractions of the target's Size on each axis.
export type PartSpec = {
	name: string,
	target: "Head" | "UpperTorso" | "LowerTorso",
	kind: "ellipsoid" | "block" | "cylV" | "cylX",
	size: { number },
	offset: { number },
	color: "fur" | "light" | "accent" | "dark" | "white" | "red" | "grey",
	rotX: number?, -- degrees about the part's X axis (optional)
}

local BASE: { PartSpec } = {
	{
		name = "OrelhaE",
		target = "Head",
		kind = "ellipsoid",
		size = { 0.56, 0.56, 0.3 },
		offset = { -0.42, 0.62, 0.08 },
		color = "fur",
	},
	{
		name = "OrelhaD",
		target = "Head",
		kind = "ellipsoid",
		size = { 0.56, 0.56, 0.3 },
		offset = { 0.42, 0.62, 0.08 },
		color = "fur",
	},
	{
		name = "Focinho",
		target = "Head",
		kind = "ellipsoid",
		size = { 0.5, 0.36, 0.34 },
		offset = { 0, -0.2, -0.5 },
		color = "light",
	},
	{
		name = "Nariz",
		target = "Head",
		kind = "ellipsoid",
		size = { 0.18, 0.12, 0.12 },
		offset = { 0, -0.1, -0.68 },
		color = "dark",
	},
	{
		name = "Barriga",
		target = "UpperTorso",
		kind = "ellipsoid",
		size = { 0.62, 0.7, 0.16 },
		offset = { 0, -0.08, -0.5 },
		color = "light",
	},
	{
		name = "Rabo",
		target = "LowerTorso",
		kind = "ellipsoid",
		size = { 0.42, 1.3, 0.62 },
		offset = { 0, 0.15, 0.72 },
		color = "light",
	},
}

-- Lighter back patch, seen from behind all the time (not on a bear with a
-- backpack: the backpack is the back).
local BACK: PartSpec = {
	name = "Costas",
	target = "UpperTorso",
	kind = "ellipsoid",
	size = { 0.6, 0.62, 0.14 },
	offset = { 0, -0.05, 0.5 },
	color = "light",
}

local EXTRA: { [string]: { PartSpec } } = {
	bone = {
		{
			name = "BoneCopa",
			target = "Head",
			kind = "cylV",
			size = { 0.9, 0.2, 0.9 },
			offset = { 0, 0.44, 0 },
			color = "accent",
		},
		{
			name = "BoneAba",
			target = "Head",
			kind = "block",
			size = { 0.8, 0.06, 0.46 },
			offset = { 0, 0.36, -0.6 },
			color = "accent",
		},
	},
	bolsa = {
		{
			name = "Bolsa",
			target = "UpperTorso",
			kind = "block",
			size = { 0.18, 0.36, 0.62 },
			offset = { 0.6, -0.25, 0 },
			color = "white",
		},
		-- Red heart on the outer face (two round lobes + a turned square).
		{
			name = "CoracaoE",
			target = "UpperTorso",
			kind = "ellipsoid",
			size = { 0.03, 0.12, 0.17 },
			offset = { 0.7, -0.2, -0.07 },
			color = "red",
		},
		{
			name = "CoracaoD",
			target = "UpperTorso",
			kind = "ellipsoid",
			size = { 0.03, 0.12, 0.17 },
			offset = { 0.7, -0.2, 0.07 },
			color = "red",
		},
		{
			name = "CoracaoPonta",
			target = "UpperTorso",
			kind = "block",
			size = { 0.025, 0.1, 0.16 },
			offset = { 0.7, -0.27, 0 },
			color = "red",
			rotX = 45,
		},
	},
	faixa = {
		{
			name = "Faixa",
			target = "Head",
			kind = "cylV",
			size = { 1.06, 0.16, 1.06 },
			offset = { 0, 0.26, 0 },
			color = "accent",
		},
		{
			name = "FaixaListra",
			target = "Head",
			kind = "cylV",
			size = { 1.08, 0.05, 1.08 },
			offset = { 0, 0.26, 0 },
			color = "red",
		},
	},
	mochila = {
		{
			name = "Mochila",
			target = "UpperTorso",
			kind = "block",
			size = { 0.68, 0.76, 0.42 },
			offset = { 0, -0.02, 0.68 },
			color = "accent",
		},
		{
			name = "Lanterna",
			target = "UpperTorso",
			kind = "cylX",
			size = { 0.24, 0.12, 0.2 },
			offset = { 0.44, 0.24, 0.7 },
			color = "grey",
		},
	},
	apito = {
		{
			name = "Cordao",
			target = "UpperTorso",
			kind = "block",
			size = { 0.52, 0.03, 0.03 },
			offset = { 0, 0.44, -0.52 },
			color = "white",
		},
		{
			name = "Apito",
			target = "UpperTorso",
			kind = "block",
			size = { 0.12, 0.08, 0.22 },
			offset = { 0, 0.3, -0.6 },
			color = "accent",
		},
	},
}

function Bears.costume(bear: Bear): { PartSpec }
	local out = table.clone(BASE)
	if bear.accessory ~= "mochila" then
		table.insert(out, BACK)
	end
	for _, spec in EXTRA[bear.accessory] or {} do
		table.insert(out, spec)
	end
	return out
end

local FIXED: { [string]: { number } } = {
	dark = { 30, 24, 22 },
	white = { 245, 245, 245 },
	red = { 205, 35, 40 },
	grey = { 120, 120, 125 },
}

function Bears.rgbOf(bear: Bear, key: string): { number }
	if key == "fur" then
		return bear.fur
	elseif key == "light" then
		return bear.light
	elseif key == "accent" then
		return bear.accent
	end
	return FIXED[key] or FIXED.grey
end

function Bears.colorOf(bear: Bear, key: string): Color3
	local c = Bears.rgbOf(bear, key)
	return Color3.fromRGB(c[1], c[2], c[3])
end

return Bears
