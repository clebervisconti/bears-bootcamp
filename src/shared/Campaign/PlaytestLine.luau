--!strict
--[[
	Which Output lines are harness results (cycle 5 item 2). Pure, Lune-tested.
	Every PASS/FAIL printed anywhere (server checks, client checks: costume,
	item bar, hud, end card, UI audit) must reach PLAYTEST END.

	"PASS <name>..."                -> "pass"
	"FAIL <name>..."                -> "fail"
	"UI AUDIT RESULT pass|fail ..." -> "pass" | "fail"
	"UI AUDIT <TAG> FAIL ..."       -> "fail"
	anything else                   -> nil
]]

local PlaytestLine = {}

function PlaytestLine.classify(msg: any): ("pass" | "fail")?
	if typeof(msg) ~= "string" then
		return nil
	end
	if string.sub(msg, 1, 5) == "PASS " then
		return "pass"
	end
	if string.sub(msg, 1, 5) == "FAIL " then
		return "fail"
	end
	if string.sub(msg, 1, 9) == "UI AUDIT " then
		if string.find(msg, "^UI AUDIT RESULT pass") then
			return "pass"
		end
		if
			string.find(msg, "^UI AUDIT RESULT fail")
			or string.find(msg, " FAIL[ :]")
			or string.sub(msg, -5) == " FAIL"
		then
			return "fail"
		end
	end
	return nil
end

-- The label of a result line ("bear_costume_Teo" from "FAIL bear_costume_Teo: ...").
function PlaytestLine.name(msg: string): string
	local body = string.gsub(msg, "^%u+ ", "", 1)
	local first = string.match(body, "^([^%s:]+)")
	return first or body
end

-- Cycle 6 B2: audit detail lines ("UI AUDIT LABEL_OVERLAP ...", "UI AUDIT
-- OVERLAP ...", "UI AUDIT CENTER ...", "UI AUDIT SMALL ...") are the reason
-- behind "UI AUDIT RESULT fail"; they are relayed and kept as context.
local DETAIL = { "LABEL_OVERLAP", "LABEL_CENTER", "OVERLAP", "CENTER", "SMALL", "WORD_BREAK" }
function PlaytestLine.auditDetail(msg: any): boolean
	if typeof(msg) ~= "string" or string.sub(msg, 1, 9) ~= "UI AUDIT " then
		return false
	end
	local tag = string.match(msg, "^UI AUDIT (%S+)")
	return tag ~= nil and table.find(DETAIL, tag) ~= nil
end

-- A failed line, short, for the PLAYTEST END summary.
PlaytestLine.ShortMax = 110
function PlaytestLine.short(msg: string): string
	local body = string.gsub(msg, "^FAIL ", "", 1)
	body = string.gsub(body, "^UI AUDIT ", "", 1)
	body = string.gsub(body, "%s+", " ")
	if #body > PlaytestLine.ShortMax then
		body = string.sub(body, 1, PlaytestLine.ShortMax - 3) .. "..."
	end
	return body
end

return PlaytestLine
