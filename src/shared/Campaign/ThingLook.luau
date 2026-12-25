--!strict
--[[
	How each objective and pickup looks (cycle 5 item 6). Pure data,
	Lune-tested; the server's Campaign/ThingLooks builds it. Each thing is a
	few original parts welded to its main part (so carried things stay
	whole), with a soft small PointLight instead of a glowing Neon block.

	Offsets and sizes are studs, relative to the main part. rot = degrees
	{x, y, z}. shape: "block" | "ball" | "cyl" (Roblox cylinder, axis X; use
	rot {0, 0, 90} to stand it up). Only tiny parts (lens, LED) may be Neon.
]]

local ThingLook = {}

export type Piece = {
	name: string,
	shape: string,
	size: { number },
	at: { number },
	rot: { number }?,
	color: { number },
	material: string?,
	transparency: number?,
}

export type Look = {
	body: { size: { number }, color: { number }, material: string, shape: string? },
	pieces: { Piece },
	light: { color: { number }, range: number, brightness: number }?,
}

local function c(r: number, g: number, b: number): { number }
	return { r, g, b }
end

local RED = c(205, 40, 50)
local GOLD = c(225, 185, 70)
local STEEL = c(150, 152, 158)
local DARK = c(40, 40, 44)

local function heart(x: number, y: number, z: number, s: number, faceZ: number): { Piece }
	-- Two lobes and a turned square, in the X-Y plane, facing -Z or +Z.
	return {
		{
			name = "CoracaoE",
			shape = "ball",
			size = { s, s, 0.06 },
			at = { x - s * 0.3, y + s * 0.15, z + faceZ },
			color = RED,
		},
		{
			name = "CoracaoD",
			shape = "ball",
			size = { s, s, 0.06 },
			at = { x + s * 0.3, y + s * 0.15, z + faceZ },
			color = RED,
		},
		{
			name = "CoracaoPonta",
			shape = "block",
			size = { s * 0.75, s * 0.75, 0.05 },
			at = { x, y - s * 0.2, z + faceZ },
			rot = { 0, 0, 45 },
			color = RED,
		},
	}
end

local function join(a: { Piece }, b: { Piece }): { Piece }
	local out = table.clone(a)
	for _, p in b do
		table.insert(out, p)
	end
	return out
end

