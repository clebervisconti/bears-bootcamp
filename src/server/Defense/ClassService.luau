--!strict
--[[
	Paying for class. A player sitting at a desk inside a tagged classroom
	earns Balance.ClassPay every ClassPayMin..ClassPayMax seconds.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local PlayerState = require(script.Parent.PlayerState)

local ClassService = {}

local rng = Random.new()

local function inside(room: BasePart, point: Vector3): boolean
	local p = room.CFrame:PointToObjectSpace(point)
	local h = room.Size / 2
	return math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y and math.abs(p.Z) <= h.Z
end

-- The classroom a player is studying in: seated on a Seat inside a classroom.
function ClassService.studying(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or not seat:IsA("Seat") then
		return nil
	end
	for _, room in CollectionService:GetTagged(Names.Tags.Classroom) do
		if room:IsA("BasePart") and inside(room, seat.Position) then
			return room
		end
	end
	return nil
end

function ClassService.init()
	local next: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(player)
		next[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				if ClassService.studying(player) then
					local due = next[player]
					if not due then
						next[player] = now
							+ rng:NextNumber(Balance.ClassPayMin, Balance.ClassPayMax)
					elseif now >= due then
						PlayerState.addCoins(player, Balance.ClassPay)
						next[player] = now
							+ rng:NextNumber(Balance.ClassPayMin, Balance.ClassPayMax)
					end
				else
					next[player] = nil
				end
			end
		end
	end)
end

return ClassService
