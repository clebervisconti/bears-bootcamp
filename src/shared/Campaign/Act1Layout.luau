--!strict
--[[
	Act 1 "A Escola" greybox layout (scope §12). Pure data in local (x, z)
	studs; Act1Builder adds the origin (0, 0, 1400). East (+x) is forward.

	Descanso0 -> Corredor A (artes, sala 2, banheiro) -> Secretaria -> Corredor B
	-> Descanso1 "Sala dos professores" -> Corredor leste (biblioteca) -> Cantina
	(cozinha N, pátio interno S, porta de enrolar L) -> Corredor oeste
	-> Descanso2 "Enfermaria" -> Pátio (zeladoria S/O, casa do gerador N/L,
	entradas de onda O, N, S) -> Portão dos fundos -> Zona de saída.
]]

-- Same shape as Greybox.Rect (kept local so this data module has no requires).
export type Rect = {
	id: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	kind: string,
	chapter: number,
}

local function rect(
	id: string,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	kind: string,
	chapter: number
): Rect
	return { id = id, x0 = x0, z0 = z0, x1 = x1, z1 = z1, kind = kind, chapter = chapter }
end

export type Point = { x: number, z: number, chapter: number, kind: string, entrance: string? }
export type Objective = {
	id: string,
	chapter: number,
	tipo: string,
	textKey: string,
	x: number,
	z: number,
	zone: string?, -- rectangle id for "chegar"/"resistir" zones
	rest: boolean?, -- final objective: close the next rest room door
	exit: boolean?, -- final objective: everyone in the exit zone
	climax: boolean?, -- using this starts the cantina climax
	finale: boolean?, -- using this starts the generator finale
	needs: string?, -- item that must be carried to use this
	objectText: string?,
	spots: string?, -- Layout.Spots list: the thing is placed at one of them per run
	count: number?, -- "coletar": how many to find
	opens: string?, -- "grade": using this opens the corridor grade
	slow: boolean?, -- carrying this item slows the bear
}
export type Spot = { x: number, z: number, room: string }
export type Door = {
	id: string,
	rect: string,
	room: string,
	side: string, -- "entrada" | "saida"
	chapter: number,
}

local Layout = {}

Layout.Origin = { x = 0, y = 0, z = 1400 }
Layout.WallHeight = 16
Layout.DoorHeight = 8
Layout.MarkerSpacing = 24
Layout.Chapters = 3

Layout.Rects = {
	-- Chapter 1
	rect("Descanso0", 0, -18, 48, 18, "descanso", 1),
	rect("P0", 48, -3, 50, 3, "porta", 1),
	rect("CorredorA", 50, -6, 146, 6, "corredor", 1),
	rect("PArtes", 68, -8, 76, -6, "porta", 1),
	rect("Artes", 60, -32, 84, -8, "sala", 1),
	rect("PSala2", 104, 6, 112, 8, "porta", 1),
	rect("Sala2", 96, 8, 120, 32, "sala", 1),
	rect("PBanheiro", 128, -8, 134, -6, "porta", 1),
	rect("Banheiro", 124, -24, 140, -8, "sala", 1),
	rect("Secretaria", 146, -10, 170, 10, "sala", 1),
	rect("CorredorB", 170, -6, 230, 6, "corredor", 1),
	rect("P1e", 230, -3, 232, 3, "porta", 1),
	rect("Descanso1", 232, -10, 256, 10, "descanso", 2),
	-- Chapter 2
	rect("P1s", 256, -3, 258, 3, "porta", 2),
	rect("CorredorLeste", 258, -6, 398, 6, "corredor", 2),
	rect("PBib1", 304, -8, 312, -6, "porta", 2),
	rect("PBib2", 328, -8, 336, -6, "porta", 2),
	rect("Biblioteca", 300, -40, 340, -8, "sala", 2),
	rect("Cantina", 398, -24, 462, 24, "sala", 2),
	rect("PCozinha", 426, -26, 434, -24, "porta", 2),
	rect("Cozinha", 418, -50, 442, -26, "sala", 2),
	rect("PPatioInt", 426, 24, 434, 26, "porta", 2),
	rect("PatioInterno", 418, 26, 442, 50, "sala", 2),
	rect("PEnrolar", 462, -6, 464, 6, "porta", 2),
	rect("CorredorOeste", 464, -6, 584, 6, "corredor", 2),
	rect("P2e", 584, -3, 586, 3, "porta", 2),
	rect("Descanso2", 586, -10, 610, 10, "descanso", 3),
	-- Chapter 3
	rect("P2s", 610, -3, 612, 3, "porta", 3),
	rect("Patio", 612, -50, 732, 50, "patio", 3),
	rect("PZeladoria", 626, 50, 634, 52, "porta", 3),
	rect("Zeladoria", 620, 52, 640, 68, "sala", 3),
	-- Cycle 5 item 10: the generator shed is wider (24 studs) and its whole
	-- yard side is open (it touches the courtyard, no door), so the finale is
	-- played in the open and the camera has room.
	rect("CasaGerador", 700, -66, 724, -50, "sala", 3),
	rect("EntradaO", 596, 30, 612, 42, "entrada", 3),
	rect("EntradaN", 650, -66, 662, -50, "entrada", 3),
	rect("EntradaS", 690, 50, 702, 66, "entrada", 3),
	rect("PPortao", 732, -8, 734, 8, "porta", 3),
	rect("Saida", 734, -12, 758, 12, "saida", 3),
} :: { Rect }

