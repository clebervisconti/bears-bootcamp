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
local MaterialIcons = require(script.Parent.MaterialIcons)
local BuildClient = require(script.Parent.BuildClient)
local MenuGate = require(script.Parent.MenuGate)
local CampaignText = require(Shared:WaitForChild("Campaign"):WaitForChild("CampaignText"))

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
	-- Aim at what is under the cursor, from the character's chest, so the shot
	-- goes where the player clicked even with the camera above or behind them.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return ray.Direction
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character :: Instance }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 400, params)
	local target = if hit then hit.Position else ray.Origin + ray.Direction * 400
	local from = root.Position + Vector3.new(0, 1.5, 0)
	local dir = target - from
	if dir.Magnitude < 0.5 then
		return ray.Direction
	end
	return dir.Unit
end

local function gated(): boolean
	if MenuGate.isOpen() or GuiService.MenuIsOpen or GuiService.SelectedObject ~= nil then
		return true
	end
	if UserInputService:GetFocusedTextBox() ~= nil then
		return true
	end
	if BuildClient.isBuilding() then
		return true
	end
	return false
end

-- Keyboard aim: the closest zombie in front of the character, or straight
-- ahead when none is near. Lets a player shoot with F and no mouse.
local function autoAim(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local from = root.Position + Vector3.new(0, 1.5, 0)
	local facing = root.CFrame.LookVector
	local best: Vector3? = nil
	local bestDist = 70
	local folder = Workspace:FindFirstChild("Zombies")
	if folder then
		for _, model in folder:GetChildren() do
			local body = model:FindFirstChild("HumanoidRootPart")
			if body and body:IsA("BasePart") then
				local offset = body.Position - from
				local dist = offset.Magnitude
				local flat = Vector3.new(offset.X, 0, offset.Z)
				if dist < bestDist and flat.Magnitude > 0.1 and flat.Unit:Dot(facing) > 0.5 then
					best = offset.Unit
					bestDist = dist
				end
			end
		end
	end
	return best or facing
end

local function swing(override: Vector3?, fromButton: boolean?)
	if BuildClient.isBuilding() then
		return
	end
	if fromButton then
		if MenuGate.isOpen() or GuiService.MenuIsOpen then
			return
		end
	elseif gated() then
		return
	end
	if player:GetAttribute("Downed") == true or player:GetAttribute("Finished") == true then
		return
	end
	local dir = override or aim()
	local ev = actionRemote()
	if dir and ev then
		ev:FireServer("swing", dir)
	end
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local weaponId = tool and tool:GetAttribute("WeaponId")
	if weaponId == "Pistol" or weaponId == "Pump" then
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local puff = Instance.new("Part")
			puff.Name = "Muzzle"
			puff.Anchored = true
			puff.CanCollide = false
			puff.CanQuery = false
			puff.CanTouch = false
			puff.Transparency = 1
			puff.Size = Vector3.new(0.4, 0.4, 0.4)
			puff.CFrame = root.CFrame * CFrame.new(0, 1.2, -2)
			puff.Parent = Workspace
			local dust = Instance.new("ParticleEmitter")
			dust.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245))
			dust.LightEmission = 0.2
			dust.Size = NumberSequence.new(0.35, 0)
			dust.Lifetime = NumberRange.new(0.08, 0.16)
			dust.Speed = NumberRange.new(1, 3)
			dust.Rate = 0
			dust.Parent = puff
			dust:Emit(8)
			task.delay(0.3, function()
				puff:Destroy()
			end)
		end
	end
	if weaponId == "Pump" then
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.CameraOffset = Vector3.new(0, 0.12, 0.35)
			task.delay(0.08, function()
				if humanoid.Parent then
					humanoid.CameraOffset = Vector3.zero
				end
			end)
		end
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

-- F, or the fire button on a phone: shoot or swing at the nearest zombie in front.
local function shoot(fromButton: boolean)
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool and typeof(tool:GetAttribute("WeaponId")) == "string" then
		swing(autoAim(), fromButton)
	end
end

function CombatClient.fire()
	shoot(false)
end

-- The on-screen button must shoot even while the chat box is open.
function CombatClient.fireButton()
	shoot(true)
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
			-- Cycle 5 item 8: device-correct control words (E / B / o botão).
			key = CampaignText.deviceKey(key)
			local material = key:match("^Chest(%u%l+)$")
			local hold = if key == "FellBack" or key == "FellBackOne" then 3.2 else nil
			if material and typeof(amount) == "number" then
				-- A chest gave a material: show its picture (Cleber).
				MaterialIcons.popup(material, i18n.f(key, locale, amount))
			elseif typeof(amount) == "number" then
				DefenseHud.toast(i18n.f(key, locale, amount), hold)
			else
				DefenseHud.toast(i18n.t(key, locale), hold)
			end
		end)
	end
end

return CombatClient
