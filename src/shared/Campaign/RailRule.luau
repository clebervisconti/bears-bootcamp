--!strict
--[[
	Which right-rail buttons the campaign shows (cycle 4 finding 5). Pure.
	The four buttons (Construir, Loja, Funções, Pausa: 168 x 194 px on a
	666 x 316 canvas) covered a quarter of a phone screen all the time. In
	the campaign only what can be used now is shown:
	- traversal, climax, finale waves, escape: Pausa only;
	- rest rooms, the climax/finale preparation and the pause between
	  finale waves: Construir, Loja, Funções and Pausa.
	A button whose drawer is open stays, so the drawer can be closed.
	Short screens use compact entries (96 px wide, 44 px tall).
	Defense always shows all four at today's width (not called there).
]]

local RailRule = {}

export type Show = { build: boolean, shop: boolean, roles: boolean, pause: boolean }

RailRule.CompactWidth = 96

-- open: the open drawer name ("build", "shop", "roles") or nil.
function RailRule.visible(chapterState: string?, phase: string?, open: string?): Show
	local rest = chapterState == "Resting"
		or chapterState == "ClimaxPrep"
		or chapterState == "FinalePrep"
		or (chapterState == "Finale" and phase == "break")
	return {
		build = rest or open == "build",
		shop = rest or open == "shop",
		roles = rest or open == "roles",
		pause = true,
	}
end

return RailRule
