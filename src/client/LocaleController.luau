--!strict
--[[
	Locale stub: prefer Portuguese; allow English via attribute or future settings UI.
]]

local i18n = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("i18n"))

export type Locale = "pt" | "en"

local LocaleController = {}

function LocaleController.resolve(player: Player): Locale
	local attr = player:GetAttribute("Locale")
	if attr == "en" or attr == "pt" then
		return attr
	end
	return i18n.getDefaultLocale()
end

function LocaleController.set(player: Player, locale: Locale)
	player:SetAttribute("Locale", locale)
end

return LocaleController
