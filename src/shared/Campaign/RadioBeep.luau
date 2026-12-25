--!strict
--[[
	Radio beep variety (E12, cycle 3). Pure, Lune-tested. Seu Tobias's radio
	lines get a short beep pattern by kind, built-in Roblox sounds only
	(rbxasset://sounds/...), never longer than 0.6 s:
	  chamada  chapter start: two rising pings
	  alerta   climax, waves, generator: switch click + two low pings
	  boa      door open, rest room, gate: button + one high ping
	Anything else: one ping.
]]

local RadioBeep = {}

export type Beep = { id: string, delay: number, speed: number, volume: number }

local PING = "rbxasset://sounds/electronicpingshort.wav"
local SWITCH = "rbxasset://sounds/switch.wav"
local BUTTON = "rbxasset://sounds/button.wav"

RadioBeep.MaxSpan = 0.6

local KIND: { [string]: string } = {
	Radio1 = "chamada",
	RadioCap2 = "chamada",
	RadioCap3 = "chamada",
	RadioLuz = "chamada",
	RadioChave = "chamada",
	RadioGalao = "chamada",
	RadioFuga = "alerta",
	Radio2 = "alerta", -- before the scripted horde
	RadioCantina = "alerta",
	RadioGerador = "alerta",
	RadioOnda2 = "alerta",
	RadioOnda3 = "alerta",
	RadioCantinaFim = "boa",
	RadioDescanso = "boa",
	RadioPortao = "boa",
	RadioDisjuntor = "alerta",
	RadioDisjuntorOk = "boa",
	RadioPainel = "alerta",
	RadioPortaAberta = "boa",
	StoryZelador = "chamada",
	StoryNevoa = "chamada",
	StoryCantina = "chamada",
	StoryPortao = "chamada",
	StoryOnibus = "chamada",
}

local PATTERNS: { [string]: { Beep } } = {
	chamada = {
		{ id = PING, delay = 0, speed = 0.95, volume = 0.35 },
		{ id = PING, delay = 0.18, speed = 1.15, volume = 0.35 },
	},
	alerta = {
		{ id = SWITCH, delay = 0, speed = 1, volume = 0.4 },
		{ id = PING, delay = 0.12, speed = 0.8, volume = 0.4 },
		{ id = PING, delay = 0.32, speed = 0.8, volume = 0.4 },
	},
	boa = {
		{ id = BUTTON, delay = 0, speed = 1, volume = 0.35 },
		{ id = PING, delay = 0.14, speed = 1.25, volume = 0.3 },
	},
	padrao = {
		{ id = PING, delay = 0, speed = 1, volume = 0.35 },
	},
}

function RadioBeep.kind(key: string): string
	return KIND[key] or "padrao"
end

function RadioBeep.pattern(key: string): { Beep }
	return PATTERNS[RadioBeep.kind(key)]
end

function RadioBeep.keys(): { string }
	local out = {}
	for key in KIND do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

return RadioBeep
