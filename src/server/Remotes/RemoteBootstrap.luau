--!strict
--[[
	Creates ReplicatedStorage.Remotes folder + RemoteEvents used by gameplay.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local RemoteBootstrap = {}

local folder: Folder? = nil
local cache: { [string]: Instance } = {}

local EVENT_NAMES = {
	Remotes.CtfState,
	Remotes.CtfRequestJoin,
	Remotes.CtfRequestLeave,
	Remotes.CtfRequestRematch,
	Remotes.CtfToast,
	Remotes.HubState,
	Remotes.HubStartMission,
	Remotes.HubCancelMission,
	Remotes.HubMissionEvent,
	Remotes.PaintballFire,
	Remotes.PaintballFx,
	Remotes.PaintballStatus,
	Remotes.LocaleChanged,
}

function RemoteBootstrap.init(): Folder
	local existing = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		local created = Instance.new("Folder")
		created.Name = Remotes.Folder
		created.Parent = ReplicatedStorage
		folder = created
	end

	local parent = folder :: Folder
	for _, name in EVENT_NAMES do
		local child = parent:FindFirstChild(name)
		if not child then
			local ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = parent
			child = ev
		end
		cache[name] = child
	end

	return parent
end

function RemoteBootstrap.get(name: string): RemoteEvent
	local inst = cache[name]
	if inst and inst:IsA("RemoteEvent") then
		return inst
	end
	local parent = folder or RemoteBootstrap.init()
	local child = parent:WaitForChild(name)
	assert(child:IsA("RemoteEvent"), "Expected RemoteEvent " .. name)
	cache[name] = child
	return child
end

return RemoteBootstrap
