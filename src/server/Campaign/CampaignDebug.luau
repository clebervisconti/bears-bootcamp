--!strict
--[[
	Studio-only debug hooks for the campaign. Nothing here runs outside
	Studio: init.server only calls start() when RunService:IsStudio(), and
	start() checks again.

	1. BindableFunction ServerScriptService.CampanhaDebug:
	     game.ServerScriptService.CampanhaDebug:Invoke("avancar")
	2. Workspace attribute CampanhaCmd (string, e.g. "proximo" or "capitulo 3").
	   The server runs it, clears it, and writes CampanhaCmdResult.
	3. Workspace attribute PlaytestDrive = true (with PlaytestAuto = true):
	   drives Act 1 start to finish by itself, tests a defeat and the
	   checkpoint retry in chapter 2, and prints PASS/FAIL markers.

	Commands: estado, proximo, avancar, capitulo <n>, cair (prints autoUsed
	and the falls in this chapter), levantar,
	derrota, tentar, matar, disjuntor (trip / switch back a yard breaker), dinheiro <n>, horda <n>, item <Id>, energia <n>,
	perder [corte] (cycle 6: one live zombie under the map / without root).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local CNames = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Campaign")
		:WaitForChild("Names")
)

local CampaignService = require(script.Parent.CampaignService)
local ItemService = require(script.Parent.ItemService)
local Playtest = require(script.Parent.Playtest)
local PlayerState = require(script.Parent.Parent.Defense.PlayerState)
local ZombieService = require(script.Parent.Parent.Defense.ZombieService)

local CampaignDebug = {}

local function run(line: string): string
	local cmd, arg = string.match(line, "^%s*(%S+)%s*(.-)%s*$")
	if not cmd then
		return "vazio"
	end
	local ok, result = pcall(CampaignService.debug, cmd, if arg ~= "" then arg else nil)
	if not ok then
		return "erro: " .. tostring(result)
	end
	return result
end

local function waitFor(pred: () -> boolean, seconds: number): boolean
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		if pred() then
			return true
		end
		task.wait(0.25)
	end
	return pred()
end

local function snap(): { [string]: any }
	return CampaignService.snapshot()
end

local function coinsOf(player: Player): number
	local rec = PlayerState.get(player)
	return if rec then rec.coins else -1
end

-- Defect 2 check: every body part must be in the Players group, and the bear
-- must really walk out through the open rest-room door (PlayerDoor barrier).
local function walkOut(player: Player)
	local character = player.Character
	if not character then
		Playtest.fail("drive_collision_groups", "sem personagem")
		return
	end
	local wrong = {}
	for _, inst in character:GetDescendants() do
		if inst:IsA("BasePart") and inst.CollisionGroup ~= "Players" then
			table.insert(wrong, inst.Name .. "=" .. inst.CollisionGroup)
		end
	end
	Playtest.check("drive_collision_groups", #wrong == 0, table.concat(wrong, ", "))
	run("avancar") -- opens the Descanso0 exit door
	task.wait(0.5)
	local doorPos, outward = CampaignService.restExit()
	local hum = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not doorPos or not outward or not hum or not root or not root:IsA("BasePart") then
		Playtest.fail("drive_walk_out", "sem porta ou sem humanoide")
		return
	end
	-- Start 6 studs inside the door, then walk 10 studs past it.
	PlayerState.place(player, CFrame.new(doorPos - outward * 6 + Vector3.new(0, 1, 0)))
	task.wait(0.3)
	local goal = doorPos + outward * 10
	hum:MoveTo(Vector3.new(goal.X, root.Position.Y, goal.Z))
	local passed = waitFor(function()
		return (root.Position - doorPos):Dot(outward) > 4
	end, 6)
	Playtest.check(
		"drive_walk_out",
		passed,
		string.format(
			"parou em (%.1f, %.1f, %.1f) antes da BarreiraZumbi",
			root.Position.X,
			root.Position.Y,
			root.Position.Z
		)
	)
end

-- E6 check through the real server path: suco heals, kit heals after the
-- 3 s hold, a throw leaves the slot empty. Runs once, in chapter 1.
local function itemCheck(player: Player)
	local rec = PlayerState.get(player)
	if not rec then
		Playtest.fail("drive_items", "sem registro")
		return
	end
	run("item Suco")
	run("item Kit")
	run("item Apito")
	PlayerState.setHealth(player, 40)
	ItemService.handle(player, "item", "suco", nil)
	task.wait(1.4)
	Playtest.check("drive_item_suco", rec.health >= 59, string.format("energia %d", rec.health))
	ItemService.handle(player, "item", "kit", nil)
	task.wait(3.4)
	Playtest.check("drive_item_kit", rec.health >= 100, string.format("energia %d", rec.health))
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local target = if root and root:IsA("BasePart")
		then root.Position + Vector3.new(12, 0, 0)
		else nil
	ItemService.handle(player, "item", "throw", target)
	local inv = ItemService.inventory(player)
	Playtest.check(
		"drive_item_throw",
		inv ~= nil and inv.throwN == 0,
		"arremessavel ainda no inventario"
	)
end

-- Finding 3: a solo bear's first fall in a chapter gets up by itself after
-- 3 s with 50 energy (DownedRule). Checked in chapter 1 and after a retry.
local function fallCheck(player: Player, tag: string)
	local rec = PlayerState.get(player)
	if not rec or #Players:GetPlayers() ~= 1 then
		print("[Queda] " .. tag .. ": pulado (precisa de 1 jogador)")
		return
	end
	local result = run("cair")
	print("[Queda] " .. tag .. " -> " .. result)
	local downed = waitFor(function()
		return CampaignService.bearState(player) == "Downed"
	end, 1)
	Playtest.check(
		tag .. "_downed",
		downed,
		"estado " .. tostring(CampaignService.bearState(player))
	)
	local up = waitFor(function()
		return CampaignService.bearState(player) == "Standing"
	end, 4.5)
	Playtest.check(
		tag .. "_getup",
		up and snap().state ~= "Lost" and rec.health == 50,
		string.format(
			"estado %s, campanha %s, energia %d",
			tostring(CampaignService.bearState(player)),
			tostring(snap().state),
			rec.health
		)
	)
end

-- Drives the whole act. Each step must make progress within its timeout.
local function drive()
	local player: Player? = nil
	if
		not waitFor(function()
			player = Players:GetPlayers()[1]
			return player ~= nil and player.Character ~= nil
		end, 30)
	then
		Playtest.fail("drive", "nenhum jogador em 30 s")
		Playtest.finish()
		return
	end
	-- Let the spawn watchdog and the player_spawned check (3.5 s) finish first.
	task.wait(4.5)
	if player then
		walkOut(player)
	end
	local testedDefeat = false
	local testedItems = false
	local testedLost = false
	local testedBreaker = false
	local testedFinaleRetry = false
	local coinsAtPrep: number? = nil
	local steps = 0
	local lastKey = ""
	local sameFor = 0
	while steps < 200 do
		steps += 1
		local s = snap()
		if s.state == "Won" then
			break
		end
		if s.state == "Lost" then
			run("tentar")
			task.wait(4.5) -- spawn_retry check
			continue
		end
		if not testedItems and s.chapter == 1 and s.state == "Traversal" and player then
			testedItems = true
			itemCheck(player)
			fallCheck(player, "drive_solo_fall_ch1")
		end
		-- In chapter 2, after leaving the rest room: force a defeat, then retry
		-- and check the R$ came back to the checkpoint.
		if not testedDefeat and s.chapter == 2 and s.state == "Traversal" and player then
			testedDefeat = true
			local before = coinsOf(player)
			run("dinheiro 77")
			run("derrota")
			local lost = waitFor(function()
				return snap().state == "Lost"
			end, 5)
			Playtest.check("drive_defeat", lost, "estado " .. tostring(snap().state))
			run("tentar")
			local back = waitFor(function()
				local now = snap()
				return now.state == "Resting" and now.chapter == 2
			end, 5)
			Playtest.check("drive_retry_resting_ch2", back, "estado " .. tostring(snap().state))
			Playtest.check(
				"drive_retry_restored_coins",
				coinsOf(player) == before,
				string.format("R$ %d, esperado %d", coinsOf(player), before)
			)
			task.wait(4.5) -- spawn_retry check
			-- The get-up comes back after a retry: walk out and fall once.
			run("avancar")
			task.wait(1)
			fallCheck(player, "drive_solo_fall_retry_ch2")
			continue
		end
		-- B8: a defeat in finale wave 2 goes back to the generator
		-- (FinalePrep, chapter 3) with the R$ of the start of FinalePrep.
		if s.state == "FinalePrep" and coinsAtPrep == nil and player then
			coinsAtPrep = coinsOf(player)
		end
		if
			not testedFinaleRetry
			and s.state == "Finale"
			and s.finaleWave == 2
			and not s.finalePause
			and player
			and coinsAtPrep ~= nil
		then
			testedFinaleRetry = true
			run("dinheiro 55")
			run("derrota")
			local lost = waitFor(function()
				return snap().state == "Lost"
			end, 5)
			local node = game:GetService("ReplicatedStorage"):FindFirstChild("DefenseState")
			local retryAt = if node then node:GetAttribute("RetryAt") else nil
			run("tentar")
			local back = waitFor(function()
				local now = snap()
				return now.state == "FinalePrep" and now.chapter == 3
			end, 5)
			Playtest.check(
				"drive_finale_retry",
				lost and back and retryAt == "gerador",
				string.format(
					"perdeu=%s estado=%s cap=%d card=%s",
					tostring(lost),
					snap().state,
					snap().chapter,
					tostring(retryAt)
				)
			)
			Playtest.check(
				"drive_finale_retry_coins",
				coinsOf(player) == coinsAtPrep,
				string.format("R$ %d, esperado %d", coinsOf(player), coinsAtPrep :: number)
			)
			continue
		end
		local key = string.format(
			"%s/%d/%s/%d/%s",
			s.state,
			s.chapter,
			s.objective,
			s.finaleWave,
			tostring(s.finalePause)
		)
		if key == lastKey then
			sameFor += 1
		else
			sameFor = 0
			lastKey = key
		end
		if sameFor > 40 then
			Playtest.fail("drive", "travou em " .. key)
			break
		end
		-- Cycle 6 item 1d: a body thrown under the map and one without a root
		-- must leave the wave count at once; the wave still ends.
		-- Cycle 6 item 4: a tripped yard breaker leads the edge text and is
		-- switched back; the wave goes on.
		if
			not testedBreaker
			and s.state == "Finale"
			and s.finaleWave == 1
			and not s.finalePause
		then
			testedBreaker = true
			if snap().breaker == 0 then
				run("disjuntor")
			end
			task.wait(0.4)
			local node = game:GetService("ReplicatedStorage"):FindFirstChild("DefenseState")
			local out = snap().breaker > 0
			local key = if node then node:GetAttribute("ObjectiveKey") else nil
			run("disjuntor")
			Playtest.check(
				"drive_breaker",
				out and key == "ObjDisjuntor" and snap().breaker == 0,
				string.format(
					"caiu=%s texto=%s agora=%d",
					tostring(out),
					tostring(key),
					snap().breaker
				)
			)
		end
		if not testedLost and s.state == "Finale" and s.finaleWave == 1 and not s.finalePause then
			if waitFor(function()
				return ZombieService.active() >= 2
			end, 20) then
				testedLost = true
				local before = ZombieService.lostCount()
				run("perder")
				run("perder corte")
				local gone = waitFor(function()
					return ZombieService.lostCount() >= before + 2
						and ZombieService.brokenAlive() == 0
				end, 3)
				Playtest.check(
					"no_lost_zombies",
					gone,
					string.format(
						"perdidos %d (antes %d), quebrados vivos %d",
						ZombieService.lostCount(),
						before,
						ZombieService.brokenAlive()
					)
				)
			end
		end
		if s.state == "Traversal" or s.state == "Resting" or s.state == "Escape" then
			run("levantar")
			run("proximo")
			task.wait(0.5)
		end
		run("avancar")
		task.wait(1)
	end
	-- Cycle 5 item 5: every new step was played.
	local done = snap().done or {}
	for _, id in { "fusiveis", "painel", "chave", "galao", "abastecer" } do
		Playtest.check("drive_step_" .. id, done[id] == true, "nao concluido")
	end
	Playtest.check("drive_grade_open", snap().grade == true, "grade fechada")
	Playtest.check(
		"drive_reached_victory",
		snap().state == "Won",
		"estado final " .. tostring(snap().state)
	)
	Playtest.finish()
end

function CampaignDebug.start()
	if not RunService:IsStudio() then
		return
	end
	local api = Instance.new("BindableFunction")
	api.Name = CNames.DebugBindable
	api.OnInvoke = function(line: any, arg: any): string
		if typeof(line) ~= "string" then
			return 'use: Invoke("comando", arg)'
		end
		if arg ~= nil then
			return run(line .. " " .. tostring(arg))
		end
		return run(line)
	end
	api.Parent = ServerScriptService
	local function onCommand()
		local line = Workspace:GetAttribute(CNames.Studio.Command)
		if typeof(line) ~= "string" or line == "" then
			return
		end
		local result = run(line)
		Workspace:SetAttribute(CNames.Studio.Command, "")
		Workspace:SetAttribute(CNames.Studio.CommandResult, result)
		print("[CampanhaCmd] " .. line .. " -> " .. result)
	end
	Workspace:GetAttributeChangedSignal(CNames.Studio.Command):Connect(onCommand)
	onCommand()
	if Playtest.active() and Workspace:GetAttribute(CNames.Studio.PlaytestDrive) == true then
		task.spawn(drive)
	end
	print("[Bears Bootcamp] campanha: depuracao do Studio ligada (CampanhaDebug, CampanhaCmd)")
end

return CampaignDebug