-- Rest rooms: Capitulo = the chapter that starts in that room.
Layout.RestRooms = {
	{ room = "Descanso0", chapter = 1, nameKey = "RoomCamp" },
	{ room = "Descanso1", chapter = 2, nameKey = "RoomTeachers" },
	{ room = "Descanso2", chapter = 3, nameKey = "RoomNurse" },
}

Layout.Doors = {
	{ id = "D0s", rect = "P0", room = "Descanso0", side = "saida", chapter = 1 },
	{ id = "D1e", rect = "P1e", room = "Descanso1", side = "entrada", chapter = 2 },
	{ id = "D1s", rect = "P1s", room = "Descanso1", side = "saida", chapter = 2 },
	{ id = "D2e", rect = "P2e", room = "Descanso2", side = "entrada", chapter = 3 },
	{ id = "D2s", rect = "P2s", room = "Descanso2", side = "saida", chapter = 3 },
} :: { Door }

Layout.ExitZone = "Saida"

-- Main path per chapter (for Marco markers every 24 studs).
Layout.Routes = {
	{ { 24, 0 }, { 158, 0 }, { 244, 0 } },
	{ { 244, 0 }, { 430, 0 }, { 598, 0 } },
	{ { 598, 0 }, { 672, 0 }, { 746, 0 } },
}

