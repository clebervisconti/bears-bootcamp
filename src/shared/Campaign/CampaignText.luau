--!strict
--[[
	Campaign HUD lines from the replicated state (client side). The server
	publishes keys and numbers; the text itself lives in i18n/Strings (pt).
]]

local i18n = require(script.Parent.Parent.i18n)

local CampaignText = {}

-- Cycle 5 item 8: lines that name a control have one text per device:
-- <key>Key (keyboard: E, the prompt key), <key>Pad (gamepad: B, the
-- prompts' GamepadKeyCode), <key>Touch ("o botão"). The plain key is a
-- device-neutral fallback. kind = "Key" | "Pad" | "Touch".
CampaignText.PerDevice = { ObjFechar = true, HelpHint = true }

function CampaignText.variant(key: string, kind: string, has: (string) -> boolean): string
	if CampaignText.PerDevice[key] and has(key .. kind) then
		return key .. kind
	end
	return key
end

-- The device the player uses now (client only).
function CampaignText.inputKind(): string
	local uis = game:GetService("UserInputService")
	local ok, preferred = pcall(function()
		return (uis :: any).PreferredInput
	end)
	if ok and preferred == Enum.PreferredInput.Gamepad then
		return "Pad"
	elseif ok and preferred == Enum.PreferredInput.Touch then
		return "Touch"
	end
	return "Key"
end

local function hasPt(key: string): boolean
	local ok, text = pcall(i18n.t, key, "pt" :: any)
	return ok and text ~= key and text ~= ""
end

function CampaignText.deviceKey(key: string): string
	return CampaignText.variant(key, CampaignText.inputKind(), hasPt)
end

function CampaignText.isCampaign(state: Instance?): boolean
	return state ~= nil and state:GetAttribute("Mode") == "campanha"
end

-- One line for the top edge pill: Seu Tobias on the radio, or the objective.
function CampaignText.objective(state: Instance, locale: string): string
	local radio = state:GetAttribute("RadioKey")
	if typeof(radio) == "string" and radio ~= "" then
		return i18n.t(radio, locale :: any)
	end
	local key = state:GetAttribute("ObjectiveKey")
	local a = state:GetAttribute("ObjectiveA")
	local b = state:GetAttribute("ObjectiveB")
	if typeof(key) ~= "string" or key == "" then
		return ""
	end
	key = CampaignText.deviceKey(key)
	return i18n.f(
		key,
		locale :: any,
		if typeof(a) == "number" then a else 0,
		if typeof(b) == "number" then b else 0
	)
end

function CampaignText.progress(state: Instance): number
	local p = state:GetAttribute("ObjectiveProgress")
	if typeof(p) ~= "number" or p < 0 then
		return 0
	end
	return math.clamp(p, 0, 1)
end

-- The "lives" slot becomes the bear's state in the campaign (D3 working default).
function CampaignText.bearState(player: Player, locale: string): string
	local s = player:GetAttribute("CampState")
	if s == "Downed" then
		local left = player:GetAttribute("DownedLeft")
		return i18n.f("StateDowned", locale :: any, if typeof(left) == "number" then left else 0)
	elseif s == "Out" then
		return i18n.t("StateOut", locale :: any)
	end
	return i18n.t("StateStanding", locale :: any)
end

function CampaignText.banner(player: Player, locale: string): string?
	local s = player:GetAttribute("CampState")
	if s == "Downed" then
		if player:GetAttribute("DownedSolo") == true then
			return i18n.t("DownedSolo", locale :: any)
		end
		return i18n.t("DownedWait", locale :: any)
	elseif s == "Out" then
		return i18n.t("OutWatch", locale :: any)
	end
	return nil
end

-- Victory / game-over card text (central modal allowed).
function CampaignText.summary(state: Instance, player: Player, locale: string): string
	local phase = state:GetAttribute("Phase")
	local loc = locale :: any
	if phase == "clear" then
		local kills = tonumber(state:GetAttribute("StatZumbis")) or 0
		local saves = tonumber(state:GetAttribute("StatSalvos")) or 0
		local secs = tonumber(state:GetAttribute("StatTempo")) or 0
		local earned = tonumber(player:GetAttribute("CampEarned")) or 0
		return table.concat({
			i18n.t("VictoryTitle", loc),
			i18n.f("VictoryZombies", loc, kills),
			i18n.f("VictorySaved", loc, saves),
			i18n.f("VictoryTime", loc, math.floor(secs / 60), secs % 60),
			i18n.f("VictoryCoins", loc, earned),
		}, "\n")
	end
	local chapter = tonumber(state:GetAttribute("Chapter")) or 1
	return i18n.t("GameOverTitle", loc) .. "\n" .. i18n.f("GameOverLine", loc, chapter)
end

return CampaignText
