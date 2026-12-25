--!strict
--[[
	Text size pass for the scaled campaign HUD (cycle 4 finding 6). The boxes
	are already multiplied by k (HudSlots.place with a Scale); this pass
	multiplies TextSize (and UITextSizeConstraint limits) by the same k.

	It is idempotent: each label remembers the size it was given by its
	owner (TsBase) and the size this pass set (TsApplied). When the owner
	sets a new size later, the next pass takes that as the new base. With
	k = 1 the base sizes are restored. The ScreenGui carries HudScaleK so
	LabelFit can fit text on the unscaled box.
]]

local HudSlots = require(
	game:GetService("ReplicatedStorage")
		:WaitForChild("Shared")
		:WaitForChild("Defense")
		:WaitForChild("HudSlots")
)

local TextScale = {}

local function scaleProp(
	obj: Instance,
	prop: string,
	baseAttr: string,
	appliedAttr: string,
	k: number,
	floor: number?
)
	local current = (obj :: any)[prop] :: number
	local applied = obj:GetAttribute(appliedAttr)
	local base = obj:GetAttribute(baseAttr)
	if typeof(applied) ~= "number" or typeof(base) ~= "number" or current ~= applied then
		base = current
	end
	local f = floor or 0
	if k == 1 and f <= 0 then
		if obj:GetAttribute(baseAttr) ~= nil then
			(obj :: any)[prop] = base
			obj:SetAttribute(baseAttr, nil)
			obj:SetAttribute(appliedAttr, nil)
		end
		return
	end
	local want = math.clamp(math.floor((base :: number) * k + 0.5), 1, 100)
	-- Cycle 6 B14: raise small text to the floor where one line still fits.
	if f > 0 then
		want = if obj:IsA("GuiObject")
			then HudSlots.floored(want, f, (obj :: GuiObject).AbsoluteSize.Y)
			else math.max(want, f)
	end
	obj:SetAttribute(baseAttr, base)
	obj:SetAttribute(appliedAttr, want)
	if current ~= want then
		(obj :: any)[prop] = want
	end
end

function TextScale.apply(root: Instance, k: number, floor: number?)
	if root:GetAttribute("HudScaleK") ~= k then
		root:SetAttribute("HudScaleK", k)
	end
	local f = floor or 0
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			scaleProp(d, "TextSize", "TsBase", "TsApplied", k, f)
		elseif d:IsA("UITextSizeConstraint") then
			scaleProp(d, "MaxTextSize", "TsMaxBase", "TsMaxApplied", k)
			-- Scaled labels: never shrink under the floor where one line fits
			-- (and never above the label's own maximum).
			local host = d.Parent
			local fit = if host and host:IsA("GuiObject")
				then math.min(HudSlots.floored(0, f, host.AbsoluteSize.Y), d.MaxTextSize)
				else 0
			scaleProp(d, "MinTextSize", "TsMinBase", "TsMinApplied", k, fit)
		end
	end
end

-- k of the ScreenGui that holds obj (1 when unscaled).
function TextScale.of(obj: Instance): number
	local sg = obj:FindFirstAncestorWhichIsA("LayerCollector")
	local k = sg and sg:GetAttribute("HudScaleK")
	return if typeof(k) == "number" and k > 0 then k else 1
end

return TextScale
