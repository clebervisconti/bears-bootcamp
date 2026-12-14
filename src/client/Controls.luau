--!strict
--[[
	Keyboard, Xbox/PlayStation and touch controls through the Input Action System.
	One action per thing a player does, with a binding for each device.

	                 Keyboard   Gamepad (Xbox / PS)      Touch
	Fire             F          R2 (the tool itself)     Fire button
	Reload           R          X / Square               Reload button (HUD)
	Ready / again    G          D-pad up                 Ready button (HUD)
	Build on/off     B          Y / Triangle             Build button (HUD)
	Shop             M          D-pad down               Shop button (HUD)
	-- while building (this context sinks R so it does not reload) --
	Place            click      L2                       tap the ground
	Rotate           R          B / Circle               Rotate button
	Next piece       Q          D-pad right              piece buttons
	Previous piece   —          D-pad left               piece buttons

	The HUD buttons already work by touch and click, so their actions only get
	keyboard and gamepad bindings; the Fire and Rotate buttons are new and only
	show when the player is on a touch screen (PreferredInput).
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Controls = {}

export type Handlers = {
	fire: () -> (),
	reload: () -> (),
	ready: () -> (),
	build: () -> (),
	shop: () -> (),
	place: () -> (),
	rotate: () -> (),
	nextPiece: () -> (),
	prevPiece: () -> (),
	isBuilding: () -> boolean,
	onBuilding: ((boolean) -> ()) -> (),
	hasWeapon: () -> boolean,
}

type Binding = { key: Enum.KeyCode?, button: GuiButton? }

local function action(context: InputContext, name: string, bindings: { Binding }, fn: () -> ()): InputAction
	local act = Instance.new("InputAction")
	act.Name = name
	act.Type = Enum.InputActionType.Bool
	for index, spec in bindings do
		local bind = Instance.new("InputBinding")
		bind.Name = name .. index
		if spec.key then
			bind.KeyCode = spec.key
		end
		if spec.button then
			bind.UIButton = spec.button
		end
		bind.Parent = act
	end
	act.Parent = context
	act.Pressed:Connect(function()
		if UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		fn()
	end)
	return act
end

local function roundButton(gui: ScreenGui, name: string, offset: UDim2, color: Color3): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = offset
	btn.Size = UDim2.fromOffset(72, 72)
	btn.BackgroundColor3 = color
	btn.BackgroundTransparency = 0.15
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextScaled = true
	btn.AutoLocalize = false
	btn.Visible = false
	btn.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = btn
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Thickness = 2
	stroke.Parent = btn
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.14, 0)
	pad.PaddingRight = UDim.new(0.14, 0)
	pad.Parent = btn
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 12
	cap.MaxTextSize = 18
	cap.Parent = btn
	return btn
end

function Controls.mount(gui: ScreenGui, handlers: Handlers, label: (string) -> string, onLocale: ((() -> ()) -> ()))
	local player = Players.LocalPlayer
	-- Touch buttons sit left of Roblox's jump button, bottom-right.
	local fireBtn = roundButton(gui, "FireButton", UDim2.new(1, -112, 1, -24), Color3.fromRGB(196, 30, 58))
	local rotateBtn = roundButton(gui, "RotateButton", UDim2.new(1, -194, 1, -24), Color3.fromRGB(30, 60, 140))

	-- Kept on this client only; nothing on the server reads these.
	local folder = Instance.new("Folder")
	folder.Name = "BearsInputs"
	folder.Parent = player:WaitForChild("PlayerScripts")

	local play = Instance.new("InputContext")
	play.Name = "PlayContext"
	play.Priority = 2000
	play.Parent = folder
	action(play, "Fire", { { key = Enum.KeyCode.F }, { button = fireBtn } }, handlers.fire)
	action(play, "Reload", { { key = Enum.KeyCode.R }, { key = Enum.KeyCode.ButtonX } }, handlers.reload)
	action(play, "Ready", { { key = Enum.KeyCode.G }, { key = Enum.KeyCode.DPadUp } }, handlers.ready)
	action(play, "Build", { { key = Enum.KeyCode.B }, { key = Enum.KeyCode.ButtonY } }, handlers.build)
	action(play, "Shop", { { key = Enum.KeyCode.M }, { key = Enum.KeyCode.DPadDown } }, handlers.shop)

	local build = Instance.new("InputContext")
	build.Name = "BuildContext"
	build.Priority = 3000
	-- Sink: while building, R turns the piece instead of reloading.
	build.Sink = true
	build.Enabled = false
	build.Parent = folder
	action(build, "Place", { { key = Enum.KeyCode.ButtonL2 } }, handlers.place)
	action(
		build,
		"Rotate",
		{ { key = Enum.KeyCode.R }, { key = Enum.KeyCode.ButtonB }, { button = rotateBtn } },
		handlers.rotate
	)
	action(build, "NextPiece", { { key = Enum.KeyCode.Q }, { key = Enum.KeyCode.DPadRight } }, handlers.nextPiece)
	action(build, "PrevPiece", { { key = Enum.KeyCode.DPadLeft } }, handlers.prevPiece)

	local function layout()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local building = handlers.isBuilding()
		build.Enabled = building
		fireBtn.Visible = touch and not building and handlers.hasWeapon()
		rotateBtn.Visible = touch and building
		fireBtn.Text = label("Fire")
		rotateBtn.Text = label("Rotate")
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	handlers.onBuilding(function()
		layout()
	end)
	onLocale(layout)
	local function watchTools(character: Model)
		character.ChildAdded:Connect(layout)
		character.ChildRemoved:Connect(layout)
		layout()
	end
	player.CharacterAdded:Connect(watchTools)
	if player.Character then
		watchTools(player.Character)
	end
	layout()
end

return Controls
