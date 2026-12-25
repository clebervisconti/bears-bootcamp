--!strict
--[[
	Cycle 6 B1: campaign toasts (Toast, Fallen, KingLine) fit their pill.
	The text was a fixed 15 px on one line and ran out of the pill on
	iPhone 7 (666 x 374), over Pausa. Now: one line if it fits (15..13 px),
	else two lines (15..11 px) and the pill grows to two lines, never wider
	than its slot (the slot already ends before the rail with Pausa).
	The slot box is remembered so a new text refits on the same box.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TextFit = require(Shared:WaitForChild("Defense"):WaitForChild("TextFit"))
local LabelFit = require(script.Parent.LabelFit)
local TextScale = require(script.Parent.TextScale)

local ToastFit = {}

ToastFit.Max = 15
ToastFit.OneLineMin = 13
ToastFit.Min = 11
ToastFit.Pad = 8 -- px each side

type Slot = { x: number, y: number, w: number, h: number }
local slotOf: { [TextLabel]: Slot } = {}
local hooked: { [TextLabel]: boolean } = {}

local function fit(label: TextLabel)
	local slot = slotOf[label]
	if not slot or slot.w <= 0 then
		return
	end
	local k = TextScale.of(label)
	local w = (slot.w - 2 * ToastFit.Pad) / k
	local size, lines, h, ok = TextFit.pill(
		label.Text,
		LabelFit.measure(label.Font),
		w,
		slot.h / k,
		ToastFit.Max,
		ToastFit.OneLineMin,
		ToastFit.Min
	)
	label.Position = UDim2.fromOffset(slot.x, slot.y)
	label.Size = UDim2.fromOffset(slot.w, math.ceil(h * k))
	label.TextTruncate = Enum.TextTruncate.None
	label.TextWrapped = lines > 1
	label.TextScaled = not ok
	label.TextSize = math.floor(size * k + 0.5)
	label:SetAttribute("TsBase", size)
	label:SetAttribute("TsApplied", label.TextSize)
	local padding = label:FindFirstChild("ToastPad")
	if not padding then
		local p = Instance.new("UIPadding")
		p.Name = "ToastPad"
		p.Parent = label
		padding = p
	end
	(padding :: UIPadding).PaddingLeft = UDim.new(0, ToastFit.Pad);
	(padding :: UIPadding).PaddingRight = UDim.new(0, ToastFit.Pad)
end

-- Remember the slot and fit now; refit whenever the text changes.
function ToastFit.attach(label: TextLabel, slot: Slot)
	slotOf[label] = { x = slot.x, y = slot.y, w = slot.w, h = slot.h }
	if not hooked[label] then
		hooked[label] = true
		label:GetPropertyChangedSignal("Text"):Connect(function()
			fit(label)
		end)
		label.Destroying:Connect(function()
			slotOf[label] = nil
			hooked[label] = nil
		end)
	end
	fit(label)
end

-- After an owner set its own size/wrap (DefenseHud.toast), fit again.
function ToastFit.refit(label: TextLabel)
	fit(label)
end

function ToastFit.detach(label: TextLabel)
	slotOf[label] = nil
end

return ToastFit
