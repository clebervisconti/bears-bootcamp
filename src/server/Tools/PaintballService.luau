--!strict
--[[
	Kid-safe paintball blaster stub.
	Hits apply paint damage on the server only (no client-trusted HP).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local i18n = require(Shared:WaitForChild("i18n"))

local PaintballService = {}

local lastFire: { [number]: number } = {}

function PaintballService.init()
	print(string.format(
		"[Paintball] Stub tool '%s' — dmg=%d rate=%.2fs range=%d — %s",
		Config.Paintball.ToolName,
		Config.Paintball.Damage,
		Config.Paintball.FireRate,
		Config.Paintball.Range,
		i18n.t("PaintballEquip")
	))
end

function PaintballService.canFire(player: Player): boolean
	local now = os.clock()
	local prev = lastFire[player.UserId]
	if prev and (now - prev) < Config.Paintball.FireRate then
		return false
	end
	lastFire[player.UserId] = now
	return true
end

--[[
	Stub hit validation: real implementation will raycast / projectile-check
	distance against Config.Paintball.Range and ignore friendly fire rules.
]]
function PaintballService.applyPaintHit(attacker: Player, target: Player): boolean
	if attacker == target then
		return false
	end
	if not PaintballService.canFire(attacker) then
		return false
	end
	print(string.format(
		"[Paintball] %s hit %s for %d — %s",
		attacker.Name,
		target.Name,
		Config.Paintball.Damage,
		i18n.t("PaintballHit")
	))
	return true
end

return PaintballService
