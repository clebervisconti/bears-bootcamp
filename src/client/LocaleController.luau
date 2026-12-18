--!strict
--[[
	The match is Brazilian Portuguese only. There is no language selector.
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
	current = "pt"
	player:SetAttribute("Locale", current)
	return current
end

function LocaleController.get(): Locale
	return current
end

function LocaleController.set(player: Player, _locale: Locale)
	current = "pt"
	player:SetAttribute("Locale", current)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local ev = folder and folder:FindFirstChild(Remotes.LocaleChanged)
	if ev and ev:IsA("RemoteEvent") then
		ev:FireServer(current)
	end
	for _, fn in listeners do
		fn(current)
	end
end

function LocaleController.toggle(player: Player): Locale
	return LocaleController.resolve(player)
end

function LocaleController.onChanged(fn: (Locale) -> ())
	table.insert(listeners, fn)
end

return LocaleController