-- One objective at a time, in this order.
Layout.Objectives = {
	{
		id = "lanterna",
		chapter = 1,
		tipo = "pegar",
		textKey = "ObjLanterna",
		x = 72,
		z = -24,
		objectText = "ItemLantern",
	},
	-- Cycle 5 item 5: the power is out at the corridor grade. Two fuses in
	-- side rooms (spots vary each run, only rooms the variant left open),
	-- then the panel next to the grade opens it.
	{
		id = "fusiveis",
		chapter = 1,
		tipo = "coletar",
		textKey = "ObjFusiveis",
		x = 136,
		z = 0,
		spots = "fusivel",
		count = 2,
		objectText = "ItemFuse",
	},
	{
		id = "painel",
		chapter = 1,
		tipo = "usar",
		textKey = "ObjPainel",
		x = 140,
		z = 5.3,
		opens = "grade",
		objectText = "ThingPanel",
	},
	{
		id = "radio",
		chapter = 1,
		tipo = "usar",
		textKey = "ObjRadio",
		x = 164,
		z = -7,
		objectText = "ThingRadio",
	},
	{
		id = "professores",
		chapter = 1,
		tipo = "chegar",
		textKey = "ObjProfessores",
		x = 244,
		z = 0,
		zone = "Descanso1",
		rest = true,
	},
	{
		id = "cantina",
		chapter = 2,
		tipo = "chegar",
		textKey = "ObjCantina",
		x = 410,
		z = 0,
		zone = "Cantina",
	},
	-- The shutter button needs the cantina key (biblioteca, cozinha or the
	-- inner yard; varies each run).
	{
		id = "chave",
		chapter = 2,
		tipo = "coletar",
		textKey = "ObjChave",
		x = 446,
		z = 10,
		spots = "chave",
		count = 1,
		objectText = "ItemKey",
	},
	{
		id = "botao",
		chapter = 2,
		tipo = "usar",
		textKey = "ObjBotao",
		x = 460.6,
		z = -12,
		climax = true,
		objectText = "ThingButton",
	},
	{
		id = "porta",
		chapter = 2,
		tipo = "resistir",
		textKey = "ObjPorta",
		x = 430,
		z = 0,
		zone = "Cantina",
	},
	{
		id = "enfermaria",
		chapter = 2,
		tipo = "chegar",
		textKey = "ObjEnfermaria",
		x = 598,
		z = 0,
		zone = "Descanso2",
		rest = true,
	},
	{
		id = "manivela",
		chapter = 3,
		tipo = "pegar",
		textKey = "ObjManivela",
		x = 630,
		z = 62,
		objectText = "ItemCrank",
	},
	-- The generator has no fuel: one can in the courtyard or the janitor's
	-- room (varies), carried by a bear (walks slower), poured in.
	{
		id = "galao",
		chapter = 3,
		tipo = "pegar",
		textKey = "ObjGalao",
		x = 618,
		z = -44,
		spots = "galao",
		slow = true,
		objectText = "ItemFuel",
	},
	{
		id = "abastecer",
		chapter = 3,
		tipo = "usar",
		textKey = "ObjAbastecer",
		x = 717.5,
		z = -58,
		needs = "galao",
		objectText = "ThingFuelCap",
	},
	{
		id = "gerador",
		chapter = 3,
		tipo = "usar",
		textKey = "ObjGerador",
		x = 712,
		z = -60,
		finale = true,
		needs = "manivela",
		objectText = "ThingGenerator",
	},
	{
		id = "patio",
		chapter = 3,
		tipo = "resistir",
		textKey = "ObjPatio",
		x = 672,
		z = 0,
		zone = "Patio",
	},
	{
		id = "portao",
		chapter = 3,
		tipo = "chegar",
		textKey = "ObjPortao",
		x = 746,
		z = 0,
		zone = "Saida",
		exit = true,
	},
} :: { Objective }

local function p(x: number, z: number, chapter: number, kind: string, entrance: string?): Point
	return { x = x, z = z, chapter = chapter, kind = kind, entrance = entrance }
end

Layout.ZombiePoints = {
	-- Chapter 1: 6 wanderers in side rooms, 3 horde points behind the route.
	p(64, -28, 1, "errante"),
	p(80, -12, 1, "errante"),
	p(100, 28, 1, "errante"),
	p(116, 12, 1, "errante"),
	p(132, -20, 1, "errante"),
	p(166, 7, 1, "errante"),
	p(56, 0, 1, "bando"),
	p(136, -16, 1, "bando"),
	p(108, 26, 1, "bando"),
	-- Chapter 2: 8 wanderers, 4 hordes, 2 climax entrances (kitchen N, inner yard S).
	p(290, 0, 2, "errante"),
	p(370, 0, 2, "errante"),
	p(306, -34, 2, "errante"),
	p(334, -14, 2, "errante"),
	p(404, -20, 2, "errante"),
	p(456, 20, 2, "errante"),
	p(500, 0, 2, "errante"),
	p(560, 0, 2, "errante"),
	p(436, -34, 2, "errante"),
	p(424, 32, 2, "errante"),
	p(264, 0, 2, "bando"),
	p(320, -36, 2, "bando"),
	p(412, -20, 2, "bando"),
	p(474, 0, 2, "bando"),
	p(430, -44, 2, "onda", "N"),
	p(430, 44, 2, "onda", "S"),
	-- Chapter 3: 6 wanderers, 3 wave entrances with 3 points each, 3 horde points.
	p(620, -44, 3, "errante"),
	p(726, -44, 3, "errante"),
	p(726, 44, 3, "errante"),
	p(660, 44, 3, "errante"),
	p(636, 64, 3, "errante"),
	p(700, -20, 3, "errante"),
	p(600, 34, 3, "onda", "O"),
	p(604, 39, 3, "onda", "O"),
	p(608, 34, 3, "onda", "O"),
	p(652, -62, 3, "onda", "N"),
	p(656, -57, 3, "onda", "N"),
	p(660, -62, 3, "onda", "N"),
	p(692, 62, 3, "onda", "S"),
	p(696, 57, 3, "onda", "S"),
	p(700, 62, 3, "onda", "S"),
	p(606, 40, 3, "bando"),
	p(656, -64, 3, "bando"),
	p(696, 64, 3, "bando"),
} :: { Point }

