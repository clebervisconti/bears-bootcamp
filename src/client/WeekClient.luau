--!strict
--[[
	Seven-day row in the corner. It never covers Ready or the wave bar.
	Closing it does not burn the day. Claiming is optional.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Defense"):WaitForChild("Balance"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local DefenseHud = require(script.Parent.DefenseHud)

local WeekClient = {}

local function lineFor(index: number, locale: string): string
	local row = Balance.Week[index]
	if not row then
		return ""
	end
	if row.kind == "coins" then
		return i18n.f("DayCoins", locale, index, row.amount or 0)
	elseif row.kind == "wood" then
		return i18n.f("DayWood", locale, index, row.amount or 0)
	end
	return i18n.t("DayScarf", locale)
end

local function fire(action: string)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action)
	end
end

function WeekClient.mount(gui: ScreenGui)
	local player = game:GetService("Players").LocalPlayer
	local open = false
	-- MatchChrome parents this into the Semana drawer. It must not sit on the yard first.

	local dock = Instance.new("Frame")
	dock.Name = "WeekDock"
	dock.AnchorPoint = Vector2.new(0, 0)
	dock.Position = UDim2.fromScale(0.01, 0.2)
	dock.Size = UDim2.fromOffset(210, 0)
	dock.AutomaticSize = Enum.AutomaticSize.Y
	dock.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	dock.BackgroundTransparency = 0.12
	dock.Active = true
	dock.ZIndex = 3
	dock.Visible = false
	dock.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = dock
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = dock
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 2)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = dock

	local opener = Instance.new("TextButton")
	opener.Name = "WeekButton"
	opener.LayoutOrder = 1
	opener.Size = UDim2.new(1, 0, 0, 48)
	opener.BackgroundTransparency = 1
	opener.TextColor3 = Color3.fromRGB(255, 230, 160)
	opener.Font = Enum.Font.GothamBold
	opener.TextSize = 14
	opener.TextXAlignment = Enum.TextXAlignment.Left
	opener.AutoLocalize = false
	opener.Text = "Semana"
	opener.Parent = dock

	local lines: { TextLabel } = {}
	for index = 1, 7 do
		local label = Instance.new("TextLabel")
		label.Name = "Day" .. tostring(index)
		label.LayoutOrder = index + 1
		label.Size = UDim2.new(1, 0, 0, 16)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(235, 235, 235)
		label.Font = Enum.Font.Gotham
		label.TextSize = 13
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.AutoLocalize = false
		label.Parent = dock
		lines[index] = label
	end

	local claim = Instance.new("TextButton")
	claim.Name = "Claim"
	claim.LayoutOrder = 20
	claim.Size = UDim2.new(1, 0, 0, 48)
	claim.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
	claim.TextColor3 = Color3.fromRGB(255, 255, 255)
	claim.TextStrokeTransparency = 1
	claim.Font = Enum.Font.GothamBold
	claim.TextSize = 14
	claim.AutoLocalize = false
	claim.Parent = dock
	local claimCorner = Instance.new("UICorner")
	claimCorner.CornerRadius = UDim.new(0, 6)
	claimCorner.Parent = claim
	local claimStroke = Instance.new("UIStroke")
	claimStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	claimStroke.Color = Color3.fromRGB(196, 30, 58)
	claimStroke.Thickness = 1
	claimStroke.Parent = claim

	local close = Instance.new("TextButton")
	close.Name = "CloseWeek"
	close.LayoutOrder = 21
	close.Size = UDim2.new(1, 0, 0, 44)
	close.BackgroundTransparency = 1
	close.TextColor3 = Color3.fromRGB(220, 220, 220)
	close.Font = Enum.Font.Gotham
	close.TextSize = 13
	close.AutoLocalize = false
	close.Parent = dock

	local confetti: { Frame } = {}
	local function burst()
		for _, old in confetti do
			old:Destroy()
		end
		table.clear(confetti)
		for n = 1, 10 do
			local bit = Instance.new("Frame")
			bit.Size = UDim2.fromOffset(6, 6)
			bit.Position = UDim2.new(0.2 + (n % 5) * 0.12, 0, 0, 8)
			bit.BackgroundColor3 = if n % 2 == 0
				then Color3.fromRGB(196, 30, 58)
				else Color3.fromRGB(245, 245, 245)
			bit.BorderSizePixel = 0
			bit.ZIndex = 4
			bit.Parent = dock
			table.insert(confetti, bit)
		end
		task.delay(0.8, function()
			for _, bit in confetti do
				bit:Destroy()
			end
			table.clear(confetti)
		end)
	end

	local function paint()
		local locale = DefenseHud.locale()
		local day = player:GetAttribute("WeekDay")
		if typeof(day) ~= "number" then
			day = 1
		end
		opener.Text = i18n.t("Week", locale)
		for index, label in lines do
			label.Visible = open
			label.Text = lineFor(index, locale)
			label.TextColor3 = if index == day
				then Color3.fromRGB(255, 214, 70)
				else Color3.fromRGB(220, 220, 220)
		end
		claim.Visible = open and player:GetAttribute("WeekReady") == true
		claim.Text = i18n.t("Claim", locale)
		close.Visible = open
		close.Text = i18n.t("Close", locale)
	end

	opener.Activated:Connect(function()
		open = true
		paint()
	end)
	close.Activated:Connect(function()
		open = false
		paint()
	end)
	claim.Activated:Connect(function()
		fire("claim")
	end)
	player:GetAttributeChangedSignal("WeekClaimed"):Connect(function()
		burst()
		paint()
	end)
	player.AttributeChanged:Connect(paint)
	paint()
end

return WeekClient
