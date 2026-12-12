--!strict
--[[
	Bears Bootcamp — server bootstrap.
	Wires hub missions, CTF loop, and team stubs. Combat is server-authoritative.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local GreyboxBuilder = require(script.Greybox.GreyboxBuilder)
local HubService = require(script.Hub.HubService)
local CtfService = require(script.CTF.CtfService)
local TeamServiceStub = require(script.Teams.TeamServiceStub)
local PaintballService = require(script.Tools.PaintballService)

print(string.format("[Bears Bootcamp] Server starting — %s", Config.ProductName))

-- Playable greybox campus (stable Instance names for Hub / CTF hooks).
GreyboxBuilder.build()

TeamServiceStub.init()
HubService.init()
CtfService.init()
PaintballService.init()

print("[Bears Bootcamp] Server ready (Greybox / Hub / CTF / Teams / Paintball)")