Layout.ItemPoints = {
	p(60, 4, 1, "municao"),
	p(90, -4, 1, "cura"),
	p(120, 4, 1, "arremesso"),
	p(78, -30, 1, "municao"),
	p(100, 30, 1, "cura"),
	p(138, -20, 1, "arremesso"),
	p(150, 8, 1, "municao"),
	p(200, 4, 1, "cura"),
	p(270, 4, 2, "municao"),
	p(330, -4, 2, "cura"),
	p(310, -30, 2, "arremesso"),
	p(338, -36, 2, "municao"),
	p(380, 4, 2, "cura"),
	p(410, 20, 2, "arremesso"),
	p(450, -20, 2, "municao"),
	p(480, 4, 2, "cura"),
	p(530, -4, 2, "arremesso"),
	p(570, 4, 2, "municao"),
	p(620, -40, 3, "municao"),
	p(640, -20, 3, "cura"),
	p(660, 30, 3, "arremesso"),
	p(680, -40, 3, "municao"),
	p(700, 40, 3, "cura"),
	p(720, -30, 3, "arremesso"),
	p(628, 64, 3, "municao"),
	p(708, -56, 3, "cura"),
	p(650, 6, 3, "arremesso"),
	p(690, -6, 3, "municao"),
	p(720, 20, 3, "cura"),
	p(630, 20, 3, "arremesso"),
} :: { Point }

-- Where bears appear in each rest room, and the rescue beds.
export type Crate = {
	x: number,
	z: number,
	chapter: number,
	fixed: string?,
	amount: number?,
	group: boolean?,
}

Layout.Spawns = {
	Descanso0 = { { 12, -8 }, { 12, 0 }, { 12, 8 }, { 20, -4 }, { 20, 4 } },
	Descanso1 = { { 238, 3 }, { 242, 3 }, { 246, 3 }, { 250, 3 }, { 244, 6 } },
	Descanso2 = { { 592, 3 }, { 596, 3 }, { 600, 3 }, { 604, 3 }, { 598, 6 } },
} :: { [string]: { { number } } }
Layout.Beds = {
	Descanso1 = { { 236, -7.5 }, { 240.5, -7.5 }, { 245, -7.5 }, { 249.5, -7.5 }, { 254, -7.5 } },
	Descanso2 = { { 590, -7.5 }, { 594.5, -7.5 }, { 599, -7.5 }, { 603.5, -7.5 }, { 608, -7.5 } },
} :: { [string]: { { number } } }

-- Chests: rest-room build tables (6 wood, shared), the room-2 chest,
-- the cantina counter (6 wood for the climax), four courtyard chests.
Layout.Crates = {
	{ x = 40, z = 14, chapter = 1, fixed = "Wood", amount = 6, group = true },
	{ x = 110, z = 20, chapter = 1 },
	{ x = 250, z = 7, chapter = 2, fixed = "Wood", amount = 6, group = true },
	-- Cycle 6 B17: was 430,-18, right in front of the kitchen doorway.
	{ x = 442, z = -18, chapter = 2, fixed = "Wood", amount = 6, group = true },
	{ x = 604, z = 7, chapter = 3, fixed = "Wood", amount = 6, group = true },
	{ x = 640, z = -30, chapter = 3, group = true },
	{ x = 700, z = 30, chapter = 3, group = true },
	{ x = 650, z = 40, chapter = 3, group = true },
	{ x = 710, z = -30, chapter = 3, group = true },
} :: { Crate }

