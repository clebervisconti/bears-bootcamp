--!strict
--[[
	Kid-safe paintball blaster — server-authoritative hit detection + respawn.
	Bright paint tags only; no gore. Friendly fire off by default.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))

local RemoteBootstrap = require(script.Parent.Parent.Remotes.RemoteBootstrap)
local BindToGreybox = require(script.Parent.Parent.Greybox.BindToGreybox)
local TeamService = require(script.Parent.Parent.Teams.TeamService)
local PaintballService = {}

local lastFire: { [number]: number } = {}
local health: { [number]: number } = {}
local taggedUntil: { [number]: number } = {}
local spawnProtectedUntil: { [number]: number } = {}
local toolTemplate: Tool? = nil

-- Optional hook so CTF can drop flags on tag-out
local onPlayerTagged: ((Player) -> ())? = nil
local isCtfCombatActive: (() -> boolean)? = nil

local function getLocale(player: Player): string
	local attr = player:GetAttribute("Locale")
	if attr == "en" or attr == "pt" then
		return attr
	end
	return i18n.getDefaultLocale()
end

local function pushStatus(player: Player)
	local ev = RemoteBootstrap.get(Remotes.PaintballStatus)
	ev:FireClient(player, {
		hp = health[player.UserId] or Config.Paintball.MaxHealth,
		maxHp = Config.Paintball.MaxHealth,
		tagged = PaintballService.isTagged(player),
		spawnProtected = PaintballService.isSpawnProtected(player),
	})
end

local function ensureToolTemplate(): Tool
	if toolTemplate and toolTemplate.Parent then
		return toolTemplate
	end
	local tools = ReplicatedStorage:FindFirstChild("Tools")
	if not tools then
		tools = Instance.new("Folder")
		tools.Name = "Tools"
		tools.Parent = ReplicatedStorage
	end
	local existing = tools:FindFirstChild(Config.Paintball.ToolName)
	if existing and existing:IsA("Tool") then
		toolTemplate = existing
		return existing
	end

	local tool = Instance.new("Tool")
	tool.Name = Config.Paintball.ToolName
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.Grip = CFrame.new(0, -0.4, -1.2)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 0.4, 2.2)
	handle.Color = Config.Colors.SchoolRed
	handle.Material = Enum.Material.SmoothPlastic
	handle.Parent = tool

	local tip = Instance.new("Part")
	tip.Name = "Muzzle"
	tip.Size = Vector3.new(0.35, 0.35, 0.35)
	tip.Color = Config.Colors.Paint
	tip.Material = Enum.Material.Neon
	tip.CanCollide = false
	tip.Massless = true
	tip.Parent = tool
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = tip
	weld.Parent = tip
	tip.CFrame = handle.CFrame * CFrame.new(0, 0, -1.2)

	tool.Parent = tools
	toolTemplate = tool
	return tool
end

function PaintballService.giveBlaster(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	if backpack:FindFirstChild(Config.Paintball.ToolName) or (player.Character and player.Character:FindFirstChild(Config.Paintball.ToolName)) then
		return
	end
	local template = ensureToolTemplate()
	local clone = template:Clone()
	clone.Parent = backpack
end

function PaintballService.stripBlaster(player: Player)
	local function strip(container: Instance?)
		if not container then
			return
		end
		local t = container:FindFirstChild(Config.Paintball.ToolName)
		if t then
			t:Destroy()
		end
	end
	strip(player:FindFirstChildOfClass("Backpack"))
	strip(player.Character)
end

function PaintballService.resetHealth(player: Player)
	health[player.UserId] = Config.Paintball.MaxHealth
	taggedUntil[player.UserId] = nil
	pushStatus(player)
end

function PaintballService.isTagged(player: Player): boolean
	local untilTime = taggedUntil[player.UserId]
	if not untilTime then
		return false
	end
	return os.clock() < untilTime
end

function PaintballService.isSpawnProtected(player: Player): boolean
	local untilTime = spawnProtectedUntil[player.UserId]
	if not untilTime then
		return false
	end
	return os.clock() < untilTime
end

function PaintballService.grantSpawnProtection(player: Player)
	local seconds = Config.CTF.SpawnProtectionSeconds
	if seconds <= 0 then
		spawnProtectedUntil[player.UserId] = nil
		return
	end
	spawnProtectedUntil[player.UserId] = os.clock() + seconds
	local toast = RemoteBootstrap.get(Remotes.CtfToast)
	toast:FireClient(player, "SpawnProtected", {})
	pushStatus(player)
	task.delay(seconds, function()
		if player.Parent and not PaintballService.isSpawnProtected(player) then
			pushStatus(player)
		end
	end)
end

function PaintballService.canFire(player: Player): boolean
	if PaintballService.isTagged(player) then
		return false
	end
	-- Spawn protection blocks outgoing shots so camping the nest is less rewarding
	if PaintballService.isSpawnProtected(player) then
		return false
	end
	if isCtfCombatActive and not isCtfCombatActive() then
		return false
	end
	local now = os.clock()
	local prev = lastFire[player.UserId]
	if prev and (now - prev) < Config.Paintball.FireRate then
		return false
	end
	lastFire[player.UserId] = now
	return true
end

local function paintSplat(position: Vector3, color: Color3)
	local part = Instance.new("Part")
	part.Name = "PaintSplat"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1.4, 1.4, 1.4)
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = 0.15
	part.Position = position
	part.Parent = Workspace
	task.delay(Config.Paintball.PaintDuration, function()
		part:Destroy()
	end)
