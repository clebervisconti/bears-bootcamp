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
local DefenseCamera = require(script.DefenseCamera)
local SignText = require(script.SignText)
local CampaignClient = require(script.Campaign.CampaignClient)
local ItemClient = require(script.Campaign.ItemClient)
local PromptChip = require(script.Campaign.PromptChip)
local BearPicker = require(script.Campaign.BearPicker)
local Flicker = require(script.Campaign.Flicker)
local EndCard = require(script.Campaign.EndCard)
local CombatFeel = require(script.Campaign.CombatFeel)
local ItemBarCheck = require(script.Campaign.ItemBarCheck)
local TeamClient = require(script.Campaign.TeamClient)
local DownedFx = require(script.Campaign.DownedFx)
local UiAuditClient = require(script.UiAuditClient)
local GamepadFocus = require(script.GamepadFocus)
local PlaytestRelay = require(script.Campaign.PlaytestRelay)
PlaytestRelay.start()
local CourtyardLight = require(script.Campaign.CourtyardLight)
CourtyardLight.mount()
local LastZombies = require(script.Campaign.LastZombies)
LastZombies.mount()
local CameraFade = require(script.Campaign.CameraFade)
CameraFade.mount()
local ZombieLight = require(script.Campaign.ZombieLight)
ZombieLight.mount()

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
ItemClient.mount(gui)
PromptChip.mount(gui)
BearPicker.mount(gui)
Flicker.mount()
EndCard.mount()
CombatFeel.mount()
GamepadFocus.mount(gui)
-- Studio + PlaytestAuto only; does nothing in a published game.
UiAuditClient.start()
ItemBarCheck.start()
SignText.start()
DefenseCamera.mount()
CampaignClient.mount()
TeamClient.mount()
DownedFx.mount()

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
	useKit = function()
		ItemClient.use("kit")
	end,
	useSuco = function()
		ItemClient.use("suco")
	end,
	useThrow = function()
		ItemClient.use("throw")
	end,
	onBuilding = BuildClient.onChanged,
	hasWeapon = function()
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		return tool ~= nil and typeof(tool:GetAttribute("WeaponId")) == "string"
	end,
}, function(key)
	return i18n.t(key, DefenseHud.locale())
end, LocaleController.onChanged)

do
	-- The server publishes the mode on the state folder (ADR-005).
	local stateFolder = ReplicatedStorage:WaitForChild("DefenseState", 5)
	local mode = if stateFolder then stateFolder:GetAttribute("Mode") else nil
	local label = if mode == "campanha" then "campanha" else "school defense"
	print("[Bears Bootcamp] Client ready (" .. label .. ", locale=" .. locale .. ")")
end
