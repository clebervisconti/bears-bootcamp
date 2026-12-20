--!strict
--[[
	Bears Bootcamp client. School defense HUD, shop, building, and the knife.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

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
local Controls = require(script.Controls)
local GameFeel = require(script.GameFeel)
local PathArrows = require(script.PathArrows)
local WeekClient = require(script.WeekClient)
local MatchChrome = require(script.MatchChrome)
local SignText = require(script.SignText)

local player = Players.LocalPlayer
local locale = LocaleController.resolve(player)

pcall(function()
	StarterGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	player:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end)
local function hideChat()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
	TextChatService.ChatWindowConfiguration.Enabled = false
	TextChatService.ChatInputBarConfiguration.Enabled = false
	TextChatService.BubbleChatConfiguration.Enabled = false
	-- This place still starts the legacy chat, which ignores the TextChat flags
	-- and draws its help line over Vida.
	local gui = player:FindFirstChild("PlayerGui")
	local chatGui = gui and gui:FindFirstChild("Chat")
	if chatGui and chatGui:IsA("LayerCollector") then
		chatGui.Enabled = false
	end
end
task.spawn(function()
	local gui = player:WaitForChild("PlayerGui")
	gui.ChildAdded:Connect(function(child)
		if child.Name == "Chat" and child:IsA("LayerCollector") then
			child.Enabled = false
		end
	end)
	for _ = 1, 8 do
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			hideChat()
		end)
		task.wait(0.5)
	end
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
GameFeel.mount(gui)
ShopClient.mount()
BuildClient.mount(gui)
CombatClient.mount()
ZombieBars.mount()
WallBars.mount()
TeleportBar.mount(gui)
PathArrows.mount()
WeekClient.mount(gui)
MatchChrome.mount(gui)
SignText.start()

local function fire(action: string, a: any?)
	local folder = ReplicatedStorage:FindFirstChild(Remotes.Folder)
	local remote = folder and folder:FindFirstChild(Remotes.DefenseAction)
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(action, a)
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
DefenseHud.on("skipDown", function()
	fire("skip", true)
end)
DefenseHud.on("skipUp", function()
	fire("skip", false)
end)
DefenseHud.on("here", function()
	fire("signal", "here")
end)
DefenseHud.on("care", function()
	fire("signal", "care")
end)
DefenseHud.on("nudge", function()
	fire("signal", "skip")
end)
DefenseHud.on("equipMelee", function()
	local id = player:GetAttribute("MeleeId")
	if typeof(id) == "string" then
		fire("equip", id)
	end
end)
DefenseHud.on("equipGun", function()
	local id = player:GetAttribute("GunId")
	if typeof(id) == "string" and id ~= "" then
		fire("equip", id)
	end
end)
DefenseHud.on("piece", function()
	BuildClient.toggle()
end)

Controls.mount(gui, {
	fire = CombatClient.fire,
	fireButton = CombatClient.fireButton,
	reload = function()
		DefenseHud.press("reload")
	end,
	ready = function()
		DefenseHud.press("ready")
	end,
	build = BuildClient.toggle,
	shop = function()
		DefenseHud.press("shop")
	end,
	roles = function()
		MatchChrome.open("roles")
	end,
	pause = function()
		MatchChrome.togglePause()
	end,
	equipGun = function()
		DefenseHud.press("equipGun")
	end,
	equipMelee = function()
		DefenseHud.press("equipMelee")
	end,
	place = BuildClient.placeCenter,
	rotate = BuildClient.rotate,
	nextPiece = function()
		BuildClient.cycle(1)
	end,
	prevPiece = function()
		BuildClient.cycle(-1)
	end,
	isBuilding = BuildClient.isBuilding,
	onBuilding = BuildClient.onChanged,
	hasWeapon = function()
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		return tool ~= nil and typeof(tool:GetAttribute("WeaponId")) == "string"
	end,
}, function(key)
	return i18n.t(key, DefenseHud.locale())
end, LocaleController.onChanged)

print("[Bears Bootcamp] Client ready (school defense, locale=" .. locale .. ")")
