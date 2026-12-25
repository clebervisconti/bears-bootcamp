--!strict
--[[
	Gamepad focus pass (E15-S8). With a gamepad:
	- When a menu opens (left drawer, shop drawer, pause card, Fim de jogo /
	  Vitória card) the first visible button gets the selection, so it is
	  highlighted and A presses it. Each menu is a SelectionGroup, so the
	  D-pad stays inside it.
	- The highlight is a thick yellow outline (PlayerGui.SelectionImageObject),
	  easy to see on the dark panels.
	- B closes the open drawer or the pause card (Back/Select stays Roblox's
	  UI-navigation toggle). While building, B keeps
	  turning the piece (BuildContext), and Y (Construir) closes building.
	Touch and keyboard are untouched: nothing is selected unless the
	preferred input is Gamepad.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local BuildClient = require(script.Parent.BuildClient)
local MatchChrome = require(script.Parent.MatchChrome)

local GamepadFocus = {}

local player = Players.LocalPlayer

-- Menus in priority order (the topmost open one gets the focus).
local MENUS = { "PauseCard", "Retry", "ShopDrawer", "EdgeDrawer" }

local function gamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

local function shown(obj: GuiObject): boolean
	local node: Instance? = obj
	while node and not node:IsA("ScreenGui") do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return node ~= nil and (node :: ScreenGui).Enabled
end

local function firstButton(root: Instance): GuiButton?
	if root:IsA("GuiButton") and shown(root) then
		return root
	end
	local best: GuiButton? = nil
	for _, d in root:GetDescendants() do
		if d:IsA("GuiButton") and d.Selectable and shown(d) and d.AbsoluteSize.X > 1 then
			if
				not best
				or d.AbsolutePosition.Y < best.AbsolutePosition.Y - 2
				or (
					math.abs(d.AbsolutePosition.Y - best.AbsolutePosition.Y) <= 2
					and d.AbsolutePosition.X < best.AbsolutePosition.X
				)
			then
				best = d
			end
		end
	end
	return best
end

local function within(obj: Instance?, root: Instance): boolean
	return obj ~= nil and (obj == root or obj:IsDescendantOf(root))
end

-- The open menu, or nil during play.
function GamepadFocus.openMenu(gui: ScreenGui): GuiObject?
	for _, name in MENUS do
		local menu = gui:FindFirstChild(name)
		if menu and menu:IsA("GuiObject") and menu.Visible then
			return menu
		end
	end
	return nil
end

function GamepadFocus.mount(gui: ScreenGui)
	local pg = player:WaitForChild("PlayerGui") :: PlayerGui
	local ring = Instance.new("Frame")
	ring.Name = "FocoGamepad"
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.fromScale(1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 214, 70)
	stroke.Thickness = 4
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = ring
	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(0, 8)
	ringCorner.Parent = ring
	pg.SelectionImageObject = ring

	local function refocus()
		if not gamepad() then
			return
		end
		local menu = GamepadFocus.openMenu(gui)
		local selected = GuiService.SelectedObject
		if menu then
			if not within(selected, menu) or not shown(selected :: GuiObject) then
				local target = firstButton(menu)
				if target then
					GuiService.SelectedObject = target
				end
			end
		elseif selected and selected:IsDescendantOf(gui) and not shown(selected) then
			GuiService.SelectedObject = nil
		end
	end

	local function adopt(child: Instance)
		if not child:IsA("GuiObject") then
			return
		end
		if table.find(MENUS, child.Name) then
			if not child:IsA("GuiButton") then
				child.SelectionGroup = true
				child.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
				child.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
				child.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
				child.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
			end
			child:GetPropertyChangedSignal("Visible"):Connect(function()
				task.defer(refocus)
			end)
		end
	end
	for _, child in gui:GetChildren() do
		adopt(child)
	end
	gui.ChildAdded:Connect(adopt)
	-- Drawer bodies swap inside the same EdgeDrawer: refocus when they change.
	local edge = gui:FindFirstChild("EdgeDrawer")
	if edge then
		for _, body in edge:GetChildren() do
			if body:IsA("GuiObject") then
				body:GetPropertyChangedSignal("Visible"):Connect(function()
					task.defer(refocus)
				end)
			end
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if gamepad() then
			refocus()
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
	end)

	-- B closes the drawer or the pause card (not while building: B turns the
	-- piece there). Read even when processed: the engine also uses B to drop
	-- the selection. Back/Select is left to Roblox (it toggles UI navigation).
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.ButtonB or BuildClient.isBuilding() then
			return
		end
		local menu = GamepadFocus.openMenu(gui)
		if not menu then
			return
		end
		if menu.Name == "PauseCard" then
			if MatchChrome.isPaused() then
				MatchChrome.togglePause()
			end
		elseif menu.Name == "EdgeDrawer" or menu.Name == "ShopDrawer" then
			MatchChrome.closeDrawers()
		end
		task.defer(refocus)
	end)
end

return GamepadFocus
