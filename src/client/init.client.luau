--!strict
--[[
	Bears Bootcamp client. School defense HUD, shop, building, and the knife.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local LocaleController = require(script.LocaleController)
local DefenseHud = require(script.DefenseHud)
local ShopClient = require(script.ShopClient)
local BuildClient = require(script.BuildClient)
local CombatClient = require(script.CombatClient)
local ZombieBars = require(script.ZombieBars)
local WallBars = require(script.WallBars)
local TeleportBar = require(script.TeleportBar)

local player = Players.LocalPlayer
local locale = LocaleController.resolve(player)

pcall(function()
	StarterGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	player:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)
task.spawn(function()
	for _ = 1, 8 do
		local ok = pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

print(
	string.format(
		"[Bears Bootcamp] Client — %s | %s",
		i18n.t("ProductName", locale),
		i18n.t("Tagline", locale)
	)
)

local gui = DefenseHud.mount()
ShopClient.mount()
BuildClient.mount(gui)
CombatClient.mount()
ZombieBars.mount()
WallBars.mount()
TeleportBar.mount(gui)

local function fire(action: string)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action)
	end
end

DefenseHud.on("ready", function()
	fire("ready")
end)
DefenseHud.on("retry", function()
	fire("retry")
end)
DefenseHud.on("reload", function()
	fire("reload")
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.ButtonB then
		return
	end
end)

print("[Bears Bootcamp] Client ready (school defense, locale=" .. locale .. ")")
