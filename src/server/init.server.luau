--!strict
--[[
	Bears Bootcamp — server bootstrap.
	Greybox campus first, then hub / CTF / teams / paintball (server-authoritative).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local GreyboxBuilder = require(script.Greybox.GreyboxBuilder)
local RemoteBootstrap = require(script.Remotes.RemoteBootstrap)
local BindToGreybox = require(script.Greybox.BindToGreybox)
local TeamService = require(script.Teams.TeamService)
local PaintballService = require(script.Tools.PaintballService)
local HubService = require(script.Hub.HubService)
local CtfService = require(script.CTF.CtfService)

print(string.format("[Bears Bootcamp] Server starting — %s", Config.ProductName))

-- Playable greybox campus (stable Instance names for Hub / CTF hooks).
GreyboxBuilder.build()

RemoteBootstrap.init()
BindToGreybox.init()
TeamService.init()
PaintballService.init()
HubService.init()
CtfService.init()

-- Locale attribute sync from client toggle
RemoteBootstrap.get(Remotes.LocaleChanged).OnServerEvent:Connect(function(player, locale)
	if locale == "pt" or locale == "en" then
		player:SetAttribute("Locale", locale)
	end
end)

print("[Bears Bootcamp] Server ready (Greybox / Hub / CTF / Teams / Paintball)")
