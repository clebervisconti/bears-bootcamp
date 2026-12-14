--!strict
--[[
	One flag for "a game window is open" so swings and placement do not fire under a menu.
]]

local open = false
local listeners: { (boolean) -> () } = {}

local MenuGate = {}

function MenuGate.set(value: boolean)
	open = value
	for _, fn in listeners do
		task.spawn(fn, value)
	end
end

-- Called whenever a window opens or closes (the build bar closes under the shop).
function MenuGate.onChanged(fn: (boolean) -> ())
	table.insert(listeners, fn)
end

function MenuGate.isOpen(): boolean
	return open
end

return MenuGate
