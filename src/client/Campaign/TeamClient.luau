--!strict
--[[
	Teammate list and spectate switch (E11-S2), campaign only, on the edges.

	Team list: right edge under the four rail buttons, above Pular/Atirar
	(HudSlots.team). One 22 px label per other bear: name · energy, or
	"caído · N s" (downed timer, from DownedLeft), or "dormindo" (Out).
	Up to 4 rows; when fewer rows fit, the last one says "+N ursos". No list
	on very short screens (568 x 320: no room between the rail and Pular) and
	in solo. Labels only: nothing to press, so no 44 px rule.

	Spectate switch: while this bear is Out, "◀ Vendo: Nome ▶" sits in the
	item-row box on the left edge (the item row hides while Out). The buttons
	are 44 x 44 and move the camera to the previous/next teammate still
	playing (DefenseHud.watchNext). Hidden on Fim de jogo and Vitória.
]]

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local i18n = require(Shared:WaitForChild("i18n"))
local Bears = require(Shared:WaitForChild("Campaign"):WaitForChild("Bears"))
local DefenseHud = require(script.Parent.Parent.DefenseHud)
local HudHelpers = require(script.Parent.Parent.Hud.HudHelpers)
local Slots = require(script.Parent.Parent.Hud.Slots)
local HudTheme = require(script.Parent.Parent.Hud.HudTheme)

local TeamClient = {}

local player = Players.LocalPlayer

local COLORS = {
	Standing = Color3.fromRGB(90, 200, 110),
	Downed = Color3.fromRGB(240, 150, 40),
	Out = Color3.fromRGB(110, 160, 240),
}

local function rowText(other: Player): (string, Color3)
	local camp = other:GetAttribute("CampState")
	-- E8 (cycle 4): the bear's name; the player's name only as a fallback.
	local bear = Bears.get(other:GetAttribute("Urso"))
	local name = if bear then bear.name else other.DisplayName
	if #name > 12 then
		name = string.sub(name, 1, 11) .. "…"
	end
	if camp == "Downed" then
		local left = tonumber(other:GetAttribute("DownedLeft")) or 0
		return i18n.f("TeamDowned", "pt", name, left), COLORS.Downed
	elseif camp == "Out" then
		return i18n.f("TeamOut", "pt", name), COLORS.Out
	end
	local energy = tonumber(other:GetAttribute("Health")) or 0
	return i18n.f("TeamEnergy", "pt", name, math.floor(energy)), COLORS.Standing
end

local function makeButton(parent: Instance, name: string, text: string): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromOffset(44, 44)
	btn.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = HudTheme.FontTitle
	btn.TextSize = 20
	btn.Text = text
	btn.AutoLocalize = false
	btn.ZIndex = 6
	btn.Parent = parent
	HudHelpers.corner(btn, 8)
	return btn
end

