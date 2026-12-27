--!strict
--[[
	Campaign run owner (ADR-003): act, chapter, objective, chapter state,
	checkpoints and the per-bear downed state. Clients read a mirror on the
	state folder (ReplicatedStorage.DefenseState) and on player attributes.

	World interactions (pick up, use, open/close a rest-room door, revive,
	wake, take an item) are server ProximityPrompts: the engine runs the hold
	and the server re-checks state, distance and who is acting on Triggered.
	HUD buttons (Pronto, segurar para começar, Tentar de novo, Voltar ao
	início do ato) come through DefenseAction -> RemoteActions -> handleAction.

	Only the three existing zombies spawn: Zumbi, Zumbi de lava, Zumbi rei.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CampaignShared = Shared:WaitForChild("Campaign")
local Layout = require(CampaignShared:WaitForChild("Act1Layout"))
local Acts = require(CampaignShared:WaitForChild("Acts"))
local ChapterRule = require(CampaignShared:WaitForChild("ChapterRule"))
local DownedRule = require(CampaignShared:WaitForChild("DownedRule"))
local DirectorRule = require(CampaignShared:WaitForChild("DirectorRule"))
local RadioBeep = require(CampaignShared:WaitForChild("RadioBeep"))
local TagCheck = require(CampaignShared:WaitForChild("TagCheck"))
local Greybox = require(CampaignShared:WaitForChild("Greybox"))
local SpawnReach = require(CampaignShared:WaitForChild("SpawnReach"))
local ObjectiveSpots = require(CampaignShared:WaitForChild("ObjectiveSpots"))
local CNames = require(CampaignShared:WaitForChild("Names"))
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local DNames = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))

local Defense = script.Parent.Parent.Defense
local PauseService = require(Defense:WaitForChild("PauseService"))
local CombatService = require(Defense.CombatService)
local PlayerState = require(Defense.PlayerState)
local ShopService = require(Defense.ShopService)
local Toast = require(Defense.Toast)
local ZombieService = require(Defense.ZombieService)

local Act1Builder = require(script.Parent.Act1Builder)
local Act1Decor = require(script.Parent.Act1Decor)
local YardBreakers = require(script.Parent.YardBreakers)
local BreakerRule = require(CampaignShared:WaitForChild("BreakerRule"))
local StoryLines = require(CampaignShared:WaitForChild("StoryLines"))
local CampaignStore = require(script.Parent.CampaignStore)
local DirectorService = require(script.Parent.DirectorService)
local BearService = require(script.Parent.BearService)
local ItemService = require(script.Parent.ItemService)
local AmmoBoxes = require(script.Parent.AmmoBoxes)
local ThingLooks = require(script.Parent.ThingLooks)
local AmmoRule = require(Shared:WaitForChild("Campaign"):WaitForChild("AmmoRule"))
local Mist = require(script.Parent.Mist)
local Playtest = require(script.Parent.Playtest)

type Objective = Layout.Objective
type BearRec = {
	rule: DownedRule.Bear,
	revive: ProximityPrompt?,
	-- Despertador prompt on this bear's body while it is Out (E6).
	alarm: ProximityPrompt?,
	bed: BasePart?,
	hinted: boolean,
}

local CampaignService = {}

local actId: Acts.ActId = Acts.Default
local built: Act1Builder.Built
local stateFolder: Folder
local state: ChapterRule.State = "Resting"
local chapter = 1
local objIndex = 0
local objectives: { Objective } = {}
local progress = -1
local clockLeft = 0
local finaleWave = 0
local finaleLeft = 0
local finalePause = false
local generation = 0
local skipNow = false
local climaxElapsed = 0
local started = false
local bears: { [Player]: BearRec } = {}
local carried: { [string]: Player? } = {}
local checkpoints: { [number]: { [number]: ChapterRule.Wallet } } = {}
local actWallets: { [number]: ChapterRule.Wallet } = {}
local earned: { [number]: number } = {}
local holding: { [Player]: number } = {}
local ready: { [Player]: boolean } = {}
local itemPickups: { BasePart } = {}
local doorPrompts: { [string]: ProximityPrompt } = {}
local stats = { kills = 0, saves = 0, startedAt = 0, finishedAt = 0 }
local radio = { key = "", untilAt = 0 }
-- E5-S5: one suco when the group's energy stays low (DirectorRule.juiceStep).
local juice = DirectorRule.newJuice()
-- Falls per bear in the current chapter (Studio log and checks, finding 3).
local fallsInChapter: { [Player]: number } = {}
-- Cycle 5 item 5: carried things, varying spots and the "coletar" count.
local CARRY = { lanterna = true, manivela = true, galao = true }
local PICKED = { lanterna = "PickedLantern", manivela = "PickedCrank", galao = "PickedFuel" }
-- Cycle 6 item 6: the "Você pegou ..." toast only on the real first pick up
-- (a dropped lantern picked up again after a fall says nothing).
local pickedOnce: { [string]: boolean } = {}
-- Cycle 6 B8: finale checkpoint, taken when FinalePrep begins.
type MatSnap = { pieces: number, wood: number, stone: number, metal: number, traps: number }
local finaleSnap: {
	wallets: { [number]: ChapterRule.Wallet },
	mats: { [number]: MatSnap },
	pieces: { [Instance]: boolean },
	objIndex: number,
}? =
	nil
local lostFrom: ChapterRule.State? = nil
local FINALE_ITEMS = 4 -- ItemService checkpoint key for the finale
-- Cycle 6 B10: the teachers' room door hold after the chapter 1 radio.
local doorHold: { startedAt: number, size: number, killed: number }? = nil
local NEED = { manivela = "NeedCrank", galao = "NeedFuel" }
local SLOW = 0.7 -- walk speed factor while carrying the fuel can
local collected = 0
local chosenSpots: { [string]: { [BasePart]: boolean } } = {}
local doneIds: { [string]: boolean } = {}

local function now(): number
	return os.clock()
end

local function serverNow(): number
	return Workspace:GetServerTimeNow()
end

local function folder(): Folder
	if stateFolder and stateFolder.Parent then
		return stateFolder
	end
	local existing = ReplicatedStorage:FindFirstChild(DNames.State)
	if existing and existing:IsA("Folder") then
		stateFolder = existing
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = DNames.State
	created.Parent = ReplicatedStorage
	stateFolder = created
	return created
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function inside(vol: BasePart, pos: Vector3): boolean
	local p = vol.CFrame:PointToObjectSpace(pos)
	return math.abs(p.X) <= vol.Size.X / 2
		and math.abs(p.Z) <= vol.Size.Z / 2
		and math.abs(p.Y) <= vol.Size.Y / 2 + 4
end

local function connected(): { Player }
	local list = {}
	for player in bears do
		if player.Parent then
			table.insert(list, player)
		end
	end
	return list
end

local function standing(player: Player): boolean
	local b = bears[player]
	return b ~= nil and b.rule.state == "Standing"
end

local function roomFor(c: number): string
	return Layout.RestRooms[math.clamp(c, 1, #Layout.RestRooms)].room
end

local function currentObjective(): Objective?
	return objectives[objIndex]
end

local function chime(id: string, volume: number, speed: number?)
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.PlaybackSpeed = speed or 1
	sound.Parent = SoundService
	sound:Play()
	task.delay(3, function()
		sound:Destroy()
	end)
end

local function say(key: string, seconds: number?)
	radio.key = key
	radio.untilAt = serverNow() + (seconds or 6)
	-- E12: a beep pattern by kind (chamada / alerta / boa), built-in sounds.
	for _, beep in RadioBeep.pattern(key) do
		if beep.delay <= 0 then
			chime(beep.id, beep.volume, beep.speed)
		else
			task.delay(beep.delay, chime, beep.id, beep.volume, beep.speed)
		end
	end
end

-- E12: one short bear line at the bottom-left (client shows it 3.5 s).
-- Never two at once: a line asked for while one is showing is skipped.
-- once = true plays a key a single time per act.
local LINE_SECONDS = 3.5
local lineBusyUntil = 0
local linesPlayed: { [string]: boolean } = {}
local lineSerial = 0

local function bearLine(key: string, once: boolean?)
	local t = serverNow()
	if t < lineBusyUntil or (once and linesPlayed[key]) then
		return
	end
	linesPlayed[key] = true
	lineBusyUntil = t + LINE_SECONDS + 0.5
	lineSerial += 1
	local node = folder()
	node:SetAttribute("BearLine", key)
	node:SetAttribute("BearLineAt", t)
	node:SetAttribute("BearLineSerial", lineSerial)
	Playtest.pass("bear_line_" .. key, true)
end

-- Cycle 6 item 11: the story lines of a rest room, once per act, spaced,
-- stopped as soon as the bears leave (state or chapter changes).
local storyPlayed: { [number]: boolean } = {}
local function tellStory(room: number)
	local lines = StoryLines.ByRoom[room]
	if not lines or storyPlayed[room] then
		return
	end
	storyPlayed[room] = true
	local c = chapter
	task.spawn(function()
		task.wait(StoryLines.First)
		for _, line in lines do
			if state ~= "Resting" or chapter ~= c then
				return
			end
			if line.kind == "radio" then
				say(line.key, StoryLines.Gap - 0.4)
			else
				bearLine(line.key, true)
			end
			task.wait(StoryLines.Gap)
		end
	end)
end

local function pay(amount: number, toastKey: string)
	if amount <= 0 then
		return
	end
	for _, player in connected() do
		PlayerState.addCoins(player, amount)
		earned[player.UserId] = (earned[player.UserId] or 0) + amount
		Toast.send(player, toastKey, amount)
	end
end

-- Doors ------------------------------------------------------------------

local function setDoor(id: string, open: boolean, green: boolean?)
	local info = built.doors[id]
	if not info then
		return
	end
	info.door.CanCollide = not open
	info.door.CanQuery = not open
	info.door.Transparency = if open then 0.8 else 0
	info.door.Color = if green then Color3.fromRGB(80, 200, 100) else Color3.fromRGB(240, 196, 40)
	info.door:SetAttribute("Open", open)
end

local function doorOf(room: string, side: string): Act1Builder.DoorInfo?
	for _, info in built.doors do
		if info.room == room and info.side == side then
			return info
		end
	end
	return nil
end

local function setPrompt(pp: ProximityPrompt?, on: boolean)
	if pp then
		pp.Enabled = on
	end
end

-- Cycle 7c item 2: spawn rooms for the current chapter with the rolling
-- door open and shut; the Director gets the set that matches the door.
local rollingOpen = false
local spawnRooms: { chapter: number, open: { [string]: boolean }, shut: { [string]: boolean } }? =
	nil
local function applySpawnable()
	local s = spawnRooms
	if s then
		DirectorService.setSpawnable(s.chapter, if rollingOpen then s.open else s.shut)
	end
end

local function setRolling(fraction: number, open: boolean)
	local closed = built.rolling:GetAttribute("Closed")
	if typeof(closed) ~= "CFrame" then
		return
	end
	if open ~= rollingOpen then
		rollingOpen = open
		applySpawnable()
	end
	if open then
		built.rolling.CFrame = closed + Vector3.new(0, Layout.WallHeight - 1, 0)
		built.rolling.CanCollide = false
		built.rolling.Transparency = 0.5
	else
		-- Rises at most 4 studs while closing the way: a bear (5 tall) cannot slip under.
		built.rolling.CFrame = closed + Vector3.new(0, 4 * math.clamp(fraction, 0, 1), 0)
		built.rolling.CanCollide = true
		built.rolling.Transparency = 0
	end
end

local function setGate(open: boolean)
	local closed = built.gate:GetAttribute("Closed")
	if typeof(closed) ~= "CFrame" then
		return
	end
	built.gate.CFrame = if open then closed + Vector3.new(0, Layout.WallHeight - 1, 0) else closed
	built.gate.CanCollide = not open
	built.gate.Transparency = if open then 0.6 else 0
end

-- Items ------------------------------------------------------------------

local function carriedBy(itemId: string): Player?
	local p = carried[itemId]
	if p and p.Parent then
		return p
	end
	return nil
end

local function itemPart(itemId: string): BasePart?
	return built.objectives[itemId]
end

local function itemPrompt(itemId: string): ProximityPrompt?
	local part = itemPart(itemId)
	local pp = part and part:FindFirstChildOfClass("ProximityPrompt")
	return pp
end

local function setSlow(player: Player?, on: boolean)
	local character = player and player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.WalkSpeed <= 0 then
		return
	end
	hum.WalkSpeed = if on then Balance.WalkSpeed * SLOW else Balance.WalkSpeed
end

local function dropItem(itemId: string, at: Vector3?)
	local part = itemPart(itemId)
	if not part then
		return
	end
	local weld = part:FindFirstChild("Carry")
	if weld then
		weld:Destroy()
	end
	part.Anchored = true
	local where = at or part.Position
	part.CFrame = CFrame.new(Vector3.new(where.X, Layout.Origin.y + 1, where.Z))
	local light = part:FindFirstChild("Feixe")
	if light and light:IsA("SpotLight") then
		light.Enabled = false
	end
	setPrompt(itemPrompt(itemId), true)
	if itemId == "galao" then
		setSlow(carried[itemId], false)
	end
	carried[itemId] = nil
end

local function homeItem(itemId: string)
	dropItem(itemId, nil)
	local part = itemPart(itemId)
	local home = part and part:GetAttribute("Home")
	if part and typeof(home) == "CFrame" then
		part.CFrame = home
	end
end

local function carryItem(itemId: string, player: Player): boolean
	local part = itemPart(itemId)
	local root = rootOf(player)
	if not part or not root then
		return false
	end
	local old = carriedBy(itemId)
	if old and old ~= player then
		return false
	end
	part.Anchored = false
	part.CanCollide = false
	part.Massless = true
	part.CFrame = root.CFrame * CFrame.new(0, 0.6, 1.2)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "Carry"
	weld.Part0 = root
	weld.Part1 = part
	-- Stays in the map folder (welded, not parented to the character) so it
	-- survives the carrier leaving or respawning.
	weld.Parent = part
	local light = part:FindFirstChild("Feixe")
	if light and light:IsA("SpotLight") then
		light.Enabled = true
	end
	setPrompt(itemPrompt(itemId), false)
	carried[itemId] = player
	local o = nil
	for _, x in Layout.Objectives do
		if x.id == itemId then
			o = x
		end
	end
	if o and o.slow then
		setSlow(player, true)
	end
	return true
end

local function dropAllFrom(player: Player, fall: boolean?)
	for itemId, who in carried do
		if who == player and not (fall and not ChapterRule.dropOnFall(itemId)) then
			local root = rootOf(player)
			dropItem(itemId, if root then root.Position else nil)
			Toast.send(player, "DroppedItem")
		end
	end
end

local function clearPickups()
	for _, p in itemPickups do
		p:Destroy()
	end
	table.clear(itemPickups)
end

-- One pickup box on the floor (items, ammo). Taken through ItemService on
-- the server; the client only triggers the prompt.
local function makePickup(at: Vector3, itemId: string?, c: number): BasePart
	local box = Instance.new("Part")
	box.Name = "Item"
	box.Anchored = true
	box.CanCollide = false
	box.Size = Vector3.new(1.4, 1, 1.4)
	box.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0))
	-- Cycle 5 item 6: a real little thing (bag with heart, juice box, jar...)
	-- with a soft light, not a glowing cube.
	box.Material = Enum.Material.SmoothPlastic
	box.Color = Color3.fromRGB(220, 200, 90)
	ThingLooks.apply(box, itemId or "Municao")
	box:SetAttribute("ItemId", itemId or "Municao")
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = i18n.t("PromptTake", "pt")
	pp.ObjectText = i18n.t(if itemId then "Item" .. itemId else "ItemAmmoName", "pt")
	pp.HoldDuration = 0.2
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.GamepadKeyCode = Enum.KeyCode.ButtonB
	pp.Parent = box
	pp.Triggered:Connect(function(player)
		if not box.Parent or not standing(player) then
			return
		end
		local root = rootOf(player)
		if not root or (root.Position - box.Position).Magnitude > 12 then
			return
		end
		if itemId then
			local ok, reason = ItemService.grant(player, itemId)
			if not ok then
				Toast.send(player, reason or "CantNow")
				return
			end
			Toast.send(player, "ItemTaken")
		else
			PlayerState.addAmmo(player, "Pistol", 12)
			Toast.send(player, "ItemAmmo", 12)
		end
		box:Destroy()
	end)
	box.Parent = built.root:FindFirstChild("Cap" .. c)
	table.insert(itemPickups, box)
	return box
