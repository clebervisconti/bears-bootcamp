--!strict
--[[
	Bears Bootcamp — server bootstrap.
	Wires hub missions, CTF loop, and team stubs. Combat is server-authoritative.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local HubService = require(script.Hub.HubService)
local CtfService = require(script.CTF.CtfService)
local TeamServiceStub = require(script.Teams.TeamServiceStub)
local PaintballService = require(script.Tools.PaintballService)

print(string.format("[Bears Bootcamp] Server starting — %s", Config.ProductName))

TeamServiceStub.init()
HubService.init()
CtfService.init()
PaintballService.init()

print("[Bears Bootcamp] Server stubs ready (Hub / CTF / Teams / Paintball)")