ThingLook.Looks = {
	lanterna = {
		body = { size = { 1, 1, 2 }, color = c(60, 62, 68), material = "Metal" },
		pieces = {
			{
				name = "Lente",
				shape = "cyl",
				size = { 0.12, 1.1, 1.1 },
				at = { 0, 0, -1.04 },
				rot = { 0, 90, 0 },
				color = c(255, 240, 190),
				material = "Neon",
			},
			{
				name = "AlcaE",
				shape = "block",
				size = { 0.18, 0.6, 0.18 },
				at = { 0, 0.75, -0.5 },
				color = DARK,
			},
			{
				name = "AlcaD",
				shape = "block",
				size = { 0.18, 0.6, 0.18 },
				at = { 0, 0.75, 0.5 },
				color = DARK,
			},
			{
				name = "Alca",
				shape = "block",
				size = { 0.18, 0.18, 1.2 },
				at = { 0, 1.05, 0 },
				color = DARK,
			},
			{
				name = "Faixa",
				shape = "block",
				size = { 1.04, 0.2, 1.04 },
				at = { 0, 0, 0.4 },
				color = c(240, 196, 40),
			},
		},
		light = { color = c(255, 230, 160), range = 6, brightness = 0.6 },
	},
	radio = {
		body = { size = { 2, 1.4, 1.2 }, color = c(110, 78, 52), material = "Wood" },
		pieces = {
			{
				name = "Alto",
				shape = "block",
				size = { 0.9, 0.9, 0.05 },
				at = { -0.45, 0, -0.62 },
				color = DARK,
				material = "Fabric",
			},
			{
				name = "Dial",
				shape = "cyl",
				size = { 0.08, 0.45, 0.45 },
				at = { 0.55, 0.2, -0.63 },
				rot = { 0, 90, 0 },
				color = c(235, 225, 200),
			},
			{
				name = "Antena",
				shape = "block",
				size = { 0.07, 2.4, 0.07 },
				at = { 0.75, 1.8, 0.3 },
				rot = { 0, 0, -15 },
				color = STEEL,
				material = "Metal",
			},
			{
				name = "PontaAntena",
				shape = "ball",
				size = { 0.18, 0.18, 0.18 },
				at = { 1.06, 2.95, 0.3 },
				color = STEEL,
			},
			{
				name = "Led",
				shape = "ball",
				size = { 0.14, 0.14, 0.14 },
				at = { 0.55, -0.35, -0.63 },
				color = c(255, 80, 60),
				material = "Neon",
			},
		},
		light = { color = c(255, 170, 120), range = 6, brightness = 0.5 },
	},
	fusivel = {
		body = { size = { 0.45, 0.8, 0.45 }, color = c(240, 175, 60), material = "Glass" },
		pieces = {
			{
				name = "TampaCima",
				shape = "cyl",
				size = { 0.18, 0.55, 0.55 },
				at = { 0, 0.48, 0 },
				rot = { 0, 0, 90 },
				color = STEEL,
				material = "Metal",
			},
			{
				name = "TampaBaixo",
				shape = "cyl",
				size = { 0.18, 0.55, 0.55 },
				at = { 0, -0.48, 0 },
				rot = { 0, 0, 90 },
				color = STEEL,
				material = "Metal",
			},
			{
				name = "Fio",
				shape = "block",
				size = { 0.06, 0.7, 0.06 },
				at = { 0, 0, 0 },
				color = c(90, 60, 30),
			},
		},
		light = { color = c(255, 200, 110), range = 6, brightness = 0.7 },
	},
	painel = {
		body = { size = { 2, 2.6, 0.5 }, color = c(120, 124, 130), material = "Metal" },
		pieces = {
			{
				name = "Porta",
				shape = "block",
				size = { 1.7, 2.3, 0.06 },
				at = { 0, 0, -0.27 },
				color = c(150, 154, 160),
				material = "Metal",
			},
			{
				name = "EncaixeE",
				shape = "block",
				size = { 0.32, 0.7, 0.06 },
				at = { -0.4, 0.35, -0.31 },
				color = DARK,
			},
			{
				name = "EncaixeD",
				shape = "block",
				size = { 0.32, 0.7, 0.06 },
				at = { 0.4, 0.35, -0.31 },
				color = DARK,
			},
			{
				name = "Raio",
				shape = "block",
				size = { 0.12, 0.5, 0.05 },
				at = { 0, -0.5, -0.31 },
				rot = { 0, 0, 25 },
				color = c(240, 196, 40),
			},
			{
				name = "Lampada",
				shape = "ball",
				size = { 0.25, 0.25, 0.25 },
				at = { 0.65, -0.9, -0.33 },
				color = c(220, 50, 40),
				material = "Neon",
			},
		},
		light = { color = c(255, 120, 90), range = 5, brightness = 0.5 },
	},
	chave = {
		body = { size = { 0.9, 0.12, 0.14 }, color = GOLD, material = "Metal" },
		pieces = {
			{
				name = "Argola",
				shape = "cyl",
				size = { 0.1, 0.55, 0.55 },
				at = { -0.62, 0, 0 },
				rot = { 0, 0, 90 },
				color = GOLD,
				material = "Metal",
			},
			{
				name = "Dente1",
				shape = "block",
				size = { 0.12, 0.12, 0.22 },
				at = { 0.32, 0, 0.14 },
				color = GOLD,
				material = "Metal",
			},
			{
				name = "Dente2",
				shape = "block",
				size = { 0.12, 0.12, 0.15 },
				at = { 0.12, 0, 0.11 },
				color = GOLD,
				material = "Metal",
			},
			{
				name = "Etiqueta",
				shape = "block",
				size = { 0.35, 0.05, 0.22 },
				at = { -1.0, 0, 0.05 },
				rot = { 0, 20, 0 },
				color = RED,
			},
		},
		light = { color = c(255, 215, 120), range = 6, brightness = 0.7 },
	},
	manivela = {
		body = { size = { 0.25, 0.25, 1.8 }, color = STEEL, material = "Metal" },
		pieces = {
			{
				name = "Braco",
				shape = "block",
				size = { 0.22, 1.0, 0.22 },
				at = { 0, 0.4, 0.9 },
				color = STEEL,
				material = "Metal",
			},
			{
				name = "Pegador",
				shape = "cyl",
				size = { 0.6, 0.26, 0.26 },
				at = { 0.3, 0.85, 0.9 },
				color = RED,
			},
			{
				name = "Ponta",
				shape = "block",
				size = { 0.3, 0.3, 0.2 },
				at = { 0, 0, -0.95 },
				color = DARK,
			},
		},
		light = { color = c(255, 220, 160), range = 5, brightness = 0.5 },
	},
	galao = {
		body = { size = { 1.2, 1.5, 0.75 }, color = c(200, 40, 40), material = "SmoothPlastic" },
		pieces = {
			{
				name = "Alca",
				shape = "block",
				size = { 0.8, 0.16, 0.2 },
				at = { -0.1, 1.0, 0 },
				color = c(170, 30, 30),
			},
			{
				name = "AlcaE",
				shape = "block",
				size = { 0.14, 0.3, 0.2 },
				at = { -0.45, 0.85, 0 },
				color = c(170, 30, 30),
			},
			{
				name = "AlcaD",
				shape = "block",
				size = { 0.14, 0.3, 0.2 },
				at = { 0.25, 0.85, 0 },
				color = c(170, 30, 30),
			},
			{
				name = "Bico",
				shape = "cyl",
				size = { 0.45, 0.24, 0.24 },
				at = { 0.52, 0.92, 0 },
				rot = { 0, 0, 45 },
				color = c(240, 196, 40),
			},
			{
				name = "Rotulo",
				shape = "block",
				size = { 0.7, 0.7, 0.05 },
				at = { 0, -0.15, -0.39 },
				color = c(150, 25, 25),
			},
		},
		light = { color = c(255, 150, 120), range = 6, brightness = 0.6 },
	},
	abastecer = {
		body = { size = { 0.9, 0.9, 0.9 }, color = c(70, 82, 58), material = "Metal" },
		pieces = {
			{
				name = "Tampa",
				shape = "cyl",
				size = { 0.25, 0.7, 0.7 },
				at = { 0, 0.55, 0 },
				rot = { 0, 0, 90 },
				color = c(240, 196, 40),
			},
			{
				name = "Cano",
				shape = "block",
				size = { 1.4, 0.3, 0.3 },
				at = { 0.9, -0.2, -0.6 },
				rot = { 0, 35, 0 },
				color = DARK,
				material = "Metal",
			},
		},
		light = { color = c(255, 210, 120), range = 5, brightness = 0.5 },
	},
	gerador = {
		body = { size = { 6, 4.2, 3.6 }, color = c(72, 84, 60), material = "Metal" },
		pieces = {
			{
				name = "Base",
				shape = "block",
				size = { 6.4, 0.4, 4 },
				at = { 0, -1.9, 0 },
				color = DARK,
				material = "Metal",
			},
			{
				name = "Grade",
				shape = "block",
				size = { 2.4, 2, 0.06 },
				at = { -1.3, 0.2, -1.83 },
				color = DARK,
				material = "DiamondPlate",
			},
			{
				name = "Escape",
				shape = "cyl",
				size = { 1.8, 0.45, 0.45 },
				at = { 2.3, 2.9, 1.1 },
				rot = { 0, 0, 90 },
				color = c(90, 90, 92),
				material = "Metal",
			},
			{
				name = "Caixa",
				shape = "block",
				size = { 1.4, 1, 0.3 },
				at = { 1.6, 0.6, -1.95 },
				color = c(120, 124, 130),
				material = "Metal",
			},
			{
				name = "Luz",
				shape = "ball",
				size = { 0.25, 0.25, 0.25 },
				at = { 1.9, 0.8, -2.12 },
				color = c(255, 190, 60),
				material = "Neon",
			},
			{
				name = "Aviso",
				shape = "block",
				size = { 1.6, 0.35, 0.05 },
				at = { -1.3, 1.6, -1.83 },
				color = c(240, 196, 40),
			},
		},
		light = { color = c(255, 200, 120), range = 6, brightness = 0.6 },
	},
	botao = {
		body = { size = { 0.5, 1.8, 1.4 }, color = c(120, 124, 130), material = "Metal" },
		pieces = {
			{
				name = "Aro",
				shape = "cyl",
				size = { 0.1, 0.95, 0.95 },
				at = { -0.28, 0.2, 0 },
				color = c(240, 196, 40),
			},
			{
				name = "Botao",
				shape = "cyl",
				size = { 0.35, 0.7, 0.7 },
				at = { -0.4, 0.2, 0 },
				color = RED,
			},
			{
				name = "Seta",
				shape = "block",
				size = { 0.05, 0.5, 0.12 },
				at = { -0.27, -0.55, 0 },
				color = c(245, 245, 245),
			},
		},
		light = { color = c(255, 120, 100), range = 5, brightness = 0.5 },
	},
	Kit = {
		body = { size = { 1.4, 0.9, 0.7 }, color = c(242, 242, 238), material = "Fabric" },
		pieces = join({
			{
				name = "Alca",
				shape = "block",
				size = { 0.7, 0.14, 0.14 },
				at = { 0, 0.6, 0 },
				color = c(200, 200, 196),
			},
			{
				name = "Fecho",
				shape = "block",
				size = { 1.42, 0.08, 0.72 },
				at = { 0, 0.3, 0 },
				color = c(200, 200, 196),
			},
		}, heart(0, -0.05, 0, 0.3, -0.37)),
		light = { color = c(255, 150, 150), range = 5, brightness = 0.5 },
	},
	Suco = {
		body = { size = { 0.6, 0.95, 0.4 }, color = c(245, 150, 60), material = "SmoothPlastic" },
		pieces = {
			{
				name = "Canudo",
				shape = "block",
				size = { 0.07, 0.5, 0.07 },
				at = { 0.15, 0.7, 0 },
				rot = { 0, 0, -12 },
				color = c(245, 245, 245),
			},
			{
				name = "Rotulo",
				shape = "block",
				size = { 0.5, 0.4, 0.05 },
				at = { 0, 0, -0.22 },
				color = c(250, 220, 90),
			},
			{
				name = "Fruta",
				shape = "ball",
				size = { 0.2, 0.2, 0.05 },
				at = { 0, 0, -0.25 },
				color = c(220, 60, 60),
			},
		},
		light = { color = c(255, 190, 120), range = 5, brightness = 0.5 },
	},
	Apito = {
		body = {
			size = { 0.8, 0.45, 0.45 },
			color = c(40, 100, 210),
			material = "SmoothPlastic",
			shape = "cyl",
		},
		pieces = {
			{
				name = "Bocal",
				shape = "block",
				size = { 0.5, 0.22, 0.32 },
				at = { -0.55, 0.1, 0 },
				color = c(40, 100, 210),
			},
			{
				name = "Argola",
				shape = "cyl",
				size = { 0.06, 0.3, 0.3 },
				at = { 0.42, 0, 0 },
				color = STEEL,
				material = "Metal",
			},
			{
				name = "Cordao",
				shape = "block",
				size = { 0.9, 0.04, 0.04 },
				at = { 0.85, -0.1, 0 },
				rot = { 0, 0, -20 },
				color = c(245, 245, 245),
			},
		},
		light = { color = c(140, 180, 255), range = 5, brightness = 0.5 },
	},
	Gosma = {
		body = {
			size = { 0.85, 0.7, 0.7 },
			color = c(90, 210, 90),
			material = "Glass",
			shape = "cyl",
		},
		pieces = {
			{
				name = "Tampa",
				shape = "cyl",
				size = { 0.16, 0.76, 0.76 },
				at = { 0, 0.5, 0 },
				rot = { 0, 0, 90 },
				color = c(150, 120, 90),
			},
			{
				name = "Rotulo",
				shape = "block",
				size = { 0.35, 0.3, 0.05 },
				at = { 0, 0, -0.36 },
				color = c(245, 240, 220),
			},
		},
		light = { color = c(140, 255, 140), range = 5, brightness = 0.5 },
	},
	Espuma = {
		body = {
			size = { 1, 0.45, 0.45 },
			color = c(240, 240, 245),
			material = "Metal",
			shape = "cyl",
		},
		pieces = {
			{
				name = "Faixa",
				shape = "cyl",
				size = { 0.25, 0.47, 0.47 },
				at = { 0, 0, 0 },
				rot = { 0, 0, 90 },
				color = c(60, 140, 230),
			},
			{
				name = "Bico",
				shape = "block",
				size = { 0.16, 0.16, 0.16 },
				at = { 0, 0.58, 0 },
				color = RED,
			},
		},
		light = { color = c(200, 220, 255), range = 5, brightness = 0.5 },
	},
	Despertador = {
		body = {
			size = { 0.35, 0.85, 0.85 },
			color = c(210, 50, 50),
			material = "SmoothPlastic",
			shape = "cyl",
		},
		pieces = {
			{
				name = "Mostrador",
				shape = "cyl",
				size = { 0.05, 0.68, 0.68 },
				at = { -0.2, 0, 0 },
				color = c(250, 250, 245),
			},
			{
				name = "Ponteiro",
				shape = "block",
				size = { 0.04, 0.28, 0.05 },
				at = { -0.23, 0.1, 0 },
				color = DARK,
			},
			{
				name = "SinoE",
				shape = "ball",
				size = { 0.3, 0.3, 0.3 },
				at = { 0, 0.5, -0.25 },
				color = GOLD,
				material = "Metal",
			},
			{
				name = "SinoD",
				shape = "ball",
				size = { 0.3, 0.3, 0.3 },
				at = { 0, 0.5, 0.25 },
				color = GOLD,
				material = "Metal",
			},
		},
		light = { color = c(255, 160, 140), range = 5, brightness = 0.5 },
	},
	Municao = {
		body = { size = { 1, 0.55, 0.7 }, color = c(86, 102, 62), material = "WoodPlanks" },
		pieces = {
			{
				name = "Faixa",
				shape = "block",
				size = { 1.02, 0.14, 0.72 },
				at = { 0, 0, 0 },
				color = c(235, 190, 60),
			},
			{
				name = "Bala1",
				shape = "cyl",
				size = { 0.4, 0.14, 0.14 },
				at = { -0.22, 0.42, 0 },
				rot = { 0, 0, 90 },
				color = c(205, 160, 70),
				material = "Metal",
			},
			{
				name = "Bala2",
				shape = "cyl",
				size = { 0.4, 0.14, 0.14 },
				at = { 0, 0.42, 0 },
				rot = { 0, 0, 90 },
				color = c(205, 160, 70),
				material = "Metal",
			},
			{
				name = "Bala3",
				shape = "cyl",
				size = { 0.4, 0.14, 0.14 },
				at = { 0.22, 0.42, 0 },
				rot = { 0, 0, 90 },
				color = c(205, 160, 70),
				material = "Metal",
			},
		},
		light = { color = c(255, 220, 150), range = 5, brightness = 0.5 },
	},
	Madeira = {
		-- Planks on top of a rest-room build table chest (body untouched: it
		-- is the chest itself; only pieces are added).
		body = { size = { 0, 0, 0 }, color = c(0, 0, 0), material = "" },
		pieces = {
			{
				name = "Tabua1",
				shape = "block",
				size = { 2.6, 0.18, 0.5 },
				at = { 0, 1.6, -0.4 },
				color = c(170, 120, 70),
				material = "WoodPlanks",
			},
			{
				name = "Tabua2",
				shape = "block",
				size = { 2.6, 0.18, 0.5 },
				at = { 0, 1.6, 0.2 },
				rot = { 0, 6, 0 },
				color = c(150, 105, 60),
				material = "WoodPlanks",
			},
			{
				name = "Tabua3",
				shape = "block",
				size = { 2.4, 0.18, 0.5 },
				at = { 0.1, 1.78, -0.1 },
				rot = { 0, -8, 0 },
				color = c(185, 135, 80),
				material = "WoodPlanks",
			},
		},
	},
} :: { [string]: Look }

function ThingLook.get(kind: string): Look?
	return ThingLook.Looks[kind]
end

return ThingLook
