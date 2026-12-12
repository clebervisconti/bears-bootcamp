--!strict
--[[
	Creates the defense remotes. Old CTF and paintball events are not created.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local RemoteBootstrap = {}

local folder: Folder? = nil

local EVENT_NAMES = {
	Remotes.DefenseAction,
	Remotes.DefenseToast,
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
		if not parent:FindFirstChild(name) then
			local ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = parent
		end
	end
	return parent
end

function RemoteBootstrap.get(name: string): RemoteEvent
	local parent = folder or RemoteBootstrap.init()
	local child = parent:WaitForChild(name)
	assert(child:IsA("RemoteEvent"), name)
	return child
end

return RemoteBootstrap
