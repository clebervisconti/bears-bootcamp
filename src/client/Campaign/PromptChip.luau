--!strict
--[[
	Prompt / hold-progress chip (cycle 4, finding 1). Campaign only, short
	screens only (HUD canvas height < 430). There the default world prompt
	can sit in the centre band, so every ProximityPrompt is switched to
	Style = Custom on this client (a local change; the server never sees it)
	and the prompt is drawn as one 44 px chip in the top objective slot
	(HudSlots.topSlot, placed by MatchChrome). The engine still reads the
	keyboard / gamepad keys of a custom prompt; touch presses the chip, which
	calls InputHoldBegin / InputHoldEnd. The fill shows the hold progress.

	Everywhere else (defense, tall screens) prompts keep the default UI.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))
local HudHelpers = require(script.Parent.Parent.Hud.HudHelpers)
local HudTheme = require(script.Parent.Parent.Hud.HudTheme)
local MatchChrome = require(script.Parent.Parent.MatchChrome)

local PromptChip = {}

local player = Players.LocalPlayer

function PromptChip.mount(gui: ScreenGui)
	local chip = Instance.new("TextButton")
	chip.Name = "PromptChip"
	chip.AutoButtonColor = false
	chip.BackgroundColor3 = Color3.fromRGB(30, 70, 120)
	chip.BackgroundTransparency = 0.05
	chip.TextColor3 = Color3.fromRGB(255, 255, 255)
	chip.Font = HudTheme.FontTitle
	chip.TextScaled = true
	chip.TextWrapped = false
	chip.AutoLocalize = false
	chip.Text = ""
	chip.Visible = false
	chip.ZIndex = 10
	chip.ClipsDescendants = true
	chip:SetAttribute("Want", false)
	chip.Parent = gui
	HudHelpers.corner(chip, 10)
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 11
	cap.MaxTextSize = 16
	cap.Parent = chip
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = chip
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.fromRGB(80, 160, 230)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.ZIndex = 9
	fill.Parent = chip

	local current: ProximityPrompt? = nil
	local holdStart: number? = nil

	local function active(): boolean
		local state = ReplicatedStorage:FindFirstChild(Names.State)
		return state ~= nil
			and state:GetAttribute("Mode") == "campanha"
			and gui.AbsoluteSize.Y > 50
			and gui.AbsoluteSize.Y < 430
	end

	local function setWant(want: boolean)
		if chip:GetAttribute("Want") ~= want then
			chip:SetAttribute("Want", want)
			MatchChrome.relayout()
		end
	end

	local function render()
		local prompt = current
		if not prompt then
			return
		end
		local text = prompt.ActionText
		if prompt.ObjectText ~= "" and text == "" then
			text = prompt.ObjectText
		end
		if prompt.HoldDuration > 0 then
			text = i18n.f("PromptChipHold", "pt", text)
		end
		local input = UserInputService.PreferredInput
		if input == Enum.PreferredInput.KeyboardAndMouse then
			text ..= " (" .. UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode) .. ")"
		elseif input == Enum.PreferredInput.Gamepad then
			local key = UserInputService:GetStringForKeyCode(prompt.GamepadKeyCode)
			if key ~= "" then
				text ..= " (" .. key .. ")"
			end
		end
		chip.Text = text
	end

	-- Style follows the mode/screen: Custom only where the chip draws it.
	local function styleOf(prompt: ProximityPrompt)
		local want = if active()
			then Enum.ProximityPromptStyle.Custom
			else Enum.ProximityPromptStyle.Default
		if prompt.Style ~= want then
			prompt.Style = want
		end
	end
	local function restyleAll()
		for _, d in Workspace:GetDescendants() do
			if d:IsA("ProximityPrompt") then
				styleOf(d)
			end
		end
		if not active() and current then
			current = nil
			holdStart = nil
			fill.Size = UDim2.fromScale(0, 1)
			setWant(false)
		end
	end
	Workspace.DescendantAdded:Connect(function(d)
		if d:IsA("ProximityPrompt") then
			styleOf(d)
		end
	end)

	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom or not active() then
			return
		end
		-- A downed bear never sees the prompt on itself (CampaignClient).
		if prompt:GetAttribute("OwnerId") == player.UserId then
			return
		end
		current = prompt
		holdStart = nil
		fill.Size = UDim2.fromScale(0, 1)
		render()
		-- B16: the rest-room door prompt does what "Segure para começar" does.
		local door = prompt.Name == "Porta"
		local changed = chip:GetAttribute("PromptDoor") ~= door
		chip:SetAttribute("PromptDoor", door)
		if changed and chip:GetAttribute("Want") == true then
			MatchChrome.relayout()
		end
		setWant(true)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if prompt == current then
			current = nil
			holdStart = nil
			fill.Size = UDim2.fromScale(0, 1)
			setWant(false)
		end
	end)
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		if prompt == current then
			holdStart = os.clock()
		end
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
		if prompt == current then
			holdStart = nil
			fill.Size = UDim2.fromScale(0, 1)
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt == current then
			holdStart = nil
			fill.Size = UDim2.fromScale(0, 1)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local prompt = current
		local started = holdStart
		if not prompt or not started or prompt.HoldDuration <= 0 then
			return
		end
		local alpha = math.clamp((os.clock() - started) / prompt.HoldDuration, 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
	end)

	-- Touch / click on the chip drives the custom prompt.
	local pressing = false
	chip.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local prompt = current
		if prompt and not pressing then
			pressing = true
			prompt:InputHoldBegin()
		end
	end)
	chip.InputEnded:Connect(function(input)
		local t = input.UserInputType
		if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if pressing then
			pressing = false
			local prompt = current
			if prompt then
				prompt:InputHoldEnd()
			end
		end
	end)

	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(render)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(restyleAll)
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if state then
			state:GetAttributeChangedSignal("Mode"):Connect(restyleAll)
		end
		restyleAll()
	end)
end

return PromptChip
