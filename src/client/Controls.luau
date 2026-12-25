--!strict
--[[
	Keyboard, Xbox/PlayStation and touch controls through the Input Action System.
	One action per thing a player does, with a binding for each device.

	                 Keyboard   Gamepad (Xbox / PS)      Touch
	Fire             mouse      R2 (the tool itself)     Fire button
	Reload           R          X / Square               Reload on the hotbar
	Equip gun        1          L1                       Gun on the hotbar
	Equip melee      2          R1                       Knife on the hotbar
	Build on/off     B          Y / Triangle             Construir
	Shop             G          D-pad down               Loja
	Roles            F          D-pad left               Funções
	Pause            P          D-pad up                 Pausa
	-- campaign items (E6), item row on the left edge --
	Kit              3          D-pad right              Kit slot
	Suco             4          L3 (left stick click)    Suco slot
	Throw            5          L2                       Arremesso slot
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
	fireButton: () -> (),
	reload: () -> (),
	ready: () -> (),
	build: () -> (),
	shop: () -> (),
	roles: () -> (),
	pause: () -> (),
	equipGun: () -> (),
	equipMelee: () -> (),
	place: () -> (),
	rotate: () -> (),
	nextPiece: () -> (),
	prevPiece: () -> (),
	isBuilding: () -> boolean,
	onBuilding: ((boolean) -> ()) -> (),
	hasWeapon: () -> boolean,
	useKit: (() -> ())?,
	useSuco: (() -> ())?,
	useThrow: (() -> ())?,
}

type Binding = { key: Enum.KeyCode?, button: GuiButton? }

local function action(
	context: InputContext,
	name: string,
	bindings: { Binding },
	fn: () -> ()
): InputAction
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

function Controls.mount(
	gui: ScreenGui,
	handlers: Handlers,
	label: (string) -> string,
	onLocale: (() -> ()) -> ()
)
	local player = Players.LocalPlayer
	-- Touch buttons sit left of Roblox's jump button, bottom-right.
	local fireBtn =
		roundButton(gui, "FireButton", UDim2.new(1, -112, 1, -24), Color3.fromRGB(196, 30, 58))
	local rotateBtn =
		roundButton(gui, "RotateButton", UDim2.new(1, -194, 1, -24), Color3.fromRGB(30, 60, 140))

	-- Kept on this client only; nothing on the server reads these.
	local folder = Instance.new("Folder")
	folder.Name = "BearsInputs"
	folder.Parent = player:WaitForChild("PlayerScripts")

	local play = Instance.new("InputContext")
	play.Name = "PlayContext"
	play.Priority = 2000
	play.Parent = folder
	action(play, "Fire", {}, handlers.fire)
	fireBtn.Activated:Connect(function()
		handlers.fireButton()
	end)
	action(
		play,
		"Reload",
		{ { key = Enum.KeyCode.R }, { key = Enum.KeyCode.ButtonX } },
		handlers.reload
	)
	action(play, "Ready", {}, handlers.ready)
	action(
		play,
		"Build",
		{ { key = Enum.KeyCode.B }, { key = Enum.KeyCode.ButtonY } },
		handlers.build
	)
	action(
		play,
		"Shop",
		{ { key = Enum.KeyCode.G }, { key = Enum.KeyCode.DPadDown } },
		handlers.shop
	)
	action(
		play,
		"Roles",
		{ { key = Enum.KeyCode.F }, { key = Enum.KeyCode.DPadLeft } },
		handlers.roles
	)
	action(
		play,
		"Pause",
		{ { key = Enum.KeyCode.P }, { key = Enum.KeyCode.DPadUp } },
		handlers.pause
	)
	action(
		play,
		"EquipGun",
		{ { key = Enum.KeyCode.One }, { key = Enum.KeyCode.ButtonL1 } },
		handlers.equipGun
	)
	action(
		play,
		"EquipMelee",
		{ { key = Enum.KeyCode.Two }, { key = Enum.KeyCode.ButtonR1 } },
		handlers.equipMelee
	)
	-- Campaign items. None of these keys touch Jump (Space / A) or Fire (R2).
	-- L2 is Place only inside BuildContext, which sinks while building.
	local useKit, useSuco, useThrow = handlers.useKit, handlers.useSuco, handlers.useThrow
	if useKit then
		action(
			play,
			"UseKit",
			{ { key = Enum.KeyCode.Three }, { key = Enum.KeyCode.DPadRight } },
			useKit
		)
	end
	if useSuco then
		action(
			play,
			"UseSuco",
			{ { key = Enum.KeyCode.Four }, { key = Enum.KeyCode.ButtonL3 } },
			useSuco
		)
	end
	if useThrow then
		action(
			play,
			"UseThrow",
			{ { key = Enum.KeyCode.Five }, { key = Enum.KeyCode.ButtonL2 } },
			useThrow
		)
	end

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
	action(
		build,
		"NextPiece",
		{ { key = Enum.KeyCode.Q }, { key = Enum.KeyCode.DPadRight } },
		handlers.nextPiece
	)
	action(build, "PrevPiece", { { key = Enum.KeyCode.DPadLeft } }, handlers.prevPiece)

	-- MatchChrome places it from the live JumpButton (TouchFit); same size here.
	fireBtn.Size = UDim2.fromOffset(112, 48)
	fireBtn.TextSize = 18
	fireBtn.TextScaled = false

	local stick = Instance.new("Frame")
	stick.Name = "MoveStick"
	stick.AnchorPoint = Vector2.new(0, 1)
	stick.Position = UDim2.new(0, 20, 1, -20)
	stick.Size = UDim2.fromOffset(128, 128)
	stick.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	stick.BackgroundTransparency = 0.35
	stick.Active = true
	stick.Visible = false
	stick.Parent = gui
	local stickCorner = Instance.new("UICorner")
	stickCorner.CornerRadius = UDim.new(1, 0)
	stickCorner.Parent = stick
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.fromScale(0.5, 0.5)
	knob.Size = UDim2.fromOffset(52, 52)
	knob.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
	knob.Parent = stick
	local knobCorner = Instance.new("UICorner")
	knobCorner.CornerRadius = UDim.new(1, 0)
	knobCorner.Parent = knob
	local stickInput: InputObject? = nil
	local stickVector = Vector3.zero
	local function setKnob(localX: number, localY: number)
		local dx = math.clamp(localX - 64, -48, 48)
		local dy = math.clamp(localY - 64, -48, 48)
		knob.Position = UDim2.new(0.5, dx, 0.5, dy)
		local mag = Vector2.new(dx, dy).Magnitude
		if mag < 8 then
			stickVector = Vector3.zero
		else
			stickVector = Vector3.new(dx / 48, 0, dy / 48)
		end
	end
	stick.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			stickInput = input
			local rel = Vector2.new(input.Position.X, input.Position.Y) - stick.AbsolutePosition
			setKnob(rel.X, rel.Y)
		end
	end)
	stick.InputChanged:Connect(function(input)
		if input == stickInput then
			local rel = Vector2.new(input.Position.X, input.Position.Y) - stick.AbsolutePosition
			setKnob(rel.X, rel.Y)
		end
	end)
	local function releaseStick(input: InputObject)
		if input == stickInput then
			stickInput = nil
			stickVector = Vector3.zero
			knob.Position = UDim2.fromScale(0.5, 0.5)
			local character = player.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum:Move(Vector3.zero, true)
			end
		end
	end
	stick.InputEnded:Connect(releaseStick)
	UserInputService.InputEnded:Connect(releaseStick)
	game:GetService("RunService").RenderStepped:Connect(function()
		if stickVector.Magnitude < 0.05 then
			return
		end
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local cam = workspace.CurrentCamera
		if not hum or not cam then
			return
		end
		local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
		local right = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
		if look.Magnitude < 0.05 or right.Magnitude < 0.05 then
			return
		end
		-- Stick Z is positive toward the bottom of the screen. Up walks forward.
		local world = right.Unit * stickVector.X + look.Unit * -stickVector.Z
		hum:Move(world, false)
	end)

	local function layout()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local building = handlers.isBuilding()
		local modal = gui:GetAttribute("HudModal") == true
		build.Enabled = building and not modal
		-- Fire and rotate show on touch. Desktop and gamepad keep the hotbar clear.
		fireBtn.Visible = touch and not modal and not building and handlers.hasWeapon()
		rotateBtn.Visible = touch and not modal and building
		-- Touch movement stays on Roblox's thumbstick.
		stick.Visible = false
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		local weaponId = tool and tool:GetAttribute("WeaponId")
		local melee = weaponId == "Knife" or weaponId == "Hammer" or weaponId == "Bat"
		fireBtn.Text = label(if melee then "Attack" else "Fire")
		rotateBtn.Text = label("Rotate")
		if not stick.Visible then
			stickVector = Vector3.zero
			knob.Position = UDim2.fromScale(0.5, 0.5)
		end
	end
	gui:GetAttributeChangedSignal("HudModal"):Connect(layout)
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