function TeamClient.mount()
	local pg = player:WaitForChild("PlayerGui")
	local gui = pg:WaitForChild("CampanhaHud", 30)
	if not gui or not gui:IsA("ScreenGui") then
		return
	end

	local list = Instance.new("Frame")
	list.Name = "TeamList"
	list.BackgroundTransparency = 1
	list.Visible = false
	list.Parent = gui
	local rows: { TextLabel } = {}
	for i = 1, 4 do
		local row = Instance.new("TextLabel")
		row.Name = "Urso" .. i
		row.BackgroundColor3 = HudTheme.Panel
		row.BackgroundTransparency = 0.2
		row.TextColor3 = Color3.fromRGB(255, 255, 255)
		row.Font = Enum.Font.GothamMedium
		row.TextSize = 13
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextTruncate = Enum.TextTruncate.AtEnd
		row.AutoLocalize = false
		row.Visible = false
		row.ZIndex = 5
		row.Parent = list
		HudHelpers.corner(row, 6)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 6)
		pad.Parent = row
		local dot = Instance.new("Frame")
		dot.Name = "Estado"
		dot.AnchorPoint = Vector2.new(0, 0.5)
		dot.Position = UDim2.new(0, -8, 0.5, 0)
		dot.Size = UDim2.fromOffset(5, 12)
		dot.BorderSizePixel = 0
		dot.ZIndex = 6
		dot.Parent = row
		table.insert(rows, row)
	end

	local watch = Instance.new("Frame")
	watch.Name = "Espectador"
	watch.BackgroundTransparency = 1
	watch.Visible = false
	watch.Parent = gui
	local prev = makeButton(watch, "Anterior", "◀")
	local nextBtn = makeButton(watch, "Proximo", "▶")
	local watchLabel = Instance.new("TextLabel")
	watchLabel.Name = "Vendo"
	watchLabel.BackgroundColor3 = HudTheme.Panel
	watchLabel.BackgroundTransparency = 0.15
	watchLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	watchLabel.Font = Enum.Font.GothamMedium
	watchLabel.TextSize = 13
	watchLabel.TextTruncate = Enum.TextTruncate.AtEnd
	watchLabel.AutoLocalize = false
	watchLabel.ZIndex = 6
	watchLabel.Parent = watch
	HudHelpers.corner(watchLabel, 8)

	local state: Instance? = nil
	local bindSpectate: (boolean) -> () = function(_on: boolean) end

	local function endScreen(): boolean
		local phase = state and state:GetAttribute("Phase")
		return phase == "lost" or phase == "clear"
	end

	-- Cycle 4 item 13: gamepad spectate switch. L1/R1 are the weapon slots
	-- while playing; they are rebound (sunk, high priority) only while this
	-- bear is sleeping and the switch is on screen, so nothing overlaps.
	local spectateBound = false
	local paintRef: () -> () = function() end
	local function onSpectate(_name: string, inputState: Enum.UserInputState, input: InputObject)
		if inputState ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Sink
		end
		DefenseHud.watchNext(if input.KeyCode == Enum.KeyCode.ButtonL1 then -1 else 1)
		paintRef()
		return Enum.ContextActionResult.Sink
	end
	bindSpectate = function(on: boolean)
		if on == spectateBound then
			return
		end
		spectateBound = on
		if on then
			ContextActionService:BindActionAtPriority(
				"UrsoEspiar",
				onSpectate,
				false,
				Enum.ContextActionPriority.High.Value + 10,
				Enum.KeyCode.ButtonL1,
				Enum.KeyCode.ButtonR1
			)
		else
			ContextActionService:UnbindAction("UrsoEspiar")
		end
	end

	local function paint()
		local boxes = Slots.place(gui)
		local others = {}
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute("CampState") ~= nil then
				table.insert(others, other)
			end
		end
		table.sort(others, function(a, b)
			return a.UserId < b.UserId
		end)
		local team = boxes.team
		local fit = boxes.teamRow.w
		local rowH = boxes.teamRow.h
		local showList = gui.Enabled and team.w > 0 and #others > 0 and not endScreen()
		list.Visible = showList
		if showList then
			list.Position = UDim2.fromOffset(team.x, team.y)
			list.Size = UDim2.fromOffset(team.w, team.h)
			for i, row in rows do
				local other = others[i]
				local visible = other ~= nil and i <= fit
				row.Visible = visible
				if visible and other then
					row.Position = UDim2.fromOffset(0, (i - 1) * (rowH + 2))
					row.Size = UDim2.fromOffset(team.w, rowH)
					local text, color = rowText(other)
					if i == fit and #others > fit then
						text = i18n.f("TeamMore", "pt", #others - fit + 1)
						color = Color3.fromRGB(200, 200, 200)
					end
					row.Text = text
					local dot = row:FindFirstChild("Estado")
					if dot and dot:IsA("Frame") then
						dot.BackgroundColor3 = color
					end
				end
			end
		end
		local out = player:GetAttribute("CampState") == "Out"
		local items = boxes.items
		local showWatch = gui.Enabled and out and #others > 0 and items.w >= 144 and not endScreen()
		watch.Visible = showWatch
		if showWatch then
			local h = 44
			watch.Position = UDim2.fromOffset(items.x, items.y + items.h - h)
			watch.Size = UDim2.fromOffset(items.w, h)
			prev.Position = UDim2.fromOffset(0, 0)
			nextBtn.Position = UDim2.fromOffset(items.w - 44, 0)
			watchLabel.Position = UDim2.fromOffset(50, 6)
			watchLabel.Size = UDim2.fromOffset(items.w - 100, h - 12)
			local name = DefenseHud.watchingName()
			watchLabel.Text = if name then i18n.f("Watching", "pt", name) else ""
			if name and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				watchLabel.Text ..= " · L1/R1"
			end
		end
		bindSpectate(showWatch)
	end

	paintRef = paint
	prev.Activated:Connect(function()
		DefenseHud.watchNext(-1)
		paint()
	end)
	nextBtn.Activated:Connect(function()
		DefenseHud.watchNext(1)
		paint()
	end)

	local watched: { [Player]: RBXScriptConnection } = {}
	local function hook(p: Player)
		if watched[p] then
			return
		end
		watched[p] = p.AttributeChanged:Connect(function(name)
			if
				name == "CampState"
				or name == "Health"
				or name == "DownedLeft"
				or name == "Finished"
				or name == "Urso"
			then
				paint()
			end
		end)
		paint()
	end
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function(p)
		local conn = watched[p]
		if conn then
			conn:Disconnect()
			watched[p] = nil
		end
		task.defer(paint)
	end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
	gui:GetPropertyChangedSignal("Enabled"):Connect(paint)
	task.spawn(function()
		state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if state then
			state:GetAttributeChangedSignal("Phase"):Connect(paint)
		end
		paint()
	end)
end

return TeamClient