end

local function respawnPlayer(player: Player)
	local teamId = TeamService.getTeam(player) or "A"
	local cf = BindToGreybox.getSpawnCFrame(teamId) or BindToGreybox.getHubSpawnCFrame()
	PaintballService.resetHealth(player)
	player:LoadCharacter()
	task.defer(function()
		local character = player.Character or player.CharacterAdded:Wait()
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and root:IsA("BasePart") and cf then
			root.CFrame = cf
		end
		PaintballService.giveBlaster(player)
		PaintballService.grantSpawnProtection(player)
		pushStatus(player)
	end)
end

function PaintballService.tagOut(player: Player)
	taggedUntil[player.UserId] = os.clock() + Config.CTF.RespawnSeconds
	health[player.UserId] = 0
	pushStatus(player)
	local toast = RemoteBootstrap.get(Remotes.CtfToast)
	toast:FireClient(player, "PaintballTagged", {})
	if onPlayerTagged then
		onPlayerTagged(player)
	end
	PaintballService.stripBlaster(player)
	task.delay(Config.CTF.RespawnSeconds, function()
		if player.Parent then
			respawnPlayer(player)
		end
	end)
end

function PaintballService.applyPaintHit(attacker: Player, target: Player, hitPosition: Vector3?): boolean
	if attacker == target then
		return false
	end
	if PaintballService.isTagged(attacker) or PaintballService.isTagged(target) then
		return false
	end
	if PaintballService.isSpawnProtected(target) then
		return false
	end
	if not Config.Paintball.FriendlyFire then
		local aTeam = TeamService.getTeam(attacker)
		local tTeam = TeamService.getTeam(target)
		if aTeam and tTeam and aTeam == tTeam then
			return false
		end
	end

	local hp = health[target.UserId] or Config.Paintball.MaxHealth
	hp = math.max(0, hp - Config.Paintball.Damage)
	health[target.UserId] = hp
	pushStatus(target)
	pushStatus(attacker)

	local pos = hitPosition
	if not pos then
		local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			pos = root.Position
		end
	end
	if pos then
		paintSplat(pos, Config.Colors.Paint)
		RemoteBootstrap.get(Remotes.PaintballFx):FireAllClients({
			kind = "hit",
			position = pos,
			attackerUserId = attacker.UserId,
			targetUserId = target.UserId,
			hpLeft = hp,
		})
	end

	-- Attacker feedback (toast + hit marker via PaintballFx)
	local toast = RemoteBootstrap.get(Remotes.CtfToast)
	toast:FireClient(attacker, "PaintballHit", {})

	print(string.format(
		"[Paintball] %s hit %s for %d (hp=%d) — %s",
		attacker.Name,
		target.Name,
		Config.Paintball.Damage,
		hp,
		i18n.t("PaintballHit", getLocale(attacker) :: any)
	))

	if hp <= 0 then
		toast:FireClient(attacker, "PaintballTaggedEnemy", {})
		PaintballService.tagOut(target)
	end
	return true
end

local function onFire(player: Player, origin: any, direction: any)
	if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
		return
	end
	if not PaintballService.canFire(player) then
		return
	end

	local character = player.Character
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	-- Reject impossible origins (anti-cheat light)
	if (origin - root.Position).Magnitude > 12 then
		origin = root.Position + root.CFrame.LookVector * 2
	end

	local dir = direction.Unit
	local range = Config.Paintball.Range
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.IgnoreWater = true

	local result = Workspace:Raycast(origin, dir * range, params)
	if not result then
		paintSplat(origin + dir * math.min(40, range), Config.Colors.Paint)
		return
	end

	local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
	local targetPlayer = if hitModel then Players:GetPlayerFromCharacter(hitModel) else nil
	if targetPlayer then
		PaintballService.applyPaintHit(player, targetPlayer, result.Position)
	else
		paintSplat(result.Position, Config.Colors.Paint)
	end
end

function PaintballService.setTaggedHook(callback: (Player) -> ())
	onPlayerTagged = callback
end

function PaintballService.setCombatActivePredicate(predicate: () -> boolean)
	isCtfCombatActive = predicate
end

function PaintballService.init()
	ensureToolTemplate()
	RemoteBootstrap.get(Remotes.PaintballFire).OnServerEvent:Connect(onFire)

	Players.PlayerAdded:Connect(function(player)
		PaintballService.resetHealth(player)
		player.CharacterAdded:Connect(function()
			task.defer(function()
				-- Hub: no blaster until CTF; CTF service grants when active
				pushStatus(player)
			end)
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastFire[player.UserId] = nil
		health[player.UserId] = nil
		taggedUntil[player.UserId] = nil
		spawnProtectedUntil[player.UserId] = nil
	end)

	for _, player in Players:GetPlayers() do
		PaintballService.resetHealth(player)
	end

	print(string.format(
		"[Paintball] Tool '%s' — dmg=%d rate=%.2fs range=%d — %s",
		Config.Paintball.ToolName,
		Config.Paintball.Damage,
		Config.Paintball.FireRate,
		Config.Paintball.Range,
		i18n.t("PaintballEquip")
	))
end

return PaintballService
