--!strict
--[[
	Tool.Activated covers mouse, touch, and gamepad R2. Direction is a unit vector.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local i18n = require(Shared:WaitForChild("i18n"))
local DefenseHud = require(script.Parent.DefenseHud)
local MenuGate = require(script.Parent.MenuGate)

local CombatClient = {}

local player = Players.LocalPlayer
local hooked: { [Tool]: boolean } = {}

local function actionRemote(): RemoteEvent?
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local ev = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if ev and ev:IsA("RemoteEvent") then
		return ev
	end
	return nil
end

local function aim(): Vector3?
	local cam = Workspace.CurrentCamera
	if not cam then
		return nil
	end
	local inset = GuiService:GetGuiInset()
	local screen: Vector2
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local mouse = UserInputService:GetMouseLocation()
		screen = Vector2.new(mouse.X - inset.X, mouse.Y - inset.Y)
	else
		local size = cam.ViewportSize
		screen = Vector2.new(size.X / 2, size.Y / 2)
	end
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	return ray.Direction
end

local function gated(): boolean
	if MenuGate.isOpen() or GuiService.MenuIsOpen or GuiService.SelectedObject ~= nil then
		return true
	end
	if UserInputService:GetFocusedTextBox() ~= nil then
		return true
	end
	return false
end

local function swing()
	if gated() then
		return
	end
	if player:GetAttribute("Downed") == true or player:GetAttribute("Finished") == true then
		return
	end
	local dir = aim()
	local ev = actionRemote()
	if dir and ev then
		ev:FireServer("swing", dir)
	end
end

local function hook(tool: Tool)
	if hooked[tool] or typeof(tool:GetAttribute("WeaponId")) ~= "string" then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(function()
		swing()
	end)
	tool.Destroying:Connect(function()
		hooked[tool] = nil
	end)
end

local function watch(container: Instance)
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			hook(child)
		end
	end)
	for _, child in container:GetChildren() do
		if child:IsA("Tool") then
			hook(child)
		end
	end
end

function CombatClient.mount()
	local backpack = player:WaitForChild("Backpack")
	watch(backpack)
	player.CharacterAdded:Connect(function(character)
		watch(character)
	end)
	if player.Character then
		watch(player.Character)
	end
	local folder = ReplicatedStorage:WaitForChild(Remotes.Folder)
	local toast = folder:WaitForChild(Remotes.DefenseToast)
	if toast:IsA("RemoteEvent") then
		toast.OnClientEvent:Connect(function(key, amount)
			if typeof(key) ~= "string" then
				return
			end
			local locale = DefenseHud.locale()
			if typeof(amount) == "number" then
				DefenseHud.toast(i18n.f(key, locale, amount))
			else
				DefenseHud.toast(i18n.t(key, locale))
			end
		end)
	end
end

return CombatClient
