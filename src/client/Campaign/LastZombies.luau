--!strict
--[[
	Cycle 6 item 2: finding the last zombies of a finale wave. While the
	server's state attribute UltimosZumbis is true (all bodies released, 3 or
	fewer left: ChapterRule.showLast), every live zombie gets a soft outline
	seen through walls. Nothing on the screen centre; it ends with the wave.
	Client only, campaign only (the attribute is never set in "defesa").
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Names =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Defense"):WaitForChild("Names"))

local LastZombies = {}

LastZombies.HighlightName = "UltimoZumbi"
LastZombies.Color = Color3.fromRGB(255, 214, 120)
LastZombies.OutlineTransparency = 0.25
LastZombies.FillTransparency = 0.88

local marked: { Highlight } = {}

local function clearAll()
	for _, h in marked do
		if h.Parent then
			h:Destroy()
		end
	end
	table.clear(marked)
end

local function mark(model: Model)
	if model:FindFirstChild(LastZombies.HighlightName) then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = LastZombies.HighlightName
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillColor = LastZombies.Color
	h.FillTransparency = LastZombies.FillTransparency
	h.OutlineColor = LastZombies.Color
	h.OutlineTransparency = LastZombies.OutlineTransparency
	h.Adornee = model
	h.Parent = model
	table.insert(marked, h)
end

function LastZombies.mount()
	task.spawn(function()
		while true do
			task.wait(0.4)
			local state = ReplicatedStorage:FindFirstChild(Names.State)
			local on = state ~= nil
				and state:GetAttribute("Mode") == "campanha"
				and state:GetAttribute("UltimosZumbis") == true
			if not on then
				if #marked > 0 then
					clearAll()
				end
				continue
			end
			local live = Workspace:FindFirstChild(Names.Zombies)
			if live then
				for _, model in live:GetChildren() do
					if model:IsA("Model") and model:GetAttribute("Alive") == true then
						mark(model)
					end
				end
			end
			-- Drop handles whose body left (defeated bodies go back to the pool).
			for i = #marked, 1, -1 do
				if not marked[i].Parent then
					table.remove(marked, i)
				end
			end
		end
	end)
end

return LastZombies
