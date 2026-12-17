--!strict
--[[
	Bears Bootcamp server. The playable loop is the school night.
	One join owner. CharacterAutoLoads stays off so a downed player is not respawned.
	Public servers only: this place does not reserve a server. A friend follows
	Lorenzo with Roblox Join on his profile, or with the in-game invite.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))

local CollisionGroups = require(script.Defense.CollisionGroups)
local RemoteBootstrap = require(script.Remotes.RemoteBootstrap)
local PlayerState = require(script.Defense.PlayerState)
local CombatService = require(script.Defense.CombatService)
local BuildService = require(script.Defense.BuildService)
local WaveService = require(script.Defense.WaveService)
local TowerService = require(script.Defense.TowerService)
local ZombieService = require(script.Defense.ZombieService)
local TrapService = require(script.Defense.TrapService)
local ClassService = require(script.Defense.ClassService)
local RemoteActions = require(script.Defense.RemoteActions)
local WeekService = require(script.Defense.WeekService)

Players.CharacterAutoLoads = false
pcall(function()
	local starter = game:GetService("StarterPlayer")
	starter.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
end)
pcall(function()
	Workspace.StreamingEnabled = true
	Workspace.StreamingMinRadius = 128
	Workspace.StreamingTargetRadius = 256
end)
pcall(function()
	Workspace.PlayerCharacterDestroyBehavior = Enum.PlayerCharacterDestroyBehavior.Enabled
end)

CollisionGroups.init()
RemoteBootstrap.init()
PlayerState.bindCharacter(CombatService.onCharacter)
PlayerState.bindStand(CombatService.sync)
ZombieService.init()
BuildService.init()
TrapService.init()
ClassService.init()

local admitted: { [Player]: boolean } = {}
local seats = 0
local CAP = Balance.ServerCap

local function joinFixed(player: Player)
	if admitted[player] then
		return
	end
	if seats >= CAP then
		player:Kick(
			string.format(
				"Esta sessão já tem %d jogadores. This session already has %d players.",
				CAP,
				CAP
			)
		)
		return
	end
	seats += 1
	admitted[player] = true
	local started = WaveService.starterJoin()
	PlayerState.onJoin(player, started)
	WeekService.bind(player)
	if started then
		PlayerState.markStarted(player)
	end
end

Players.PlayerAdded:Connect(joinFixed)
Players.PlayerRemoving:Connect(function(player)
	if not admitted[player] then
		return
	end
	admitted[player] = nil
	seats = math.max(0, seats - 1)
	RemoteActions.forget(player)
	PlayerState.onLeave(player)
	WeekService.forget(player)
	WaveService.hold(player, false)
end)

if game.PrivateServerId == "" then
	print(
		string.format(
			"[Bears Bootcamp] public server cap %d (MaxPlayers %d)",
			CAP,
			Players.MaxPlayers
		)
	)
else
	warn(
		"[Bears Bootcamp] this server is private, so Roblox Join cannot follow into it. The public game does not reserve a server."
	)
end

TowerService.start()
WaveService.start()

for _, player in Players:GetPlayers() do
	task.spawn(joinFixed, player)
end

RemoteBootstrap.get(Remotes.DefenseAction).OnServerEvent:Connect(function(player, action, a, b, c)
	RemoteActions.handle(player, action, a, b, false, c)
end)

RemoteBootstrap.get(Remotes.LocaleChanged).OnServerEvent:Connect(function(player, locale)
	if locale == "pt" or locale == "en" then
		player:SetAttribute("Locale", locale)
	end
end)

local api = Instance.new("BindableFunction")
api.Name = "DefenseApi"
api.Parent = ServerScriptService
api.OnInvoke = function(action, player, a, b, c)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then
		player = Players:GetPlayers()[1]
	end
	if not player then
		return "no-player"
	end
	return RemoteActions.handle(player, action, a, b, true, c)
end

print("[Bears Bootcamp] Server ready — school defense")
