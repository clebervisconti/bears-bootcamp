--!strict
--[[
	Bears Bootcamp — client bootstrap.
	UI shells for hub / CTF / bilingual copy will expand here.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local i18n = require(Shared:WaitForChild("i18n"))
local LocaleController = require(script.LocaleController)
local HubClient = require(script.HubClient)
local CtfClient = require(script.CtfClient)

local player = Players.LocalPlayer
local locale = LocaleController.resolve(player)

print(string.format(
	"[Bears Bootcamp] Client — %s | %s",
	i18n.t("ProductName", locale),
	i18n.t("Tagline", locale)
))
print(i18n.t("HubWelcome", locale))

HubClient.mount(locale)
CtfClient.mount(locale)

print(string.format("[Bears Bootcamp] Client stubs ready (locale=%s, teams %d–%d)",
	locale,
	Config.Teams.MinPlayersPerTeam,
	Config.Teams.MaxPlayersPerTeam
))
