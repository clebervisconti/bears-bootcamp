--!strict
--[[
	Cycle 6 item 11: the act tells its story a bit more in each rest room,
	with the existing edge captions (radio = Seu Tobias, bear = a bear's
	line). At most 8 words after the speaker's name, Portuguese, original.
	Played once per act, spaced, only while the bears stay in that rest room.
	Covers: who they are (five camp bears at school for the night), what
	happened (blackout + blue fog woke the zombies), who Seu Tobias is, why
	the generator (it opens the gate for the bus) and where next (o bairro,
	said by the victory card radio line EndWinRadio).
]]

local StoryLines = {}

export type Line = { kind: "radio" | "bear", key: string }

StoryLines.MaxWords = 8
StoryLines.First = 6 -- seconds after arriving before the first line
StoryLines.Gap = 4.6 -- seconds between lines (> a bear line's 4 s)

-- By rest room: 1 = camp room (act start), 2 = after chapter 1, 3 = after chapter 2.
StoryLines.ByRoom = {
	{
		{ kind = "bear", key = "StoryAcampar" },
		{ kind = "radio", key = "StoryZelador" },
		{ kind = "radio", key = "StoryNevoa" },
		{ kind = "bear", key = "StoryZumbis" },
	},
	{
		{ kind = "bear", key = "StoryCinco" },
		{ kind = "radio", key = "StoryCantina" },
	},
	{
		{ kind = "radio", key = "StoryPortao" },
		{ kind = "radio", key = "StoryOnibus" },
		{ kind = "bear", key = "StoryGerador" },
	},
} :: { { Line } }

-- Words after the "Name:" prefix.
function StoryLines.words(text: string): number
	local body = string.match(text, "^[^:]+:%s*(.*)$") or text
	local n = 0
	for _ in string.gmatch(body, "%S+") do
		n += 1
	end
	return n
end

return StoryLines
