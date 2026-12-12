--!strict
--[[
	Minimal PT/EN string table for Bears Bootcamp.
	Locale preference should later come from player settings / device.
]]

local Strings = require(script.Strings)

export type Locale = "pt" | "en"

local DEFAULT: Locale = "pt"

local i18n = {}

function i18n.t(key: string, locale: Locale?): string
	local loc: Locale = locale or DEFAULT
	local tableForLocale = Strings[loc]
	if tableForLocale and tableForLocale[key] then
		return tableForLocale[key]
	end
	local fallback = Strings.en
	if fallback and fallback[key] then
		return fallback[key]
	end
	return key
end

function i18n.getDefaultLocale(): Locale
	return DEFAULT
end

function i18n.f(key: string, locale: Locale?, ...: any): string
	local template = i18n.t(key, locale)
	local ok, formatted = pcall(string.format, template, ...)
	if ok and typeof(formatted) == "string" then
		return formatted
	end
	return template
end

return i18n
