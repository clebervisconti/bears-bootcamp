--!strict
--[[
	Flickering corridor lights (cycle 4 item 8), client-side so nothing
	replicates per frame. Parts tagged "LuzPisca" (Act1Decor) dip their
	PointLight and panel now and then: short, irregular, never fully dark
	(the corridor stays readable). One loop at 10 Hz for all of them.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Flicker = {}

local TAG = "LuzPisca"

type Entry = { part: BasePart, light: PointLight?, base: number, until_: number, next: number }

function Flicker.mount()
	local entries: { [BasePart]: Entry } = {}
	local rng = Random.new()
	local function add(inst: Instance)
		if not inst:IsA("BasePart") or entries[inst] then
			return
		end
		local l = inst:FindFirstChildOfClass("PointLight")
		entries[inst] = {
			part = inst,
			light = l,
			base = if l then l.Brightness else 1,
			until_ = 0,
			next = os.clock() + rng:NextNumber(1, 5),
		}
	end
	for _, inst in CollectionService:GetTagged(TAG) do
		add(inst)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(inst)
		if inst:IsA("BasePart") then
			entries[inst] = nil
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local now = os.clock()
		for part, e in entries do
			if not part.Parent then
				entries[part] = nil
				continue
			end
			local dim = now < e.until_
			if not dim and now >= e.next then
				e.until_ = now + rng:NextNumber(0.08, 0.35)
				e.next = now + rng:NextNumber(0.6, 6)
				dim = true
			end
			local l = e.light
			if l then
				l.Brightness = if dim then e.base * 0.25 else e.base
			end
			part.Transparency = if dim then 0.6 else 0
		end
	end)
end

return Flicker
