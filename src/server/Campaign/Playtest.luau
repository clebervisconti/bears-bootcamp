--!strict
--[[
	Studio-only playtest markers. Active only when RunService:IsStudio() and
	the Workspace attribute PlaytestAuto is true. Prints lines an automated
	playtest can grep:

		PLAYTEST START
		PASS <check>
		FAIL <check>: <reason>
		PLAYTEST END pass=<n> fail=<m> (proprios pass=<a> fail=<b>; outros PASS=<c> FAIL=<d>)

	Cycle 5 item 2: the totals count every result line printed anywhere
	(PlaytestLine.classify): lines printed through this module, any other
	server print (LogService.MessageOut) and every client line, relayed by
	Campaign/PlaytestRelay through the Studio-only PlaytestReport remote.
	"outros" lists the ones that did not go through this module.

	Never prints (and costs nothing) outside Studio.
]]

local LogService = game:GetService("LogService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Names = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Campaign")
		:WaitForChild("Names")
)

local PlaytestLine = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Campaign")
		:WaitForChild("PlaytestLine")
)

local Playtest = {}

Playtest.RemoteName = "PlaytestReport"

local own: { [string]: number } = {}
local recent: { [string]: number } = {}
local otherPass = 0
local otherFail = 0
local otherFailNames: { string } = {}
local hooked = false
-- Cycle 6 B2: every failure's reason, short, repeated after PLAYTEST END
-- (the console buffer may have lost the detail lines by then).
local failReasons: { string } = {}
local auditContext: { string } = {}
local MAX_REASONS = 16

local function noteReason(text: string)
	if #failReasons < MAX_REASONS then
		table.insert(failReasons, PlaytestLine.short(text))
	end
end

local function countOther(msg: string)
	if PlaytestLine.auditDetail(msg) then
		table.insert(auditContext, PlaytestLine.short(msg))
		if #auditContext > 3 then
			table.remove(auditContext, 1)
		end
		return
	end
	local kind = PlaytestLine.classify(msg)
	if kind == "pass" then
		otherPass += 1
	elseif kind == "fail" then
		otherFail += 1
		if #otherFailNames < 12 then
			table.insert(otherFailNames, PlaytestLine.name(msg))
		end
		if string.find(msg, "^UI AUDIT RESULT fail") and #auditContext > 0 then
			noteReason(msg .. " <- " .. table.concat(auditContext, " ; "))
			table.clear(auditContext)
		else
			noteReason(msg)
		end
	end
end

-- Studio only: count server lines printed elsewhere and client lines.
function Playtest.init()
	if not RunService:IsStudio() or hooked then
		return
	end
	hooked = true
	LogService.MessageOut:Connect(function(msg, kind)
		if kind ~= Enum.MessageType.MessageOutput or not Playtest.active() then
			return
		end
		if not PlaytestLine.classify(msg) then
			if PlaytestLine.auditDetail(msg) then
				countOther(msg)
			end
			return
		end
		recent[msg] = os.clock()
		local n = own[msg]
		if n then
			own[msg] = if n <= 1 then nil else n - 1
			return
		end
		countOther(msg)
	end)
	local remote = ReplicatedStorage:FindFirstChild(Playtest.RemoteName)
	if not remote then
		local ev = Instance.new("RemoteEvent")
		ev.Name = Playtest.RemoteName
		ev.Parent = ReplicatedStorage
		remote = ev
	end
	local budget: { [Player]: number } = {};
	(remote :: RemoteEvent).OnServerEvent:Connect(function(player, msg)
		if not RunService:IsStudio() or not Playtest.active() then
			return
		end
		if typeof(msg) ~= "string" or #msg > 400 then
			return
		end
		budget[player] = (budget[player] or 0) + 1
		if budget[player] > 2000 then
			return
		end
		-- Play Solo can show the same line on both peers: ignore a copy of a
		-- server line seen in the last 2 s.
		local t = recent[msg]
		if t and os.clock() - t < 2 then
			return
		end
		Playtest.start()
		countOther(msg)
	end)
end

local started = false
local seen: { [string]: boolean } = {}
local passes = 0
local fails = 0

function Playtest.active(): boolean
	return RunService:IsStudio() and Workspace:GetAttribute(Names.Studio.PlaytestAuto) == true
end

function Playtest.start()
	if not Playtest.active() or started then
		return
	end
	started = true
	print("PLAYTEST START")
end

-- once = true prints a check only the first time (e.g. "server_ready").
function Playtest.pass(check: string, once: boolean?)
	if not Playtest.active() then
		return
	end
	Playtest.start()
	if once and seen[check] then
		return
	end
	seen[check] = true
	passes += 1
	local line = "PASS " .. check
	own[line] = (own[line] or 0) + 1
	print(line)
end

function Playtest.fail(check: string, reason: string)
	if not Playtest.active() then
		return
	end
	Playtest.start()
	fails += 1
	local line = string.format("FAIL %s: %s", check, reason)
	noteReason(line)
	own[line] = (own[line] or 0) + 1
	print(line)
end

function Playtest.check(check: string, ok: boolean, reason: string?)
	if ok then
		Playtest.pass(check)
	else
		Playtest.fail(check, reason or "falso")
	end
end

function Playtest.finish()
	if not Playtest.active() then
		return
	end
	-- Let late client reports arrive.
	task.wait(2)
	print(
		string.format(
			"PLAYTEST END pass=%d fail=%d (proprios pass=%d fail=%d; outros PASS=%d FAIL=%d%s)",
			passes + otherPass,
			fails + otherFail,
			passes,
			fails,
			otherPass,
			otherFail,
			if #otherFailNames > 0 then ": " .. table.concat(otherFailNames, ", ") else ""
		)
	)
	for i, why in failReasons do
		print(string.format("PLAYTEST END motivo %d: %s", i, why))
	end
end

function Playtest.counts(): (number, number)
	return passes + otherPass, fails + otherFail
end

return Playtest
