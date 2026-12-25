--!strict
--[[
	One placement check for the server and the client.
	A white ring is legal only when this returns "ok".
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Balance = require(script.Parent.Balance)
local Names = require(script.Parent.Names)

local Placement = {}

local REACH = 24

local function snap4(n: number): number
	return math.round(n / 4) * 4
end

function Placement.snap(where: Vector3, size: Vector3, origin: Vector3, turn: number?): CFrame
	local base = Vector3.new(snap4(where.X), where.Y, snap4(where.Z))
	local yaw = 0
	if turn then
		yaw = turn * (math.pi / 2)
	else
		local toward = Vector3.new(origin.X - where.X, 0, origin.Z - where.Z)
		if toward.Magnitude > 0.1 then
			yaw = math.round(math.atan2(-toward.X, -toward.Z) / (math.pi / 2)) * (math.pi / 2)
		end
	end
	return CFrame.new(base + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, yaw, 0)
end

local function onPad(pad: Instance?, point: Vector3): boolean
	if not pad or not pad:IsA("BasePart") then
		return false
	end
	local localPoint = pad.CFrame:PointToObjectSpace(point)
	local half = pad.Size * 0.5
	return math.abs(localPoint.X) <= half.X - 3
		and math.abs(localPoint.Z) <= half.Z - 3
		and math.abs(localPoint.Y) < half.Y + 8
end

local function insideCourtyard(point: Vector3): boolean
	local school = Workspace:FindFirstChild(Names.School)
	if onPad(school and school:FindFirstChild("Ground"), point) then
		return true
	end
	local church = Workspace:FindFirstChild(Names.Church)
	if onPad(church and church:FindFirstChild("Ground"), point) then
		return true
	end
	-- Campaign floors tagged BuildPad (none exist in "defesa").
	for _, pad in CollectionService:GetTagged(Names.Tags.BuildPad) do
		if onPad(pad, point) then
			return true
		end
	end
	return false
end

local function nearTrophy(point: Vector3): boolean
	for _, inst in CollectionService:GetTagged(Names.Tags.Trophy) do
		if inst:IsA("BasePart") then
			local flat = Vector3.new(inst.Position.X - point.X, 0, inst.Position.Z - point.Z)
			if flat.Magnitude < 8 then
				return true
			end
		end
	end
	return false
end

local function isDoor(inst: Instance): boolean
	local name = string.lower(inst.Name)
	return string.find(name, "door", 1, true) ~= nil
		or string.find(name, "gate", 1, true) ~= nil
		or string.find(name, "porta", 1, true) ~= nil
end

function Placement.check(
	pieceId: string,
	where: Vector3,
	origin: Vector3,
	turn: number?,
	ignore: { Instance }
): (string, CFrame?)
	local spec = (Balance.Pieces :: any)[pieceId]
	if typeof(spec) ~= "table" or typeof(spec.size) ~= "Vector3" then
		return "Blocked", nil
	end
	if where.X ~= where.X or where.Y ~= where.Y or where.Z ~= where.Z then
		return "Blocked", nil
	end
	if (origin - where).Magnitude > REACH then
		return "TooFar", nil
	end
	local size: Vector3 = spec.size
	local cf = Placement.snap(where, size, origin, turn)
	local base = cf.Position - Vector3.new(0, size.Y / 2, 0)
	if not insideCourtyard(base) then
		return "Outside", cf
	end
	if nearTrophy(base) then
		return "Trophy", cf
	end
	if spec.trap == true then
		return "ok", cf
	end
	local bodies = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(bodies, other.Character)
		end
	end
	if #bodies > 0 then
		local only = OverlapParams.new()
		only.FilterType = Enum.RaycastFilterType.Include
		only.FilterDescendantsInstances = bodies
		if #Workspace:GetPartBoundsInBox(cf, size + Vector3.new(0.5, 0, 0.5), only) > 0 then
			return "OnPlayer", cf
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local shrink = Vector3.new(size.X * 0.75, size.Y * 0.6, size.Z * 0.75)
	local door = false
	local blocked = false
	for _, hit in Workspace:GetPartBoundsInBox(cf + Vector3.new(0, size.Y * 0.1, 0), shrink, params) do
		if
			hit.CanCollide
			and hit.Transparency < 1
			and not string.find(hit.Name, "Head", 1, true)
		then
			blocked = true
			if isDoor(hit) then
				door = true
			end
		end
	end
	if door then
		return "Door", cf
	end
	if blocked then
		return "Blocked", cf
	end
	return "ok", cf
end

-- First-night funnel: cells in the west hall the server would accept.
function Placement.suggest(pieceId: string, ignore: { Instance }): CFrame?
	for x = -28, -12, 4 do
		for z = -8, 8, 4 do
			local where = Vector3.new(x, 1, z)
			local reason, cf = Placement.check(pieceId, where, where, 0, ignore)
			if reason == "ok" and cf then
				return cf
			end
		end
	end
	return nil
end

return Placement
