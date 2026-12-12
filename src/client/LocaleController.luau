--!strict
--[[
	Locale: prefer Portuguese; toggle EN/PT via attribute + optional remote.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))

export type Locale = "pt" | "en"

local LocaleController = {}
local listeners: { (Locale) -> () } = {}
local current: Locale = i18n.getDefaultLocale()

function LocaleController.resolve(player: Player): Locale
	local attr = player:GetAttribute("Locale")
	if attr == "en" or attr == "pt" then
		current = attr
		return attr
	end
	current = i18n.getDefaultLocale()
	player:SetAttribute("Locale", current)
	return current
end

function LocaleController.get(): Locale
	return current
end

function LocaleController.set(player: Player, locale: Locale)
	current = locale
	player:SetAttribute("Locale", locale)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local ev = folder and folder:FindFirstChild(Remotes.LocaleChanged)
	if ev and ev:IsA("RemoteEvent") then
		ev:FireServer(locale)
	end
	for _, fn in listeners do
		fn(locale)
	end
end

function LocaleController.toggle(player: Player): Locale
	local nextLocale: Locale = if current == "pt" then "en" else "pt"
	LocaleController.set(player, nextLocale)
	return nextLocale
end

function LocaleController.onChanged(fn: (Locale) -> ())
	table.insert(listeners, fn)
end

return LocaleController