end

-- Director scope §6.5: fill half of this chapter's item points.
local function fillItems(c: number)
	clearPickups()
	local points = {}
	for _, p in built.itemPoints do
		if p:GetAttribute(CNames.Attr.Chapter) == c then
			table.insert(points, p)
		end
	end
	local want = math.floor(#points / 2)
	for _ = 1, want do
		local point = table.remove(points, math.random(1, #points)) :: BasePart
		local kind = point:GetAttribute(CNames.Attr.Category)
		-- E6: heal points give a suco (1 in 4 a kit: "pontos raros"), throw
		-- points a throwable (espuma is the rare one), ammo points ammo.
		local itemId: string? = nil
		if kind == "cura" then
			itemId = if math.random() < 0.25 then "Kit" else "Suco"
		elseif kind == "arremesso" then
			local r = math.random()
			itemId = if r < 0.2 then "Espuma" elseif r < 0.6 then "Gosma" else "Apito"
		end
		makePickup(point.Position, itemId, c)
	end
end

-- Kit cabinet in each rest room: one kit per bear per chapter (E6).
local cabinetTaken: { [string]: boolean } = {}

local function buildCabinets()
	for _, rr in Layout.RestRooms do
		local vol = built.volumes[rr.room]
		if vol then
			local at = Vector3.new(
				vol.Position.X + vol.Size.X / 2 - 2,
				1.5,
				vol.Position.Z + vol.Size.Z / 2 - 1.5
			)
			local cab = Instance.new("Part")
			cab.Name = "ArmarioCurativos"
			cab.Anchored = true
			cab.CanCollide = false
			cab.Size = Vector3.new(2.4, 3, 1.2)
			cab.CFrame = CFrame.new(Vector3.new(at.X, vol.Position.Y - vol.Size.Y / 2 + 1.5, at.Z))
			cab.Color = Color3.fromRGB(235, 235, 240)
			cab.Material = Enum.Material.SmoothPlastic
			cab.Parent = vol.Parent
			local pp = Instance.new("ProximityPrompt")
			pp.Name = "PegarKit"
			pp.ActionText = i18n.t("PromptKit", "pt")
			pp.ObjectText = i18n.t("ItemKit", "pt")
			pp.HoldDuration = 0.5
			pp.MaxActivationDistance = 8
			pp.RequiresLineOfSight = false
			pp.GamepadKeyCode = Enum.KeyCode.ButtonB
			pp.Parent = cab
			local room = rr.room
			pp.Triggered:Connect(function(player)
				local root = rootOf(player)
				if
					not root
					or not standing(player)
					or (root.Position - cab.Position).Magnitude > 12
				then
					return
				end
				local key = string.format("%d:%s:%d", player.UserId, room, chapter)
				if cabinetTaken[key] then
					Toast.send(player, "KitTaken")
					return
				end
				local ok, reason = ItemService.grant(player, "Kit")
				if not ok then
					Toast.send(player, reason or "CantNow")
					return
				end
				cabinetTaken[key] = true
				Toast.send(player, "ItemTaken")
			end)
		end
	end
end

local function resetCrates(c: number?)
	for _, box in built.crates do
		if c == nil or box:GetAttribute("Capitulo") == c then
			box:SetAttribute("Opened", false)
			local base = box:GetAttribute("BaseColor")
			if typeof(base) == "Color3" then
				box.Color = base
			end
			local pp = box:FindFirstChild("CratePrompt")
			if pp and pp:IsA("ProximityPrompt") then
				pp.Enabled = true
			end
		end
	end
end

local placeSpots: (number, { [string]: boolean }) -> ()

local function pickVariants(c: number)
	for id, f in built.variants do
		if f:GetAttribute(CNames.Attr.Chapter) == c then
			local options = f:GetAttribute(CNames.Attr.Options)
			local pick = math.random(1, if typeof(options) == "number" then options else 1)
			f:SetAttribute("Escolha", pick)
			for _, d in f:GetDescendants() do
				if d:IsA("BasePart") then
					local on = d.Parent and d.Parent.Name == "Opcao" .. pick
					d.CanCollide = on == true
					d.CanQuery = on == true
					d.Transparency = if on then 0 else 1
				end
			end
			if
				RunService:IsStudio()
				and Workspace:GetAttribute(CNames.Studio.DebugDirector) == true
			then
				print(string.format("[Diretor] variante %s: opcao %d", id, pick))
			end
		end
	end
	-- Defect 6: never spawn in a room the picked variant made unreachable.
	local picks: { [string]: number } = {}
	for id, f in built.variants do
		local pick = f:GetAttribute("Escolha")
		picks[id] = if typeof(pick) == "number" then pick else 1
	end
	local rooms = SpawnReach.rooms(Greybox, Layout, c, picks)
	-- Cycle 7c item 2: zombies spawn only where they can walk to the bears
	-- now; behind the shut rolling door (CorredorOeste in chapter 2) they
	-- reached the door, found no path and were removed (464, 1400).
	spawnRooms = {
		chapter = c,
		open = rooms,
		shut = SpawnReach.rooms(Greybox, Layout, c, picks, { [SpawnReach.Shutter] = true }),
	}
	applySpawnable()
	placeSpots(c, rooms)
end

-- Spawning ---------------------------------------------------------------

local function pointsOf(c: number, kind: string): { BasePart }
	local list = {}
	for _, p in built.zombiePoints do
		if
			p:GetAttribute(CNames.Attr.Chapter) == c
			and p:GetAttribute(CNames.Attr.Kind) == kind
			and DirectorService.canSpawnAt(p)
		then
			table.insert(list, p)
		end
	end
	return list
end

local function spawnAt(point: BasePart, typeName: string, wave: number)
	local jitter = Vector3.new(math.random(-2, 2), 4, math.random(-2, 2))
	ZombieService.enqueueAt(typeName :: any, wave, CFrame.new(point.Position + jitter), false)
end

-- Publishing -------------------------------------------------------------

local function phaseName(): string
	if state == "Resting" or state == "ClimaxPrep" or state == "FinalePrep" then
		return "build"
	elseif state == "Climax" then
		return "wave"
	elseif state == "Finale" then
		return if finalePause then "break" else "wave"
	elseif state == "Won" then
		return "clear"
	elseif state == "Lost" then
		return "lost"
	end
	return "campanha"
end

local function objectiveTarget(): Vector3?
	if state == "Resting" then
		local door = doorOf(roomFor(chapter), "saida")
		return if door then door.door.Position else nil
	end
	if state == "Escape" then
		return built.volumes[Layout.ExitZone].Position
	end
	if state == "Finale" and not finalePause then
		-- Item 4: a tripped yard breaker is the way to go.
		return YardBreakers.position()
	end
	if state ~= "Traversal" then
		return nil
	end
	local o = currentObjective()
	if not o then
		return nil
	end
	if o.tipo == "coletar" then
		-- Nearest thing still to find, from the first standing bear.
		local from: Vector3? = nil
		for _, p in connected() do
			local root = rootOf(p)
			if root and standing(p) then
				from = root.Position
				break
			end
		end
		local best: BasePart? = nil
		local bestD = math.huge
		for thing in chosenSpots[o.spots or ""] or {} do
			if thing:GetAttribute("Taken") ~= true then
				local d = if from then (thing.Position - from).Magnitude else 0
				if d < bestD then
					best, bestD = thing, d
				end
			end
		end
		return if best then best.Position else nil
	end
	if o.needs then
		local who = carriedBy(o.needs)
		if not who then
			local item = itemPart(o.needs)
			return if item then item.Position else nil
		end
	end
	if o.rest then
		local door = doorOf(o.zone or "", "entrada")
		return if door then door.door.Position else nil
	end
	local part = built.objectives[o.id]
	return if part then part.Position else nil
end

local function allInsideNextRoom(o: Objective): boolean
	local vol = built.volumes[o.zone or ""]
	if not vol then
		return false
	end
	local views = {}
	for _, player in connected() do
		local root = rootOf(player)
		table.insert(views, {
			state = bears[player].rule.state,
			inside = root ~= nil and inside(vol, root.Position),
		})
	end
	return ChapterRule.canClose(views)
end

local function present(): number
	local n = 0
	for player, b in bears do
		if player.Parent and b.rule.state ~= "Out" then
			n += 1
		end
	end
	return n
end

local function skipTally(): (number, number, number, number)
	local readyGot, holdGot = 0, 0
	local t = now()
	for player, b in bears do
		if player.Parent and b.rule.state ~= "Out" then
			if ready[player] then
				readyGot += 1
			end
			local h = holding[player]
			if h and t - h >= Balance.HoldSkip then
				holdGot += 1
			end
		end
	end
	local n = present()
	return readyGot, math.max(n, 1), holdGot, ChapterRule.skipNeed(n)
end

local function publish()
	local node = folder()
	node:SetAttribute("Mode", "campanha")
	node:SetAttribute("Phase", phaseName())
	node:SetAttribute("Act", actId)
	node:SetAttribute("Chapter", chapter)
	node:SetAttribute("ChapterState", state)
	local o = currentObjective()
	local key, a, b = "ObjDescanso", 0, 0
	if state == "Resting" then
		key = if chapter == 1 then "ObjInicio" else "ObjDescanso"
	elseif state == "ClimaxPrep" or state == "FinalePrep" then
		key, a = "ObjPrepara", math.ceil(clockLeft)
	elseif state == "Climax" then
		key, a = "ObjPorta", math.floor(progress * 100)
	elseif state == "Finale" then
		if finalePause then
			key, a = "ObjPausa", math.ceil(clockLeft)
		else
			key, a, b = "ObjPatio", finaleWave, finaleLeft
			if YardBreakers.outIndex() > 0 then
				key = "ObjDisjuntor"
			end
		end
	elseif state == "Escape" then
		key = "ObjPortao"
	elseif state == "Won" then
		key = "ObjVenceu"
	elseif state == "Lost" then
		key = "ObjPerdeu"
	elseif o then
		key = o.textKey
		if o.tipo == "coletar" then
			a, b = collected, o.count or 1
		end
		if o.rest and allInsideNextRoom(o) then
			key = "ObjFechar"
		end
		if o.rest and doorHold then
			key = "ObjSegurar"
			a = math.max(0, math.ceil(ChapterRule.DoorHold - (now() - (doorHold :: any).startedAt)))
		end
	end
	node:SetAttribute("ObjectiveId", if o then o.id else "")
	node:SetAttribute("ObjectiveKey", key)
	node:SetAttribute("ObjectiveA", a)
	node:SetAttribute("ObjectiveB", b)
	node:SetAttribute("ObjectiveProgress", progress)
	node:SetAttribute("ObjectiveTarget", objectiveTarget())
	node:SetAttribute("Clock", math.max(0, math.ceil(clockLeft)))
	node:SetAttribute("Wave", finaleWave)
	node:SetAttribute("RadioKey", if radio.untilAt > serverNow() then radio.key else "")
	local readyGot, readyNeed, holdGot, holdNeed = skipTally()
	node:SetAttribute("ReadyGot", readyGot)
	node:SetAttribute("ReadyNeed", readyNeed)
	node:SetAttribute("SkipGot", holdGot)
	node:SetAttribute("SkipNeed", holdNeed)
	node:SetAttribute("StatZumbis", stats.kills)
	node:SetAttribute("StatSalvos", stats.saves)
	local finished = if stats.finishedAt > 0 then stats.finishedAt else now()
	node:SetAttribute("StatTempo", math.floor(finished - stats.startedAt))
	local t = now()
	for player, rec in bears do
		if player.Parent then
			-- Solo automatic get-up pending: the HUD shows the solo line (defect 4).
			-- Set before CampState so a HUD refresh on CampState reads it fresh.
			player:SetAttribute("DownedSolo", rec.rule.state == "Downed" and rec.rule.autoAt ~= nil)
			player:SetAttribute("CampState", rec.rule.state)
			player:SetAttribute("DownedLeft", math.ceil(DownedRule.secondsLeft(rec.rule, t)))
			player:SetAttribute("CampEarned", earned[player.UserId] or 0)
		end
	end
end

-- Chapter flow -----------------------------------------------------------

local lose: () -> ()
local activateObjective: () -> ()
local startClimax: () -> ()
local startFinale: () -> ()

local function snapshotAll(c: number)
	local row = {}
	for _, player in connected() do
		local rec = PlayerState.get(player)
		if rec then
			row[player.UserId] = ChapterRule.snapshot(rec)
		end
	end
	checkpoints[c] = row
	ItemService.checkpoint(c)
	-- ADR-004: save at every checkpoint (rest-room door close, act end).
	for _, player in connected() do
		CampaignStore.saveLater(player)
	end
end

local function restoreWallet(player: Player, snap: ChapterRule.Wallet?)
	local rec = PlayerState.get(player)
	if not rec or not snap then
		return
	end
	ChapterRule.restore(rec, snap)
	-- Cycle 5 item 4: a retry never starts with less than pistol 12/72.
	AmmoRule.retryFloor(rec, Balance.Weapons.Pistol.mag :: number)
	PlayerState.mirror(player)
end

local function placeInRoom(player: Player, room: string, index: number)
	local spawns = built.spawns[room]
	if spawns and #spawns > 0 then
		PlayerState.place(player, spawns[(index - 1) % #spawns + 1])
	end
end

--[[
	Playtest: is this bear really inside the rest room? Waits for the body,
	then for the spawn watchdog (3 s) to finish, then checks the room volume.
	Fails with the position when the bear is anywhere else; near the world
	origin it says so, because that was the cycle 1 defect.
]]
local function checkInRoom(player: Player, check: string)
	if not Playtest.active() then
		return
	end
	local room = roomFor(chapter)
	local gen0, chapter0 = generation, chapter
	task.spawn(function()
		local deadline = os.clock() + 15
		while os.clock() < deadline and player.Parent and not rootOf(player) do
			task.wait(0.25)
		end
		if not rootOf(player) then
			Playtest.fail(check, "personagem nao apareceu em 15 s")
			return
		end
		task.wait(3.5)
		-- Cycle 6 B7: the bear may legitimately have left the room already
		-- ("capitulo 3" then at once "proximo" / "avancar"): no verdict then.
		if generation ~= gen0 or chapter ~= chapter0 or state ~= "Resting" then
			print(
				string.format(
					"[Playtest] %s pulado: estado %s cap %d (saiu da sala)",
					check,
					state,
					chapter
				)
			)
			return
		end
		local root = rootOf(player)
		local vol = built.volumes[room]
		if not root or not vol then
			Playtest.fail(check, "sem corpo ou sem volume " .. room)
			return
		end
		local pos = root.Position
		local where = string.format("(%.0f, %.1f, %.0f)", pos.X, pos.Y, pos.Z)
		if Vector3.new(pos.X, 0, pos.Z).Magnitude < 60 then
			Playtest.fail(check, "urso na origem do mundo " .. where)
		elseif not inside(vol, pos) then
			Playtest.fail(check, "fora da sala " .. room .. " " .. where)
		else
			Playtest.pass(check .. "_" .. room)
		end
	end)
end

local function removeRevive(b: BearRec)
	if b.revive then
		b.revive:Destroy()
		b.revive = nil
	end
	if b.alarm then
		b.alarm:Destroy()
		b.alarm = nil
	end
end

local function refreshObjectivePrompts()
	local o = currentObjective()
	for id, part in built.objectives do
		local pp = part:FindFirstChildOfClass("ProximityPrompt")
		if pp then
			local isItem = CARRY[id] == true
			if isItem then
				-- Items stay pickable when lying on the floor after their objective.
				local mine = o ~= nil and o.id == id and state == "Traversal"
				local done = part:GetAttribute("Taken") == true
					and part:GetAttribute("Used") ~= true
					and ChapterRule.carryPickup(state)
				pp.Enabled = carriedBy(id) == nil and (mine or done)
			else
				pp.Enabled = state == "Traversal" and o ~= nil and o.id == id
			end
		end
	end
	for spotsId, list in built.spots do
		local active = state == "Traversal"
			and o ~= nil
			and o.tipo == "coletar"
			and o.spots == spotsId
		local set = chosenSpots[spotsId] or {}
		for _, thing in list do
			local pp = thing:FindFirstChildOfClass("ProximityPrompt")
			if pp then
				pp.Enabled = active and set[thing] == true and thing:GetAttribute("Taken") ~= true
			end
		end
	end
end

-- Show or hide a spot thing (and any parts it carries).
local function showThing(thing: BasePart, on: boolean)
	thing.Transparency = if on then 0 else 1
	for _, d in thing:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = if on then (d:GetAttribute("BaseTransparency") or 0) :: number else 1
		elseif d:IsA("Light") then
			d.Enabled = on
		end
	end
end

-- Cycle 5 item 5: place this chapter's varying things in reachable rooms.
placeSpots = function(c: number, rooms: { [string]: boolean })
	collected = 0
	for _, o in Layout.objectivesFor(c) do
		local list = if o.spots then (Layout.Spots :: any)[o.spots] else nil
		if list then
			local picked = ObjectiveSpots.pick(list, rooms, o.count or 1, math.random)
			local bad = {}
			for _, sp in picked do
				if not rooms[sp.room] then
					table.insert(bad, sp.room)
				end
			end
			Playtest.check(
				"spots_reachable_" .. o.id,
				#bad == 0 and #picked == (o.count or 1),
				string.format("%d de %d, fora: %s", #picked, o.count or 1, table.concat(bad, ","))
			)
			if o.tipo == "coletar" then
				local set: { [BasePart]: boolean } = {}
				for _, thing in built.spots[o.spots :: string] or {} do
					local idx = thing:GetAttribute("Spot")
					local on = false
					for _, sp in picked do
						if list[idx :: number] == sp then
							on = true
						end
					end
					thing:SetAttribute("Taken", false)
					showThing(thing, on)
					if on then
						set[thing] = true
					end
				end
				chosenSpots[o.spots :: string] = set
			elseif o.tipo == "pegar" and picked[1] then
				local part = itemPart(o.id)
				local sp = picked[1]
				local cf = CFrame.new(Act1Builder.world(sp.x, sp.z, 0.8))
				if part then
					part:SetAttribute("Home", cf)
					if not carriedBy(o.id) then
						part.CFrame = cf
					end
				end
			end
			local names = {}
			for _, sp in picked do
				table.insert(names, sp.room)
			end
			print(string.format("[Ato1] %s em: %s", o.id, table.concat(names, ", ")))
		end
	end
end

local function setGrade(open: boolean)
	local g = built.grade
	local closed = g and g:GetAttribute("Closed")
	if not g or typeof(closed) ~= "CFrame" then
		return
	end
	local target = if open then closed + Vector3.new(0, Layout.WallHeight - 0.5, 0) else closed
	local delta = target.Position - g.Position
	g.CFrame = target
	for _, b in g:GetChildren() do
		if b:IsA("BasePart") then
			b.CFrame = b.CFrame + delta
		end
	end
	g.CanCollide = not open
	g:SetAttribute("Open", open)
end

local function enterChapter(c: number)
	chapter = c
	objectives = Layout.objectivesFor(c)
	objIndex = 0
	progress = -1
	clockLeft = 0
	finaleWave = 0
	finalePause = false
	folder():SetAttribute("UltimosZumbis", false)
	folder():SetAttribute("RetryAt", "")
	Act1Decor.setYardLevel(0)
	YardBreakers.fix()
	finaleSnap = nil
	lostFrom = nil
	doorHold = nil
	state = "Resting"
	table.clear(ready)
	table.clear(holding)
	DirectorService.setMode("off")
	local room = roomFor(c)
	for name, sl in built.spawnLocations do
		sl.Enabled = name == room
	end
	-- Exit door of this rest room closed until someone opens it.
	setDoor((doorOf(room, "saida") :: any).id, false)
	setPrompt(doorPrompts[(doorOf(room, "saida") :: any).id], true)
	-- Entrance door of the next room stays shut until its objective.
	if c < Layout.Chapters then
		local nextDoor = doorOf(roomFor(c + 1), "entrada")
		if nextDoor then
			setDoor(nextDoor.id, false)
			setPrompt(doorPrompts[nextDoor.id], false)
		end
	end
	for _, b in bears do
		DownedRule.newChapter(b.rule)
	end
	table.clear(fallsInChapter)
	DirectorRule.resetJuice(juice)
	pickVariants(c)
	fillItems(c)
	refreshObjectivePrompts()
	publish()
end

local function openExit(): boolean
	if state ~= "Resting" then
		return false
	end
	local nextState = ChapterRule.step(state, "exitOpened")
	if not nextState then
		return false
	end
	state = nextState
	local door = doorOf(roomFor(chapter), "saida")
	if door then
		setDoor(door.id, true)
		setPrompt(doorPrompts[door.id], false)
	end
	table.clear(ready)
	table.clear(holding)
	local opts = Layout.Director[chapter]
	DirectorService.setChapter(chapter, {
		maxWanderers = opts.maxWanderers,
		hordes = opts.hordes,
		area = built.areas[chapter] or 0,
		lava = if chapter >= 2 then 0.1 else 0,
	})
	DirectorService.setMode("on")
	-- Cycle 5 item 5: side rooms hold small groups (risk with a reward).
	local roomZombies = DirectorService.populateRooms(opts.roomGroup or 0, #connected())
	print(string.format("[Diretor] capitulo %d: %d zumbis nas salas", chapter, roomZombies))
	objIndex = 1
	activateObjective()
	-- E12: Seu Tobias opens every chapter on the radio.
	if chapter == 1 then
		say("Radio1", 6)
	elseif chapter == 2 then
		say("RadioCap2", 6)
	else
		say("RadioCap3", 6)
	end
	Playtest.pass(string.format("chapter%d_started", chapter))
	print(string.format("[Bears Bootcamp] campanha: capitulo %d comecou", chapter))
	return true
end

activateObjective = function()
	local o = currentObjective()
	if o and o.rest and doorHold then
		-- B10: Seu Tobias is opening it from the panel; shut until then.
		local door = doorOf(o.zone or "", "entrada")
		if door then
			setDoor(door.id, false)
			setPrompt(doorPrompts[door.id], false)
		end
	elseif o and o.rest then
		local door = doorOf(o.zone or "", "entrada")
		if door then
			setDoor(door.id, true)
			setPrompt(doorPrompts[door.id], true)
		end
	end
	refreshObjectivePrompts()
	publish()
end

local function completeObjective(id: string)
	local o = currentObjective()
	if not o or o.id ~= id then
		return
	end
	print("[Bears Bootcamp] campanha: objetivo " .. id .. " concluido")
	Playtest.pass("objective_" .. id)
	doneIds[id] = true
	if id == "lanterna" then
		bearLine("BearLanterna", true)
	end
	-- Cycle 5 item 5: each new step teaches one thing with one short line.
	local teach = ({
		lanterna = "RadioLuz",
		fusiveis = "TipPainel",
		painel = "TipItens",
		cantina = "RadioChave",
		chave = "TipChave",
		manivela = "RadioGalao",
		galao = "TipGalao",
		abastecer = "TipAbastecido",
	} :: { [string]: string })[id]
	if teach then
		task.delay(if id == "lanterna" then 2.5 else 0.5, say, teach, 6)
	end
	if o.opens == "grade" then
		setGrade(true)
		local panel = built.objectives[id]
		local lamp = panel and panel:FindFirstChild("Lampada")
		if lamp and lamp:IsA("BasePart") then
			lamp.Color = Color3.fromRGB(80, 220, 110)
		end
		local glow = panel and panel:FindFirstChild("Brilho")
		if glow and glow:IsA("PointLight") then
			glow.Color = Color3.fromRGB(120, 255, 150)
		end
	end
	if o.climax then
		objIndex += 1
		startClimax()
		return
	end
	if o.finale then
		objIndex += 1
		startFinale()
		return
	end
	objIndex += 1
	if o.id == "radio" then
		say("RadioPainel", 7)
		-- B10: the door stays shut until the horde is beaten or 40 s pass;
		-- the horde (6 + 2 per extra bear) comes from both ends.
		local size = 6 + 2 * math.max(0, #connected() - 1)
		doorHold = { startedAt = now(), size = size, killed = 0 }
		local gen = generation
		task.delay(4, function()
			if gen == generation and state == "Traversal" and chapter == 1 then
				DirectorService.spawnHordeEnds(size)
				bearLine("BearHorda", true)
			end
		end)
	end
	activateObjective()
end

-- "coletar": one of the chosen things was picked up (fuse, key).
local function takeSpot(player: Player, thing: BasePart)
	local o = currentObjective()
	if state ~= "Traversal" or not o or o.tipo ~= "coletar" then
		return
	end
	if thing:GetAttribute("Coletar") ~= o.id or thing:GetAttribute("Taken") == true then
		return
	end
	local set = chosenSpots[o.spots or ""]
	if not set or not set[thing] then
		return
	end
	thing:SetAttribute("Taken", true)
	showThing(thing, false)
	collected += 1
	Toast.send(player, if o.id == "chave" then "PickedKey" else "PickedFuse")
	if o.id == "fusiveis" and collected == 1 then
		say("TipFusivel", 6)
	end
	if collected >= (o.count or 1) then
		completeObjective(o.id)
	else
		refreshObjectivePrompts()
		publish()
	end
end

local function closeDoor(player: Player?): (boolean, string?)
	if state ~= "Traversal" then
		return false, "CantNow"
	end
	local o = currentObjective()
	if not o or not o.rest then
		return false, "CantNow"
	end
	local vol = built.volumes[o.zone or ""]
	if player then
		local root = rootOf(player)
		if not standing(player) or not root or not inside(vol, root.Position) then
			return false, "WaitAll"
		end
	end
	if not allInsideNextRoom(o) then
		for _, p in connected() do
			if bears[p].rule.state == "Downed" then
				return false, "WaitDowned"
			end
		end
		return false, "WaitAll"
	end
	local nextState = ChapterRule.step(state, "doorClosed")
	if not nextState then
		return false, "CantNow"
	end
	local door = doorOf(o.zone or "", "entrada") :: Act1Builder.DoorInfo
	setDoor(door.id, false)
	setPrompt(doorPrompts[door.id], false)
	ZombieService.clear()
	DirectorService.setMode("off")
	local done = chapter
	local peaks, relaxes = DirectorService.counts()
	print(
		string.format(
			"[Bears Bootcamp] campanha: capitulo %d concluido (picos %d, descansos %d)",
			done,
			peaks,
			relaxes
		)
	)
	pay(ChapterRule.Config.ChapterPay, "ChapterPay")
	-- Rest room: energy back to 100, out bears go to the rescue beds.
	local room = o.zone or ""
	local beds: { BasePart } = built.beds[room] or {}
	local bedIndex = 0
	for _, p in connected() do
		local b = bears[p]
		if b.rule.state == "Standing" then
			PlayerState.setHealth(p, Balance.Health)
		elseif b.rule.state == "Out" then
			bedIndex += 1
			local bed = beds[bedIndex]
			if bed then
				b.bed = bed
				PlayerState.place(p, bed.CFrame + Vector3.new(0, 2, 0))
				local pp = bed:FindFirstChildOfClass("ProximityPrompt")
				if pp then
					pp:SetAttribute("Target", p.UserId)
					pp:SetAttribute("OwnerId", p.UserId)
					pp.Enabled = true
				end
			end
		end
	end
	Playtest.pass(string.format("chapter%d_finished", done))
	say("RadioDescanso", 5)
	bearLine("BearDescanso")
	enterChapter(done + 1)
	tellStory(done + 1)
	snapshotAll(chapter)
	return true, nil
end

-- Climax: cantina rolling door ------------------------------------------

local function waitPrep(gen: number, seconds: number): boolean
	-- The cantina / courtyard ammo boxes come back at every prep and pause.
	AmmoBoxes.refresh(chapter)
	-- Cycle 6 item 7: every prep and pause starts with full energy.
	for _, p in connected() do
		if standing(p) then
			PlayerState.setHealth(p, Balance.Health)
		end
	end
	clockLeft = seconds
	skipNow = false
	table.clear(ready)
	table.clear(holding)
	while clockLeft > 0 do
		if gen ~= generation then
			return false
		end
		if skipNow then
			break
		end
		local readyGot, readyNeed, holdGot, holdNeed = skipTally()
		if readyGot >= readyNeed or holdGot >= holdNeed then
			break
		end
		publish()
		task.wait(0.25)
		if not PauseService.frozen() then
			clockLeft -= 0.25
		end
	end
	clockLeft = 0
	skipNow = false
	table.clear(ready)
	table.clear(holding)
	return gen == generation
end

local function cantinaOccupied(): boolean
	local vol = built.volumes.Cantina
	for _, p in connected() do
		local root = rootOf(p)
		if standing(p) and root and inside(vol, root.Position) then
			return true
		end
	end
	return false
end

startClimax = function()
	local nextState = ChapterRule.step(state, "climax")
	if not nextState then
		return
	end
	state = nextState
	generation += 1
	local gen = generation
	DirectorService.setMode("locked")
	say("RadioCantina", 6)
	-- The school bell rings.
	chime("rbxasset://sounds/electronicpingshort.wav", 0.6)
	task.delay(0.4, chime, "rbxasset://sounds/electronicpingshort.wav", 0.6)
	Playtest.pass("climax_started")
	print("[Bears Bootcamp] campanha: climax da cantina")
	task.spawn(function()
		if not waitPrep(gen, ChapterRule.Config.ClimaxPrep) then
			return
		end
		state = ChapterRule.step(state, "prepDone") or state
		climaxElapsed = 0
		progress = 0
		local nextHorde = 0
		local northSouth = pointsOf(2, "onda")
		while gen == generation and progress < 1 do
			if PauseService.frozen() then
				publish()
				task.wait(0.25)
				continue
			end
			if skipNow then
				climaxElapsed = ChapterRule.Config.ClimaxBar
			end
			-- The bar only fills while a standing bear holds the cantina.
			if cantinaOccupied() or skipNow then
				climaxElapsed += 0.25
			end
			progress = ChapterRule.climaxProgress(climaxElapsed)
			setRolling(progress, false)
			nextHorde -= 0.25
			if nextHorde <= 0 and progress < 1 and #northSouth > 0 then
				nextHorde = ChapterRule.Config.ClimaxEvery
				local size = ChapterRule.climaxHorde(#connected())
				for i = 1, size do
					local point = northSouth[(i % #northSouth) + 1]
					spawnAt(point, if math.random() < 0.1 then "Lava" else "Zombie", 1)
				end
			end
			publish()
			task.wait(0.25)
		end
		skipNow = false
		if gen ~= generation then
			return
		end
		setRolling(1, true)
		say("RadioCantinaFim", 6)
		progress = -1
		state = ChapterRule.step(state, "climaxDone") or state
		objIndex += 1
		DirectorService.setMode("on")
		Playtest.pass("climax_finished")
		print("[Bears Bootcamp] campanha: porta da cantina aberta")
		activateObjective()
		-- Cycle 5 item 5: the way to the nurse's room is an escape. A small
		-- scripted group comes from behind (4 + 2 per extra bear), then the
		-- director keeps its normal pace.
		task.delay(3, function()
			if gen == generation and state == "Traversal" and chapter == 2 then
				local n = DirectorService.spawnHorde(4 + 2 * math.max(0, #connected() - 1))
				say("RadioFuga", 6)
				Playtest.check("escape_group_ch2", n > 0, "nenhum zumbi")
			end
		end)
	end)
end

-- Finale: generator, three waves, back gate ------------------------------

local function setRestBarrier(room: string, on: boolean)
	for _, info in built.doors do
		if info.room == room then
			info.barrier.CanCollide = on
		end
	end
end

startFinale = function()
	local nextState = ChapterRule.step(state, "finale")
	if not nextState then
		return
	end
	state = nextState
	generation += 1
	local gen = generation
	DirectorService.setMode("off")
	ZombieService.clear()
	-- B8: checkpoint at the start of FinalePrep (R$, weapons, ammo, items,
	-- materials, the build pieces already standing).
	do
		local wallets, mats = {}, {}
		for _, p in connected() do
			local rec = PlayerState.get(p)
			if rec then
				wallets[p.UserId] = ChapterRule.snapshot(rec)
				mats[p.UserId] = {
					pieces = rec.pieces,
					wood = rec.wood,
					stone = rec.stone,
					metal = rec.metal,
					traps = rec.traps,
				}
			end
		end
		local pieces = {}
		local cover = Workspace:FindFirstChild(DNames.Cover)
		for _, c in if cover then cover:GetChildren() else {} do
			pieces[c] = true
		end
		ItemService.checkpoint(FINALE_ITEMS)
		finaleSnap = { wallets = wallets, mats = mats, pieces = pieces, objIndex = objIndex }
	end
	say("RadioGerador", 7)
	Playtest.pass("finale_started")
	print("[Bears Bootcamp] campanha: gerador ligado, preparacao do final")
	task.spawn(function()
		if not waitPrep(gen, ChapterRule.Config.FinalePrep) then
			return
		end
		state = ChapterRule.step(state, "prepDone") or state
		local plan = ChapterRule.finalePlan(#connected(), math.random)
		local entrances = pointsOf(3, "onda")
		local breakerStart = math.random(1, #BreakerRule.Spots)
		for index, wave in ipairs(plan) do
			finaleWave = index
			finalePause = false
			-- No safe room during a wave: zombies may follow into the enfermaria.
			setRestBarrier(roomFor(3), false)
			local released = 0
			local groups = math.max(1, math.ceil(wave.quota / 4))
			local interval = math.min(14, wave.clock * 0.6 / groups)
			local nextAt = 0
			local deadline = wave.clock
			local t = 0
			local tripAt = BreakerRule.tripAt(wave.clock)
			local tripped = false
			if index == 2 then
				say("RadioOnda2", 5)
			end
			-- B9: the King comes late in wave 3; warn when it is released.
			local kingWarned = false
			-- B9: a solo bear may get up by itself once per finale wave.
			if #connected() <= 1 then
				for _, b in bears do
					DownedRule.newChapter(b.rule)
				end
			end
			Playtest.pass(string.format("finale_wave%d_started", index))
			print(string.format("[Bears Bootcamp] campanha: onda %d cota %d", index, wave.quota))
			while gen == generation do
				if PauseService.frozen() then
					publish()
					task.wait(0.2)
					continue
				end
				if skipNow then
					released = wave.quota
					YardBreakers.fix()
					-- Through the kill path, so "Zumbis afastados" counts them.
					ZombieService.defeatAll()
				end
				-- Item 4: one breaker trips per wave; while it is out the
				-- release clock pauses (never while no body is alive).
				if not tripped and t >= tripAt and released < wave.quota then
					tripped = true
					if YardBreakers.trip(BreakerRule.pick(index, breakerStart)) then
						say("RadioDisjuntor", 6)
						Playtest.pass(string.format("breaker_out_wave%d", index), true)
					end
				end
				if released < wave.quota and (t >= nextAt or t >= deadline) then
					local batch = math.min(wave.quota - released, math.random(3, 5))
					if t >= deadline then
						batch = wave.quota - released
					end
					-- B9: solo 5 / duo 8 bodies alive at once; the rest later.
					local standingNow = 0
					for _, p in connected() do
						if standing(p) then
							standingNow += 1
						end
					end
					batch = ChapterRule.release(
						batch,
						ZombieService.remaining(),
						ChapterRule.finaleCap(math.max(1, standingNow))
					)
					for _ = 1, batch do
						released += 1
						local point = entrances[math.random(1, #entrances)]
						spawnAt(point, wave.call[released] or "Zombie", index)
						if wave.call[released] == "King" and not kingWarned then
							kingWarned = true
							folder():SetAttribute("KingWarn", os.clock())
							say("RadioOnda3", 5)
						end
					end
					if batch > 0 then
						nextAt = t + interval
					end
				end
				finaleLeft = (wave.quota - released) + ZombieService.remaining()
				folder():SetAttribute(
					"UltimosZumbis",
					ChapterRule.showLast(released >= wave.quota, ZombieService.remaining())
				)
				if released >= wave.quota and ZombieService.remaining() == 0 then
					break
				end
				publish()
				task.wait(0.2)
				if
					BreakerRule.clockRuns(YardBreakers.outIndex() > 0, ZombieService.remaining())
				then
					t += 0.2
				end
			end
			skipNow = false
			YardBreakers.fix()
			folder():SetAttribute("UltimosZumbis", false)
			if gen ~= generation then
				return
			end
			setRestBarrier(roomFor(3), true)
			pay(ChapterRule.Config.WavePay[index] or 0, "WavePay")
			-- Item 3: one group of courtyard lamps comes on per wave cleared.
			Act1Decor.setYardLevel(index)
			Playtest.pass(string.format("finale_wave%d_cleared", index))
			if index < 3 then
				finalePause = true
				for _, p in connected() do
					if standing(p) then
						PlayerState.setHealth(p, Balance.Health)
					end
				end
				-- B9: at the first pause, one edge hint for bears who can buy
				-- the Pump (campaign price) and do not have it.
				if index == 1 then
					local price = Balance.weaponPrice("Pump", true)
					for _, p in connected() do
						local rec = PlayerState.get(p)
						if
							rec
							and not rec.owned.Pump
							and rec.owned.Pistol
							and rec.coins >= price
						then
							Toast.send(p, "PumpHint")
						end
					end
				end
				if not waitPrep(gen, ChapterRule.Config.FinalePause) then
					return
				end
				finalePause = false
			end
		end
		if gen ~= generation then
			return
		end
		finaleWave = 0
		setGate(true)
		state = ChapterRule.step(state, "wavesDone") or state
		say("RadioPortao", 5)
		task.delay(1, bearLine, "BearPortao", true)
		print("[Bears Bootcamp] campanha: portao dos fundos aberto")
		objIndex = #objectives
		activateObjective()
	end)
end

local function win()
	local nextState = ChapterRule.step(state, "allAtExit")
	if not nextState then
		return
	end
	state = nextState
	generation += 1
	stats.finishedAt = now()
	DirectorService.setMode("off")
	ZombieService.clear()
	pay(ChapterRule.Config.ActPay, "ActPay")
	-- Act 1 done: act 2 unlocked; the wallet with the act pay is the new save.
	for _, p in connected() do
		CampaignStore.markAct(p, 2)
	end
	snapshotAll(chapter)
	-- B4: the end card speaks alone (its Tobias line names the bairro).
	radio.untilAt = 0
	folder():SetAttribute("BearLine", "")
	Playtest.pass("act_victory")
	Playtest.check(
		"victory_kills_counted",
		stats.kills > 0,
		"Zumbis afastados = 0 depois das ondas do final"
	)
	print(
		string.format(
			"[Bears Bootcamp] campanha: VITORIA do ato (%d zumbis, %d salvos, %d s)",
			stats.kills,
			stats.saves,
			math.floor(stats.finishedAt - stats.startedAt)
		)
	)
	publish()
end

lose = function()
	if not ChapterRule.isActive(state) then
		return
	end
	local nextState = ChapterRule.step(state, "groupDown")
	if not nextState then
		return
	end
	lostFrom = state
	state = nextState
	generation += 1
	skipNow = false
	DirectorService.setMode("off")
	ZombieService.clear()
	YardBreakers.fix()
	radio.untilAt = 0
	folder():SetAttribute("BearLine", "")
	-- B8: tell the Game Over card where "Jogar de novo" goes.
	folder():SetAttribute(
		"RetryAt",
		if ChapterRule.finaleRetry(lostFrom, chapter, Layout.Chapters, finaleSnap ~= nil)
			then "gerador"
			else ""
	)
	Playtest.pass("defeat")
	print(string.format("[Bears Bootcamp] campanha: derrota no capitulo %d", chapter))
	publish()
end

-- Resets the map pieces that belong to chapters >= c (retry) or all of them.
local function resetMap(fromChapter: number)
	for _, o in Layout.Objectives do
		if o.chapter >= fromChapter and CARRY[o.id] then
			homeItem(o.id)
			pickedOnce[o.id] = nil
			local part = itemPart(o.id)
			if part then
				part:SetAttribute("Taken", false)
				part:SetAttribute("Used", false)
			end
		end
	end
	if fromChapter <= 1 then
		setGrade(false)
	end
	if fromChapter <= 2 then
		setRolling(0, false)
	end
	setGate(false)
	setRestBarrier(roomFor(3), true)
	for c = fromChapter, Layout.Chapters do
		resetCrates(c)
	end
	for id, info in built.doors do
		if info.chapter >= fromChapter then
			setDoor(id, false)
		end
	end
	for _, list in built.beds do
		for _, bed in list do
			local pp = bed:FindFirstChildOfClass("ProximityPrompt")
			if pp then
				pp.Enabled = false
				pp:SetAttribute("Target", nil)
				pp:SetAttribute("OwnerId", nil)
			end
		end
	end
end

local function restart(toChapter: number, wallets: { [number]: ChapterRule.Wallet }?, check: string)
	generation += 1
	ZombieService.clear()
	DirectorService.setMode("off")
	resetMap(toChapter)
	local room = roomFor(toChapter)
	local index = 0
	for _, p in connected() do
		index += 1
		local b = bears[p]
		DownedRule.reset(b.rule)
		fallsInChapter[p] = nil
		DirectorRule.resetJuice(juice)
		removeRevive(b)
		b.bed = nil
		if wallets then
			restoreWallet(p, wallets[p.UserId])
		end
		PlayerState.setStand(p, Balance.Health)
		CombatService.sync(p)
		placeInRoom(p, room, index)
	end
	-- The inventory goes back to the checkpoint, so the cabinet opens again.
	table.clear(cabinetTaken)
	AmmoBoxes.reset()
	if check == "spawn_retry" then
		ItemService.restore(toChapter)
	elseif check == "spawn_restart_act" then
		ItemService.resetAll()
	end
	enterChapter(toChapter)
	for _, p in connected() do
		checkInRoom(p, check)
	end
	if wallets == nil then
		snapshotAll(toChapter)
	end
end

-- B8: back to the start of FinalePrep by the generator.
local function retryFinale()
	local snap = finaleSnap :: any
	generation += 1
	ZombieService.clear()
	DirectorService.setMode("off")
	YardBreakers.fix()
	Act1Decor.setYardLevel(0)
	setGate(false)
	setRestBarrier(roomFor(chapter), true)
	finaleWave = 0
	finalePause = false
	folder():SetAttribute("UltimosZumbis", false)
	folder():SetAttribute("RetryAt", "")
	-- Pieces built since FinalePrep began are taken down.
	local cover = Workspace:FindFirstChild(DNames.Cover)
	for _, c in if cover then cover:GetChildren() else {} do
		if not snap.pieces[c] then
			c:Destroy()
		end
	end
	local spots = ChapterRule.finaleSpots(#connected())
	for index, p in connected() do
		local b = bears[p]
		DownedRule.reset(b.rule)
		removeRevive(b)
		b.bed = nil
		fallsInChapter[p] = nil
		restoreWallet(p, snap.wallets[p.UserId])
		local rec = PlayerState.get(p) :: any
		local m = snap.mats[p.UserId]
		if rec and m then
			rec.pieces, rec.wood, rec.stone, rec.metal, rec.traps =
				m.pieces, m.wood, m.stone, m.metal, m.traps
			PlayerState.mirror(p)
		end
		PlayerState.setStand(p, Balance.Health)
		CombatService.sync(p)
		local at = spots[index]
		PlayerState.place(p, CFrame.new(Act1Builder.world(at[1], at[2], 3)))
	end
	ItemService.restore(FINALE_ITEMS)
	DirectorRule.resetJuice(juice)
	state = "Traversal"
	objIndex = snap.objIndex
	lostFrom = nil
	startFinale()
end

local function retry()
	if state == "Won" then
		CampaignService.restartAct()
		return
	end
	if state ~= "Lost" then
		return
	end
	if ChapterRule.finaleRetry(lostFrom, chapter, Layout.Chapters, finaleSnap ~= nil) then
		retryFinale()
		Playtest.pass("retry_finale_checkpoint")
		print("[Bears Bootcamp] campanha: tentar de novo no gerador (inicio da preparacao)")
		return
	end
	local c = chapter
	restart(c, checkpoints[c], "spawn_retry")
	Playtest.pass("retry_checkpoint")
	for _, p in connected() do
		local rec = PlayerState.get(p)
		if rec and rec.owned.Pistol then
			Playtest.check(
				"retry_ammo_floor",
				rec.pistolMag >= 12 and rec.pistolReserve >= 72,
				string.format("pistola %d/%d", rec.pistolMag, rec.pistolReserve)
			)
		end
	end
	print(string.format("[Bears Bootcamp] campanha: tentar de novo no capitulo %d", c))
end

function CampaignService.restartAct()
	if state ~= "Lost" and state ~= "Won" then
		return
	end
	stats.kills = 0
	stats.saves = 0
	table.clear(linesPlayed)
	table.clear(storyPlayed)
	stats.startedAt = now()
	stats.finishedAt = 0
	table.clear(earned)
	restart(1, actWallets, "spawn_restart_act")
	checkpoints = {}
	snapshotAll(1)
	folder():SetAttribute("ActCard", serverNow())
	print("[Bears Bootcamp] campanha: ato recomecado")
end

-- Downed / out / rescue --------------------------------------------------

local function makeRevivePrompt(player: Player, b: BearRec)
	removeRevive(b)
	local root = rootOf(player)
	if not root then
		return
	end
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Levantar"
	pp.ActionText = i18n.t("PromptRevive", "pt")
	pp.ObjectText = player.DisplayName
	pp.HoldDuration = DownedRule.Config.ReviveHold
	pp.MaxActivationDistance = DownedRule.Config.ReviveRange
	pp.RequiresLineOfSight = false
	pp.GamepadKeyCode = Enum.KeyCode.ButtonB
	pp:SetAttribute("OwnerId", player.UserId)
	pp.Parent = root
	b.revive = pp
	pp.Triggered:Connect(function(helper)
		if helper == player or not standing(helper) or bears[player] ~= b then
			return
		end
		local a = rootOf(helper)
		local target = rootOf(player)
		if
			not a
			or not target
			or (a.Position - target.Position).Magnitude > DownedRule.Config.ReviveRange + 1.5
		then
			return
		end
		local energy = DownedRule.revive(b.rule)
		if not energy then
			return
		end
		removeRevive(b)
		PlayerState.setStand(player, energy)
		CombatService.sync(player)
		stats.saves += 1
		Toast.send(player, "Revived")
		Playtest.pass("revive")
		publish()
	end)
end

-- Despertador (E6): a teammate holding one wakes this bear where it lies.
local function makeAlarmPrompt(player: Player, b: BearRec)
	local root = rootOf(player)
	if not root then
		return
	end
	local spec = (Balance.CampaignItems :: any).Despertador
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Despertador"
	pp.ActionText = i18n.t("PromptAlarm", "pt")
	pp.ObjectText = player.DisplayName
	pp.HoldDuration = spec.hold
	pp.MaxActivationDistance = spec.range
	pp.RequiresLineOfSight = false
	pp.GamepadKeyCode = Enum.KeyCode.ButtonB
	pp:SetAttribute("OwnerId", player.UserId)
	pp.Parent = root
	b.alarm = pp
	pp.Triggered:Connect(function(helper)
		if helper == player or not standing(helper) or bears[player] ~= b then
			return
		end
		if b.rule.state ~= "Out" or not ChapterRule.isActive(state) then
			return
		end
		local a = rootOf(helper)
		local target = rootOf(player)
		if not a or not target or (a.Position - target.Position).Magnitude > spec.range + 1.5 then
			return
		end
		if not ItemService.takeAlarm(helper) then
			Toast.send(helper, "NeedAlarm")
			return
		end
		local energy = DownedRule.wake(b.rule)
		if not energy then
			return
		end
		removeRevive(b)
		PlayerState.setStand(player, spec.energy or energy)
		CombatService.sync(player)
		stats.saves += 1
		Toast.send(player, "Woke")
		Playtest.pass("alarm_wake")
		publish()
	end)
end

local function goOut(player: Player, b: BearRec)
	removeRevive(b)
	dropAllFrom(player)
	PlayerState.setOut(player)
	CombatService.sync(player)
	Toast.send(player, "OutHelp")
	makeAlarmPrompt(player, b)
end

-- Every fall is logged in Studio so "first fall or second?" is decidable.
local function logFall(
	player: Player,
	solo: boolean,
	autoUsedBefore: boolean,
	stateBefore: string,
	outcome: string
)
	local before = fallsInChapter[player] or 0
	fallsInChapter[player] = before + 1
	if not RunService:IsStudio() then
		return
	end
	print(
		string.format(
			"[Queda] %s cap=%d estado=%s solo=%s autoUsed=%s antes=%s resultado=%s quedas_no_cap=%d",
			player.Name,
			chapter,
			state,
			tostring(solo),
			tostring(autoUsedBefore),
			stateBefore,
			outcome,
			before + 1
		)
	)
	if solo and stateBefore == "Standing" then
		local tag = string.format("solo_first_fall_ch%d", chapter)
		if before == 0 then
			Playtest.check(tag, outcome == "auto", "primeira queda deu " .. outcome)
		elseif outcome == "lose" then
			print(
				string.format(
					"[Queda] segunda queda solo no capitulo %d: fim de jogo (regra D3)",
					chapter
				)
			)
		end
	end
end

local function onZero(player: Player, _rec: PlayerState.Record)
	local b = bears[player]
	if not b or not ChapterRule.isActive(state) then
		-- Outside a chapter (rest room, end screens) nobody falls.
		PlayerState.setHealth(player, 1)
		return
	end
	local solo = #connected() <= 1
	local autoUsedBefore = b.rule.autoUsed
	local stateBefore = b.rule.state
	local outcome = DownedRule.fall(b.rule, now(), solo)
	logFall(player, solo, autoUsedBefore, stateBefore, outcome)
	PlayerState.setDown(player)
	CombatService.sync(player)
	dropAllFrom(player, true)
	DirectorService.downed(player)
	if outcome == "lose" then
		lose()
		return
	end
	if outcome == "auto" then
		-- The edge banner says it (DownedSolo); no toast on top of it.
		publish()
		return
	end
	makeRevivePrompt(player, b)
	Toast.send(player, "DownedHelp")
	bearLine("BearCaiu")
	for _, other in connected() do
		local ob = bears[other]
		if other ~= player and ob and not ob.hinted then
			ob.hinted = true
			Toast.send(other, "HelpHint")
		end
	end
end

local function onHitDowned(player: Player, _rec: PlayerState.Record, amount: number)
	local b = bears[player]
	if not b then
		return
	end
	local out = DownedRule.hitWhileDowned(b.rule, amount)
	if DownedRule.ignoredByZombies(b.rule) then
		PlayerState.setIgnored(player, true)
	end
	if out then
		goOut(player, b)
	end
end

local function hookBed(bed: BasePart)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "Acordar"
	pp.ActionText = i18n.t("PromptWake", "pt")
	pp.HoldDuration = DownedRule.Config.BedHold
	pp.MaxActivationDistance = 8
	pp.RequiresLineOfSight = false
	pp.GamepadKeyCode = Enum.KeyCode.ButtonB
	pp.Enabled = false
	pp.Parent = bed
	pp.Triggered:Connect(function(helper)
		local targetId = pp:GetAttribute("Target")
		if typeof(targetId) ~= "number" or helper.UserId == targetId or not standing(helper) then
			return
		end
		local a = rootOf(helper)
		if not a or (a.Position - bed.Position).Magnitude > 10 then
			return
		end
		local target = Players:GetPlayerByUserId(targetId)
		local b = target and bears[target]
		if not target or not b then
			return
		end
		local energy = DownedRule.wake(b.rule)
		if not energy then
			return
		end
		pp.Enabled = false
		pp:SetAttribute("Target", nil)
		pp:SetAttribute("OwnerId", nil)
		b.bed = nil
		removeRevive(b)
		PlayerState.setStand(target, energy)
		if state == "Resting" then
			PlayerState.setHealth(target, Balance.Health)
		end
		CombatService.sync(target)
		PlayerState.place(target, bed.CFrame + Vector3.new(0, 3, 3))
		stats.saves += 1
		Toast.send(target, "Woke")
		Playtest.pass("wake")
		publish()
	end)
end

-- E5-S5: the group's energy stayed under 40 for 20 s -> one suco near the
-- bear with the least energy: the nearest free heal point within 60 studs,
-- else on the floor 4 studs in front of that bear. Once per chapter.
local function juiceTick(t: number)
	local energies = {}
	local lowest: Player? = nil
	local lowestE = math.huge
	for _, p in connected() do
		local b = bears[p]
		local rec = PlayerState.get(p)
		if b and rec and b.rule.state ~= "Out" then
			local e = if b.rule.state == "Standing" then rec.health else 0
			table.insert(energies, e)
			if b.rule.state == "Standing" and e < lowestE then
				lowestE = e
				lowest = p
			end
		end
	end
	if not DirectorRule.juiceStep(juice, DirectorRule.averageEnergy(energies), t) then
		return
	end
	local root = lowest and rootOf(lowest)
	if not root then
		return
	end
	local at: Vector3? = nil
	local bestD = 60
	for _, point in built.itemPoints do
		if point:GetAttribute(CNames.Attr.Category) == "cura" then
			local d = (point.Position - root.Position).Magnitude
			local taken = false
			for _, box in itemPickups do
				if box.Parent and (box.Position - point.Position).Magnitude < 2 then
					taken = true
					break
				end
			end
			if d < bestD and not taken then
				bestD = d
				at = point.Position
			end
		end
	end
	if not at then
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(1, 0, 0)
		local ahead = root.Position + flat * 4
		at = Vector3.new(ahead.X, Layout.Origin.y, ahead.Z)
	end
	makePickup(at :: Vector3, "Suco", chapter)
	Playtest.pass(string.format("director_juice_ch%d", chapter))
	if RunService:IsStudio() and Workspace:GetAttribute(CNames.Studio.DebugDirector) == true then
		print(string.format("[Diretor] suco extra em (%.0f, %.0f, %.0f)", at.X, at.Y, at.Z))
	end
end

-- Tick (4 Hz) -------------------------------------------------------------

local function tick()
	local t = now()
	for player, b in bears do
		if player.Parent then
			local r = DownedRule.tick(b.rule, t)
			if r == "out" then
				goOut(player, b)
			elseif r == "up" then
				PlayerState.setStand(player, DownedRule.Config.ReviveEnergy)
				CombatService.sync(player)
				if RunService:IsStudio() then
					print(
						string.format(
							"[Queda] %s levantou sozinho (cap=%d, energia %d)",
							player.Name,
							chapter,
							DownedRule.Config.ReviveEnergy
						)
					)
				end
				Playtest.pass(string.format("solo_getup_ch%d", chapter))
				publish()
			end
		end
	end
	if ChapterRule.isActive(state) then
		local list = {}
		for _, player in connected() do
			table.insert(list, bears[player].rule)
		end
		if DownedRule.groupDefeated(list) then
			lose()
		end
		juiceTick(t)
	end
	if state == "Resting" then
		local readyGot, readyNeed, holdGot, holdNeed = skipTally()
		if readyGot >= readyNeed or holdGot >= holdNeed then
			openExit()
		end
	elseif state == "Traversal" then
		local o = currentObjective()
		if o and o.tipo == "chegar" and not o.rest and not o.exit then
			local vol = built.objectives[o.id]
			for _, p in connected() do
				local root = rootOf(p)
				if standing(p) and root and inside(vol, root.Position) then
					completeObjective(o.id)
					break
				end
			end
		elseif o and o.rest and doorHold then
			local h = doorHold :: any
			if ChapterRule.doorOpens(t - h.startedAt, h.size, h.killed) then
				doorHold = nil
				say("RadioPortaAberta", 5)
				Playtest.pass("ch1_door_hold_opened", true)
				activateObjective()
			end
		elseif o and o.rest then
			local door = doorOf(o.zone or "", "entrada")
			if door then
				setDoor(door.id, true, allInsideNextRoom(o))
			end
		end
	elseif state == "Escape" then
		local vol = built.volumes[Layout.ExitZone]
		local views = {}
		for _, p in connected() do
			local root = rootOf(p)
			table.insert(
				views,
				{ state = bears[p].rule.state, inside = root ~= nil and inside(vol, root.Position) }
			)
		end
		if ChapterRule.allAtExit(views) then
			win()
		end
	end
	publish()
end

-- Prompts on map pieces --------------------------------------------------

local function hookObjectives()
	for id, part in built.objectives do
		local pp = part:FindFirstChildOfClass("ProximityPrompt")
		if pp then
			pp.GamepadKeyCode = Enum.KeyCode.ButtonB
			pp.Enabled = false
			pp.Triggered:Connect(function(player)
				local pickup = CARRY[id] and ChapterRule.carryPickup(state)
				if (state ~= "Traversal" and not pickup) or not standing(player) then
					return
				end
				local root = rootOf(player)
				if not root or (root.Position - part.Position).Magnitude > 14 then
					return
				end
				local o = currentObjective()
				if CARRY[id] then
					if carriedBy(id) then
						return
					end
					if carryItem(id, player) then
						if not pickedOnce[id] then
							pickedOnce[id] = true
							Toast.send(player, PICKED[id] or "ItemTaken")
						end
						if o and o.id == id and state == "Traversal" then
							part:SetAttribute("Taken", true)
							completeObjective(id)
						end
						refreshObjectivePrompts()
					end
					return
				end
				if not o or o.id ~= id then
					return
				end
				if o.needs and carriedBy(o.needs) ~= player then
					Toast.send(player, NEED[o.needs] or "NeedCrank")
					return
				end
				if o.needs == "galao" then
					setSlow(player, false)
				end
				if o.needs then
					-- The crank goes into the generator.
					local crank = itemPart(o.needs)
					local weld = crank and crank:FindFirstChild("Carry")
					if weld then
						weld:Destroy()
					end
					if crank then
						crank.Anchored = true
						crank.Parent = part.Parent
						crank.CFrame = part.CFrame * CFrame.new(part.Size.X / 2 + 0.6, 0, 0)
						crank:SetAttribute("Used", true)
					end
					carried[o.needs] = nil
				end
				completeObjective(id)
			end)
		end
	end
	for _, list in built.spots do
		for _, thing in list do
			local pp = thing:FindFirstChildOfClass("ProximityPrompt")
			if pp then
				pp.GamepadKeyCode = Enum.KeyCode.ButtonB
				pp.Triggered:Connect(function(player)
					local root = rootOf(player)
					if
						not root
						or not standing(player)
						or (root.Position - thing.Position).Magnitude > 14
					then
						return
					end
					takeSpot(player, thing)
				end)
			end
		end
	end
	for id, info in built.doors do
		local pp = Instance.new("ProximityPrompt")
		pp.Name = "Porta"
		pp.ActionText =
			i18n.t(if info.side == "saida" then "PromptOpenDoor" else "PromptCloseDoor", "pt")
		pp.ObjectText = i18n.t("RestRoom", "pt")
		pp.HoldDuration = 1
		-- Defect 3: the prompt sits on the rest-room side of the door, at chest
		-- height, always shown (other prompts never hide it), and reachable
		-- from a few steps inside the room on touch, mouse and gamepad.
		pp.MaxActivationDistance = 12
		pp.RequiresLineOfSight = false
		pp.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		pp.ClickablePrompt = true
		pp.GamepadKeyCode = Enum.KeyCode.ButtonB
		pp.Enabled = false
		local anchor = Instance.new("Attachment")
		anchor.Name = "PromptLado"
		local vol = built.volumes[info.room]
		local inward = Vector3.zero
		if vol then
			local d = info.door.CFrame:PointToObjectSpace(vol.Position)
			inward = if math.abs(d.X) >= math.abs(d.Z)
				then Vector3.new(math.sign(d.X), 0, 0)
				else Vector3.new(0, 0, math.sign(d.Z))
		end
		-- Door centre is 4 studs up; drop to ~3 studs and step 2.5 into the room.
		anchor.Position = inward * 2.5 + Vector3.new(0, -1, 0)
		anchor.Parent = info.door
		pp.Parent = anchor
		doorPrompts[id] = pp
		pp.Triggered:Connect(function(player)
			local root = rootOf(player)
			if
				not root
				or (root.Position - info.door.Position).Magnitude > 16
				or not standing(player)
			then
				return
			end
			if info.side == "saida" then
				if info.room == roomFor(chapter) and openExit() then
					Toast.send(player, "DoorOpened")
				end
			else
				local ok, reason = closeDoor(player)
				if not ok and reason then
					Toast.send(player, reason)
				end
			end
		end)
	end
	for _, list in built.beds do
		for _, bed in list do
			hookBed(bed)
		end
	end
	if Playtest.active() then
		local bad = {}
		for id, info in built.doors do
			local anchor = info.door:FindFirstChild("PromptLado")
			local vol = built.volumes[info.room]
			if not anchor or not anchor:IsA("Attachment") or not vol then
				table.insert(bad, id)
			elseif not inside(vol, anchor.WorldPosition) then
				table.insert(bad, id .. " fora da sala")
			end
		end
		Playtest.check("door_prompts_room_side", #bad == 0, table.concat(bad, ", "))
	end
end

-- Map contract check (E2-S5) over the live tags.
local function runTagCheck(): { string }
	local entries: { TagCheck.Entry } = {}
	for _, tagName in CNames.Tags :: { [string]: string } do
		for _, inst in CollectionService:GetTagged(tagName) do
			if inst:IsDescendantOf(built.root) then
				table.insert(entries, { tag = tagName, attrs = inst:GetAttributes() })
			end
		end
	end
	local expected: { [number]: { string } } = {}
	for c = 1, Layout.Chapters do
		expected[c] = {}
		for _, o in Layout.objectivesFor(c) do
			table.insert(expected[c], o.id)
		end
	end
	return TagCheck.run(entries, Layout.Chapters, expected)
end

-- Public API ---------------------------------------------------------------

function CampaignService.start()
	if started then
		return
	end
	started = true
	local resolved, warnUnknown = Acts.resolve(
		if game.PlaceId ~= 0 then game.PlaceId else nil,
		Workspace:GetAttribute(CNames.ActIdAttr)
	)
	actId = resolved
	if warnUnknown then
		warn("[Bears Bootcamp] ActId desconhecido, usando ato1")
	end
	built = Act1Builder.build()
	Act1Builder.setDebug(
		built,
		RunService:IsStudio() and Workspace:GetAttribute(CNames.Studio.DebugMap) == true
	)
	local problems = runTagCheck()
	if #problems > 0 then
		for _, msg in problems do
			warn("[Bears Bootcamp] checagem de etiquetas: " .. msg)
		end
		Playtest.fail("tag_check", table.concat(problems, "; "))
	else
		Playtest.pass("tag_check")
	end
	if Playtest.active() then
		-- Finding 4: one ceiling per indoor rectangle; Zoom camera in campaign.
		local want, got = 0, 0
		for _, r in Layout.Rects do
			if Greybox.roofed(r.kind) then
				want += 1
				if built.root:FindFirstChild("Teto_" .. r.id, true) then
					got += 1
				end
			end
		end
		Playtest.check("ceilings", got == want, string.format("%d de %d tetos", got, want))
		local starter = game:GetService("StarterPlayer")
		Playtest.check(
			"camera_zoom_occlusion",
			starter.DevCameraOcclusionMode == Enum.DevCameraOcclusionMode.Zoom
				and starter.CameraMaxZoomDistance <= 22,
			string.format(
				"%s max %d",
				starter.DevCameraOcclusionMode.Name,
				starter.CameraMaxZoomDistance
			)
		)
	end
	hookObjectives()
	buildCabinets()
	AmmoBoxes.build({
		chapter = function()
			return chapter
		end,
		standing = standing,
		rootOf = rootOf,
		parent = built.root,
		floorY = Layout.Origin.y,
	})
	YardBreakers.build({
		parent = built.root,
		canFix = function(player: Player, body: BasePart): boolean
			local root = rootOf(player)
			return state == "Finale"
				and standing(player)
				and root ~= nil
				and (root.Position - body.Position).Magnitude <= 12
		end,
		fixed = function(_player: Player)
			say("RadioDisjuntorOk", 4)
			Playtest.pass("breaker_fixed", true)
			publish()
		end,
	})
	ShopService.useExtra(function(player, id)
		-- B9: campaign-only Pump price (defense keeps Balance.Weapons.Pump.price).
		if id == "Pump" then
			local rec = PlayerState.get(player)
			if not rec then
				return true, "CantNow"
			end
			if rec.owned.Pump then
				return true, "Owned"
			end
			local previous = Balance.previousWeapon("Pump" :: any)
			if previous and not rec.owned[previous] then
				return true, "Locked"
			end
			if not PlayerState.trySpend(player, Balance.weaponPrice("Pump", true)) then
				return true, "NeedCoins"
			end
			PlayerState.grantWeapon(player, "Pump")
			-- Cycle 7b item 2: the campaign Pump comes with a full reserve.
			PlayerState.addAmmo(player, "Pump", AmmoRule.PumpBuyReserve)
			return true, nil
		end
		if not ItemService.isItem(id) then
			return false, nil
		end
		return true, ItemService.buy(player, id)
	end)
	-- Cycle 7b item 1: FinalePrep and finale pauses sell anywhere (Pump and
	-- Pump ammo without walking back to Descanso2). Standing bears only.
	ShopService.useAnywhere(function(player)
		return standing(player) and ChapterRule.shopAnywhere(state, phaseName())
	end)
	ItemService.start({
		standing = standing,
		active = function()
			return state ~= "Lost" and state ~= "Won"
		end,
	})
	PlayerState.bindFallRule({ onZero = onZero, onHitDowned = onHitDowned })
	PlayerState.bindHurt(function(player, amount)
		DirectorService.damage(player, amount)
	end)
	PlayerState.bindSpawn(function(player)
		-- Mid-chapter joiners appear beside a standing teammate; otherwise in the rest room.
		if ChapterRule.isActive(state) then
			for _, other in connected() do
				local root = rootOf(other)
				if other ~= player and root and standing(other) then
					return root.CFrame * CFrame.new(3, 0, 0)
				end
			end
		end
		local spawns = built.spawns[roomFor(chapter)]
		return if spawns and #spawns > 0 then spawns[math.random(1, #spawns)] else nil
	end)
	-- E7: the bear who lands the final hit takes that zombie's R$ (scope §8).
	-- Kills with no bear behind them (tower, skipped wave) split as before.
	-- Director polish: an edge warning sign and a low alarm when a horde comes.
	DirectorService.onHorde(function(count)
		folder():SetAttribute("HordeAt", serverNow())
		folder():SetAttribute("HordeCount", count)
		chime("rbxasset://sounds/electronicpingshort.wav", 0.45, 0.6)
		task.delay(0.22, chime, "rbxasset://sounds/electronicpingshort.wav", 0.45, 0.6)
		Playtest.pass("horde_warning", true)
	end)
	-- E12-S6: defeated zombies turn into light-blue mist (defense keeps cubes).
	ZombieService.setDissolve(Mist.puff)
	-- Cycle 6 item 1: free slots inside the spawn room, and an out-of-sight
	-- point for lost or stuck bodies (finale/climax: wave entrances).
	ZombieService.setAreaLookup(function(at: Vector3)
		local o = Layout.Origin
		local r = Greybox.find(Layout.Rects, at.X - o.x, at.Z - o.z)
		if not r then
			return nil
		end
		return { x0 = r.x0 + o.x, z0 = r.z0 + o.z, x1 = r.x1 + o.x, z1 = r.z1 + o.z }
	end)
	ZombieService.setReplace(function(_from: Vector3)
		if state == "Finale" or state == "Climax" then
			return DirectorService.replacePoint({ "onda", "bando" })
		end
		return DirectorService.replacePoint({ "bando", "errante" })
	end)
	ZombieService.setKillPay(function(attacker, coins, _typeName)
		local list = connected()
		if attacker and bears[attacker] and attacker.Parent then
			PlayerState.addCoins(attacker, coins)
			Toast.send(attacker, "KillPay", coins)
			earned[attacker.UserId] = (earned[attacker.UserId] or 0) + coins
		elseif #list > 0 then
			local share = math.floor(coins / #list)
			for _, p in list do
				if share > 0 then
					PlayerState.addCoins(p, share)
					earned[p.UserId] = (earned[p.UserId] or 0) + share
				end
			end
		end
	end)
	-- Defect 7: every defeated zombie counts, in traversals, climax and finale.
	ZombieService.onKilled(function(at, _typeName, _attacker)
		stats.kills += 1
		if doorHold then
			(doorHold :: any).killed += 1
		end
		DirectorService.killed(at)
		if chapter == 1 then
			bearLine("BearZumbi", true)
		end
	end)
	DirectorService.start({
		standing = standing,
		bears = connected,
	})
	CampaignStore.bindWallet(function(player)
		local row = checkpoints[chapter]
		return row and row[player.UserId]
	end)
	CampaignStore.start(connected)
	if Playtest.active() then
		Playtest.check(
			"store_studio_memory",
			CampaignStore.mode() == "memoria (Studio)",
			"modo " .. CampaignStore.mode()
		)
	end
	stats.startedAt = now()
	enterChapter(1)
	folder():SetAttribute("ActCard", serverNow())
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.25 then
			acc = 0
			tick()
		end
	end)
	Playtest.pass("campaign_mode", true)
	print(string.format("[Bears Bootcamp] campanha: %s pronto (Workspace.%s)", actId, CNames.Root))
end

local joining: { [Player]: boolean } = {}

function CampaignService.join(player: Player)
	if bears[player] or joining[player] then
		return
	end
	-- E7-S2: saved R$, weapons and ammo (in Studio from the memory store).
	joining[player] = true
	local saved = CampaignStore.load(player)
	joining[player] = nil
	if not player.Parent then
		if saved then
			task.spawn(CampaignStore.release, player, saved)
		end
		return
	end
	bears[player] = {
		rule = DownedRule.new(),
		revive = nil,
		alarm = nil,
		bed = nil,
		hinted = false,
	}
	ItemService.join(player)
	-- E8: a free bear (and its role) before the first body loads.
	BearService.join(player)
	PlayerState.onJoin(player, true, true)
	PlayerState.markStarted(player)
	if saved then
		CampaignStore.apply(player, saved)
	end
	local rec = PlayerState.get(player)
	if rec then
		local snap = ChapterRule.snapshot(rec)
		actWallets[player.UserId] = actWallets[player.UserId] or snap
		checkpoints[chapter] = checkpoints[chapter] or {}
		checkpoints[chapter][player.UserId] = checkpoints[chapter][player.UserId]
			or ChapterRule.snapshot(rec)
	end
	checkInRoom(player, "player_spawned")
	if chapter == 1 and state == "Resting" then
		tellStory(1)
	end
	publish()
end

function CampaignService.leave(player: Player)
	local b = bears[player]
	if not b then
		return
	end
	-- Save the last checkpoint (mid-chapter goes back to the rest room).
	task.spawn(CampaignStore.leave, player)
	dropAllFrom(player)
	removeRevive(b)
	ItemService.leave(player)
	bears[player] = nil
	fallsInChapter[player] = nil
	holding[player] = nil
	ready[player] = nil
	DirectorService.forget(player)
end

-- RemoteActions hook: returns handled, reason.
function CampaignService.handleAction(
	player: Player,
	action: string,
	a: any,
	_b: any
): (boolean, string?)
	if ItemService.handle(player, action, a, _b) then
		return true, nil
	end
	if action == "bear" then
		BearService.choose(player, a, state == "Resting")
		return true, nil
	elseif action == "role" then
		-- In the campaign the role follows the bear (Funções -> Urso).
		Toast.send(player, "RoleFromBear")
		return true, "Blocked"
	elseif action == "retry" then
		retry()
		return true, nil
	elseif action == "restartAct" then
		CampaignService.restartAct()
		return true, nil
	elseif action == "ready" then
		if
			(
				state == "Resting"
				or state == "ClimaxPrep"
				or state == "FinalePrep"
				or (state == "Finale" and finalePause)
			) and standing(player)
		then
			ready[player] = true
			publish()
		end
		return true, nil
	elseif action == "skip" then
		if a == true and standing(player) then
			holding[player] = holding[player] or now()
		else
			holding[player] = nil
		end
		return true, nil
	elseif
		action == "teleport"
		or action == "night"
		or action == "crate"
		or action == "challenge"
		or action == "claim"
	then
		-- "claim" is the weekly reward and writes WeekService's DataStore:
		-- off in the campaign (only CampaignStore saves, ADR-004).
		Toast.send(player, "NotInCampaign")
		return true, "Blocked"
	end
	return false, nil
end

-- Playtest driver: the current rest room's exit door and the way out of it.
function CampaignService.restExit(): (Vector3?, Vector3?)
	local room = roomFor(chapter)
	local info = doorOf(room, "saida")
	local vol = built.volumes[room]
	if not info or not vol then
		return nil, nil
	end
	local pos = info.door.Position
	local away = pos - vol.Position
	-- Doors sit in axis-aligned walls: snap to the dominant axis.
	local flat = if math.abs(away.X) >= math.abs(away.Z)
		then Vector3.new(math.sign(away.X), 0, 0)
		else Vector3.new(0, 0, math.sign(away.Z))
	if flat.Magnitude < 0.5 then
		return nil, nil
	end
	return Vector3.new(pos.X, vol.Position.Y, pos.Z), flat
end

-- Read-only view for the debug hooks and the playtest driver.
-- Studio checks: the bear's downed-rule state ("Standing", "Downed", "Out").
function CampaignService.bearState(player: Player): string?
	local b = bears[player]
	return if b then b.rule.state else nil
end

function CampaignService.snapshot(): { [string]: any }
	local o = currentObjective()
	return {
		state = state,
		chapter = chapter,
		objective = if o then o.id else "",
		finaleWave = finaleWave,
		finalePause = finalePause,
		kills = stats.kills,
		done = table.clone(doneIds),
		grade = built.grade and built.grade:GetAttribute("Open") == true,
		collected = collected,
		breaker = YardBreakers.outIndex(),
		doorHold = doorHold ~= nil,
		finaleCheckpoint = finaleSnap ~= nil,
	}
end

-- Studio-only debug commands (callers must gate on RunService:IsStudio()).
function CampaignService.debug(cmd: string, arg: any): string
	if not RunService:IsStudio() then
		return "so no Studio"
	end
	local list = connected()
	if cmd == "estado" then
		local o = currentObjective()
		return string.format(
			"%s cap=%d obj=%s onda=%d",
			state,
			chapter,
			if o then o.id else "-",
			finaleWave
		)
	elseif cmd == "proximo" then
		local target = objectiveTarget()
		if not target then
			return "sem alvo"
		end
		for index, p in list do
			if standing(p) then
				PlayerState.place(
					p,
					CFrame.new(target + Vector3.new(-4 - index * 2, 3, index * 2 - 4))
				)
			end
		end
		return "teleportados"
	elseif cmd == "avancar" then
		if state == "Resting" then
			return if openExit() then "porta aberta" else "nao abriu"
		elseif
			state == "ClimaxPrep"
			or state == "FinalePrep"
			or state == "Climax"
			or state == "Finale"
		then
			skipNow = true
			return "pulando " .. state
		elseif state == "Escape" then
			local vol = built.volumes[Layout.ExitZone]
			for index, p in list do
				if standing(p) then
					PlayerState.place(
						p,
						CFrame.new(vol.Position + Vector3.new(index * 2 - 4, -3, 0))
					)
				end
			end
			return "na saida"
		elseif state == "Traversal" then
			local o = currentObjective()
			if not o then
				return "sem objetivo"
			end
			local first = list[1]
			for _, p in list do
				if standing(p) then
					first = p
					break
				end
			end
			if o.tipo == "coletar" then
				local n = 0
				for thing in chosenSpots[o.spots or ""] or {} do
					if first and thing:GetAttribute("Taken") ~= true then
						takeSpot(first, thing)
						n += 1
					end
				end
				return string.format("coletou %s (%d)", o.id, n)
			elseif o.tipo == "pegar" then
				local item = itemPart(o.id)
				if first and item and carryItem(o.id, first) then
					item:SetAttribute("Taken", true)
					completeObjective(o.id)
					refreshObjectivePrompts()
				end
				return "pegou " .. o.id
			elseif o.tipo == "usar" then
				if o.needs and first and carriedBy(o.needs) == nil then
					carryItem(o.needs, first)
				end
				if o.needs then
					setSlow(carriedBy(o.needs), false)
					local crank = itemPart(o.needs)
					local weld = crank and crank:FindFirstChild("Carry")
					if weld then
						weld:Destroy()
					end
					if crank then
						crank.Anchored = true
						crank:SetAttribute("Used", true)
					end
					carried[o.needs] = nil
				end
				completeObjective(o.id)
				return "usou " .. o.id
			elseif o.rest then
				if doorHold then
					doorHold = nil
					activateObjective()
				end
				local vol = built.volumes[o.zone or ""]
				for index, p in list do
					if standing(p) then
						PlayerState.place(
							p,
							CFrame.new(vol.Position + Vector3.new(index * 2 - 4, -3, 0))
						)
					end
				end
				task.wait(0.3)
				local ok, reason = closeDoor(nil)
				return if ok then "porta fechada" else ("nao fechou: " .. tostring(reason))
			else
				completeObjective(o.id)
				return "chegou " .. o.id
			end
		end
		return "nada a fazer em " .. state
	elseif cmd == "capitulo" then
		local c = tonumber(arg)
		if not c or c < 1 or c > Layout.Chapters then
			return "capitulo invalido"
		end
		state = "Lost"
		restart(c, nil, "spawn_chapter_jump")
		return "capitulo " .. c
	elseif cmd == "cair" then
		local p = list[1]
		if p then
			-- Skip the spawn protection and hit gate so the knock-down always lands.
			local rec = PlayerState.get(p)
			if rec then
				rec.safeUntil = 0
				rec.lastHit = 0
			end
			PlayerState.hurt(p, 1000, nil)
		end
		local b = p and bears[p]
		return string.format(
			"caiu: %s autoUsed=%s quedas_no_cap=%d",
			if b then b.rule.state else "-",
			if b then tostring(b.rule.autoUsed) else "-",
			if p then fallsInChapter[p] or 0 else 0
		)
	elseif cmd == "derrota" then
		for _, p in list do
			local b = bears[p]
			if b.rule.state ~= "Out" then
				b.rule.state = "Out"
				goOut(p, b)
			end
		end
		tick()
		return "derrota: " .. state
	elseif cmd == "energia" then
		-- Sets every standing bear's energy (E5-S5 test: "energia 20", wait 20 s).
		local n = math.clamp(tonumber(arg) or 20, 1, Balance.Health)
		for _, p in list do
			if standing(p) then
				PlayerState.setHealth(p, n)
			end
		end
		return string.format("energia %d (suco extra apos 20 s abaixo de 40)", n)
	elseif cmd == "levantar" then
		for _, p in list do
			local b = bears[p]
			if b.rule.state ~= "Standing" then
				DownedRule.reset(b.rule)
				removeRevive(b)
				PlayerState.setStand(p, Balance.Health)
				CombatService.sync(p)
			end
		end
		return "todos de pe"
	elseif cmd == "perder" then
		-- Cycle 6 item 1d: "perder" throws one live zombie under the map,
		-- "perder corte" removes its root like the engine does.
		local cut = arg == "corte"
		local ok = ZombieService.debugLoseOne(cut)
		return string.format(
			"perder%s: %s (perdidos %d, presos %d)",
			if cut then " corte" else "",
			if ok then "feito" else "nenhum zumbi vivo",
			ZombieService.lostCount(),
			ZombieService.stuckCount()
		)
	elseif cmd == "disjuntor" then
		-- Item 4: trips a yard breaker, or switches the tripped one back.
		if YardBreakers.outIndex() > 0 then
			YardBreakers.fix()
			say("RadioDisjuntorOk", 4)
			publish()
			return "disjuntor religado"
		end
		local ok = YardBreakers.trip(math.random(1, #BreakerRule.Spots))
		publish()
		return if ok then "disjuntor caiu " .. YardBreakers.outIndex() else "nao caiu"
	elseif cmd == "matar" then
		ZombieService.clear()
		return "zumbis limpos"
	elseif cmd == "tentar" then
		retry()
		return "tentar: " .. state
	elseif cmd == "dinheiro" then
		local n = tonumber(arg) or 100
		for _, p in list do
			PlayerState.addCoins(p, math.clamp(n, 0, 5000))
		end
		return "dinheiro +" .. n
	elseif cmd == "horda" then
		return "horda " .. DirectorService.spawnHorde(tonumber(arg) or 6)
	elseif cmd == "item" then
		-- item <Kit|Suco|Apito|Gosma|Espuma|Despertador>: one to every bear.
		local id = if typeof(arg) == "string" then arg else ""
		if not ItemService.isItem(id) then
			return "item invalido"
		end
		local given = 0
		for _, p in list do
			if ItemService.grant(p, id) then
				given += 1
			end
		end
		return string.format("item %s para %d", id, given)
	end
	return "comando desconhecido: " .. cmd
end

return CampaignService
