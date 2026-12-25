--!strict
--[[
	Map contract check (E2-S5, ADR-006). Pure: give it a flat list of tagged
	entries ({ tag, attrs }) and the expected objective ids per chapter.
	The server builds the list from CollectionService; the Lune test builds it
	from the declared layout with the same rules the builder uses.
]]

export type Entry = { tag: string, attrs: { [string]: any } }

local TagCheck = {}

local POINT_KINDS = { errante = true, bando = true, chefe = true, onda = true }
local OBJECTIVE_KINDS =
	{ chegar = true, pegar = true, usar = true, resistir = true, coletar = true }
local ITEM_KINDS = { cura = true, arremesso = true, municao = true }

local function count(
	entries: { Entry },
	tag: string,
	pred: (({ [string]: any }) -> boolean)?
): number
	local n = 0
	for _, e in entries do
		if e.tag == tag and (pred == nil or pred(e.attrs)) then
			n += 1
		end
	end
	return n
end

-- Returns a list of human-readable problems (empty = pass).
function TagCheck.run(
	entries: { Entry },
	chapters: number,
	objectives: { [number]: { string } }
): { string }
	local errors: { string } = {}
	local function fail(msg: string)
		table.insert(errors, msg)
	end
	for c = 1, chapters do
		local function inChapter(attrs: { [string]: any }): boolean
			return attrs.Capitulo == c
		end
		if count(entries, "SalaDescanso", inChapter) < 1 then
			fail(string.format("cap %d: sem SalaDescanso", c))
		end
		if
			count(entries, "PortaDescanso", function(a)
				return a.Capitulo == c and a.Lado == "saida"
			end) < 1
		then
			fail(string.format("cap %d: sem PortaDescanso de saida", c))
		end
		if c < chapters then
			if
				count(entries, "PortaDescanso", function(a)
					return a.Capitulo == c + 1 and a.Lado == "entrada"
				end) < 1
			then
				fail(string.format("cap %d: sem PortaDescanso de entrada no fim", c))
			end
		elseif count(entries, "ZonaSaida") < 1 then
			fail(string.format("cap %d: sem ZonaSaida", c))
		end
		local markers = count(entries, "Marco", function(a)
			return a.Capitulo == c and typeof(a.Distancia) == "number"
		end)
		if markers < 5 then
			fail(string.format("cap %d: %d Marco (minimo 5)", c, markers))
		end
		if count(entries, "PontoZumbi", inChapter) < 1 then
			fail(string.format("cap %d: sem PontoZumbi", c))
		end
		for _, id in objectives[c] or {} do
			if
				count(entries, "Objetivo", function(a)
					return a.Capitulo == c and a.ObjetivoId == id
				end) < 1
			then
				fail(string.format("cap %d: falta Objetivo %s", c, id))
			end
		end
	end
	for _, e in entries do
		local a = e.attrs
		if e.tag == "PontoZumbi" and not POINT_KINDS[a.Tipo] then
			fail("PontoZumbi com Tipo invalido: " .. tostring(a.Tipo))
		elseif e.tag == "Objetivo" and not OBJECTIVE_KINDS[a.Tipo] then
			fail("Objetivo com Tipo invalido: " .. tostring(a.Tipo))
		elseif e.tag == "PontoItem" and not ITEM_KINDS[a.Categoria] then
			fail("PontoItem com Categoria invalida: " .. tostring(a.Categoria))
		elseif e.tag == "PortaDescanso" and a.Lado ~= "entrada" and a.Lado ~= "saida" then
			fail("PortaDescanso com Lado invalido: " .. tostring(a.Lado))
		elseif e.tag == "Variante" and typeof(a.Opcoes) ~= "number" then
			fail("Variante sem Opcoes")
		elseif e.tag == "ZonaSaida" and typeof(a.Ato) ~= "number" then
			fail("ZonaSaida sem Ato")
		end
	end
	return errors
end

return TagCheck
