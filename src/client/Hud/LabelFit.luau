--!strict
--[[
	Client side of TextFit (cycle 4 finding 4): measures with TextService and
	sets the label so no word is broken. Candidates go from the full text to
	shorter ones ("Recarregar" -> "Recarga"); sizes from maxSize down to
	minSize. If nothing fits, the last candidate is drawn on one line,
	scaled down (never wrapped inside a word).
]]

local TextService = game:GetService("TextService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TextFit = require(Shared:WaitForChild("Defense"):WaitForChild("TextFit"))
local TextScale = require(script.Parent.TextScale)

local LabelFit = {}

local BIG = Vector2.new(10000, 10000)

function LabelFit.measure(font: Enum.Font): TextFit.Measure
	return function(text: string, size: number): number
		return TextService:GetTextSize(text, size, font, BIG).X
	end
end

-- Inner box of a label (its size minus UIPadding offsets).
function LabelFit.inner(label: TextLabel | TextButton): (number, number)
	local w = label.AbsoluteSize.X
	local h = label.AbsoluteSize.Y
	local p = label:FindFirstChildOfClass("UIPadding")
	if p then
		w -= p.PaddingLeft.Offset + p.PaddingRight.Offset
		h -= p.PaddingTop.Offset + p.PaddingBottom.Offset
	end
	return w, h
end

function LabelFit.fit(
	label: TextLabel | TextButton,
	candidates: { string },
	maxSize: number,
	minSize: number
)
	local w, h = LabelFit.inner(label)
	-- Scaled campaign HUD (TV): fit on the unscaled box; TextScale
	-- multiplies the chosen size afterwards.
	local k = TextScale.of(label)
	w /= k
	h /= k
	if w < 8 or h < 8 or #candidates == 0 then
		label.Text = candidates[1] or label.Text
		return
	end
	local sizes = {}
	for size = maxSize, minSize, -1 do
		table.insert(sizes, size)
	end
	local text, size, ok = TextFit.choose(candidates, sizes, LabelFit.measure(label.Font), w, h)
	label.Text = text
	local cap = label:FindFirstChildOfClass("UITextSizeConstraint")
	if ok then
		label.TextScaled = false
		label.TextWrapped = true
		label.TextSize = size
	else
		label.TextWrapped = false
		label.TextScaled = true
		if not cap then
			cap = Instance.new("UITextSizeConstraint")
			cap.Parent = label
		end
	end
	if cap then
		cap.MinTextSize = math.min(minSize, 8)
		cap.MaxTextSize = maxSize
	end
end

return LabelFit
