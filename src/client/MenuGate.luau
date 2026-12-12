--!strict
--[[
	One flag for "a game window is open" so swings and placement do not fire under a menu.
]]

local open = false

local MenuGate = {}

function MenuGate.set(value: boolean)
	open = value
end

function MenuGate.isOpen(): boolean
	return open
end

return MenuGate
