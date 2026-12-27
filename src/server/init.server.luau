--!strict
--[[
	Bears Bootcamp server. The playable loop is the school night.
	Config.Mode (ADR-005): "defesa" runs the school defense exactly as before;
	"campanha" builds the Act 1 greybox and runs CampaignService instead of
	WaveService, CityBuilder and SchoolBuilder. In Studio, the Workspace
	attribute GameMode can override the mode for a playtest.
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
local Mode = require(Shared:WaitForChild("Campaign"):WaitForChild("Mode"))
local RunService = game:GetService("RunService")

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

local MODE = Mode.resolve()
local campaign = MODE == "campanha"
local CampaignService = if campaign then require(script.Campaign.CampaignService) else nil
local Playtest = require(script.Campaign.Playtest)
Playtest.init()

Players.CharacterAutoLoads = false
pcall(function()
	local starter = game:GetService("StarterPlayer")
	if campaign then
		-- Act 1 is narrow corridors and rooms with ceilings: Invisicam let the
		-- camera pass through walls (see-through, dark strip at the edge). Zoom
		-- stops the camera in front of walls and ceilings; a shorter max zoom
		-- keeps it inside tight rooms. Camera only; gameplay is unchanged.
		starter.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Zoom
		starter.CameraMaxZoomDistance = 22
	else
		starter.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
	end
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
if campaign then
	-- E8 (cycle 4): every player is one of the five bears in the campaign.
	local BearService = require(script.Campaign.BearService)
	BearService.init()
	PlayerState.bindCharacter(function(player, character)
		CombatService.onCharacter(player, character)
		BearService.onCharacter(player, character)
	end)
else
	PlayerState.bindCharacter(CombatService.onCharacter)
end
PlayerState.bindStand(CombatService.sync)
ZombieService.init()
BuildService.init()
TrapService.init()
ClassService.init()

if CampaignService then
	-- Build the act before anyone joins so the first spawn lands in Descanso0.
	RemoteActions.useCampaign(CampaignService.handleAction)
	CampaignService.start()
	if RunService:IsStudio() then
		require(script.Campaign.CampaignDebug).start()
	end
end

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
	if CampaignService then
		-- No WeekService in the campaign. CampaignStore (ADR-004) saves progress;
		-- in Studio it uses an in-memory store and never writes a DataStore.
		CampaignService.join(player)
		return
	end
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
	require(script.Defense.PauseService).forget(player)
	if CampaignService then
		CampaignService.leave(player)
		PlayerState.onLeave(player)
		return
	end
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
if not campaign then
	WaveService.start()
end

for _, player in Players:GetPlayers() do
	task.spawn(joinFixed, player)
end

RemoteBootstrap.get(Remotes.DefenseAction).OnServerEvent:Connect(function(player, action, a, b, c)
	RemoteActions.handle(player, action, a, b, false, c)
end)

RemoteBootstrap.get(Remotes.LocaleChanged).OnServerEvent:Connect(function(player, _locale)
	player:SetAttribute("Locale", "pt")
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

if campaign then
	print("[Bears Bootcamp] Server ready — campanha (" .. MODE .. ")")
else
	print("[Bears Bootcamp] Server ready — school defense")
end
Playtest.pass("server_ready", true)
if campaign then
	Playtest.pass("campaign_mode_active", true)
elseif Playtest.active() then
	Playtest.fail("campaign_mode_active", "modo " .. MODE)
end
