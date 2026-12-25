--!strict
--[[
	Players cannot walk out through the gate gaps.
	Zombies do not collide with that boundary, and pathing stays inside the fence.
]]

local PhysicsService = game:GetService("PhysicsService")

local CollisionGroups = {
	Players = "Players",
	Zombies = "Zombies",
	Boundary = "PlayerBoundary",
	Door = "PlayerDoor",
}

local ready = false

local function register(name: string)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(name)
	end)
end

function CollisionGroups.init()
	if ready then
		return
	end
	register(CollisionGroups.Players)
	register(CollisionGroups.Zombies)
	register(CollisionGroups.Boundary)
	PhysicsService:CollisionGroupSetCollidable(
		CollisionGroups.Boundary,
		CollisionGroups.Zombies,
		false
	)
	PhysicsService:CollisionGroupSetCollidable(CollisionGroups.Boundary, "Default", false)
	PhysicsService:CollisionGroupSetCollidable(
		CollisionGroups.Boundary,
		CollisionGroups.Players,
		true
	)
	register(CollisionGroups.Door)
	PhysicsService:CollisionGroupSetCollidable(CollisionGroups.Door, CollisionGroups.Players, false)
	PhysicsService:CollisionGroupSetCollidable(CollisionGroups.Door, CollisionGroups.Zombies, true)
	ready = true
end

function CollisionGroups.apply(root: Instance, groupName: string)
	for _, inst in root:GetDescendants() do
		if inst:IsA("BasePart") then
			inst.CollisionGroup = groupName
		end
	end
	if root:IsA("BasePart") then
		root.CollisionGroup = groupName
	end
end

-- Keeps every BasePart under root in groupName, including parts added later
-- (avatar body parts and accessories arrive after CharacterAdded). The
-- connection dies with the model; callers may also disconnect it.
function CollisionGroups.keep(root: Instance, groupName: string): RBXScriptConnection
	CollisionGroups.apply(root, groupName)
	return root.DescendantAdded:Connect(function(inst)
		if inst:IsA("BasePart") then
			inst.CollisionGroup = groupName
		end
	end)
end

return CollisionGroups
