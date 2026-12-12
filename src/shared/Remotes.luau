--!strict
--[[
	RemoteEvent names. Server creates them. Clients only WaitForChild.
	DefenseAction carries a server-known action id, never a price or a damage number.
]]

local Remotes = {
	Folder = "Remotes",
	DefenseAction = "DefenseAction",
	DefenseToast = "DefenseToast",
	LocaleChanged = "LocaleChanged",
}

return Remotes