-- Where the varying objective things can be (cycle 5 item 5). One spot
-- per room; the picker never uses a room the variants made unreachable.
Layout.Spots = {
	fusivel = {
		{ x = 63, z = -14, room = "Artes" },
		{ x = 116, z = 28, room = "Sala2" },
		{ x = 136, z = -12, room = "Banheiro" },
	},
	chave = {
		{ x = 320, z = -32, room = "Biblioteca" },
		{ x = 421, z = -36, room = "Cozinha" },
		{ x = 422, z = 46, room = "PatioInterno" },
	},
	galao = {
		{ x = 618, z = -44, room = "Patio" },
		{ x = 728, z = 46, room = "Patio" },
		{ x = 637, z = 56, room = "Zeladoria" },
	},
} :: { [string]: { Spot } }

-- Courtyard path lights (cycle 5 item 9), off the routes and wave paths.
Layout.PathLights = {
	{ 622, 12 },
	{ 634, 40 },
	{ 662, -10 },
	{ 690, -32 },
	{ 718, -44 },
	{ 724, 8 },
}

-- Corridor A grade (power out) between the bathroom door and the office.
Layout.Grade = { x = 143, z0 = -6, z1 = 6, chapter = 1 }

-- Free ammo boxes (cycle 5 item 4, AmmoRule). kind "rest": one use per bear
-- per chapter; "refresh": comes back at every prep / finale pause.
Layout.AmmoBoxes = {
	{ id = "CaixaDescanso0", x = 40, z = -14, chapter = 1, kind = "rest", room = "Descanso0" },
	{ id = "CaixaDescanso1", x = 241, z = 8.5, chapter = 2, kind = "rest", room = "Descanso1" },
	{ id = "CaixaDescanso2", x = 595, z = 8.5, chapter = 3, kind = "rest", room = "Descanso2" },
	{ id = "CaixaCantina", x = 401, z = 12, chapter = 2, kind = "refresh", room = "Cantina" },
	{ id = "CaixaPatio", x = 724, z = -44, chapter = 3, kind = "refresh", room = "Patio" },
}

-- Shop desks: only rest rooms 1 and 2 (the camp room shop is closed).
Layout.Shops = { { x = 236, z = 7 }, { x = 590, z = 7 } }

-- Fixed cover in the courtyard: two planters and the campfire stage.
Layout.Cover = {
	{ x = 646, z = -20, sx = 16, sy = 3, sz = 4, name = "Canteiro" },
	{ x = 700, z = -14, sx = 16, sy = 3, sz = 4, name = "Canteiro" },
	{ x = 672, z = 28, sx = 20, sy = 2, sz = 12, name = "PalcoFogueira" },
}

-- Variants: one option is picked at chapter start.
Layout.Variants = {
	{ id = "banheiro", chapter = 1, options = 2, rect = "PBanheiro", lockKind = "boundary" },
	{ id = "biblioteca", chapter = 2, options = 2, rect = "PBib2", lockKind = "tables" },
}

-- Director settings per chapter. roomGroup: wanderers waiting in each
-- reachable side room at chapter start (DirectorRule.roomGroupSize scales
-- it by bears). Chapter 1 stays gentle: no director hordes, 1-2 per room.
Layout.Director = {
	{ maxWanderers = 6, hordes = false, roomGroup = 1 },
	{ maxWanderers = 12, hordes = true, roomGroup = 2 },
	{ maxWanderers = 12, hordes = true, roomGroup = 2 },
}

function Layout.rect(id: string): Rect?
	for _, r in Layout.Rects do
		if r.id == id then
			return r
		end
	end
	return nil
end

function Layout.objectivesFor(chapter: number): { Objective }
	local list = {}
	for _, o in Layout.Objectives do
		if o.chapter == chapter then
			table.insert(list, o)
		end
	end
	return list
end

return Layout
