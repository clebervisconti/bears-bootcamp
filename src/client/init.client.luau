--!strict
--[[
	Bears Bootcamp — client bootstrap.
	Hub + CTF HUD + paintball input + PT/EN locale toggle.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local i18n = require(Shared:WaitForChild("i18n"))
local LocaleController = require(script.LocaleController)
local HubClient = require(script.HubClient)
local CtfClient = require(script.CtfClient)
local PaintballClient = require(script.PaintballClient)
local HudTheme = require(script.Hud.HudTheme)

local player = Players.LocalPlayer
local locale = LocaleController.resolve(player)

print(string.format(
	"[Bears Bootcamp] Client — %s | %s",
	i18n.t("ProductName", locale),
	i18n.t("Tagline", locale)
))

HubClient.mount(locale)
CtfClient.mount(locale)
PaintballClient.mount()

-- Language toggle (PT ↔ EN)
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "LocaleToggle"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local btn = Instance.new("TextButton")
	btn.Name = "Toggle"
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.Position = UDim2.new(1, -16, 0, 12)
	btn.Size = UDim2.fromOffset(110, 32)
	btn.BackgroundColor3 = HudTheme.Panel
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 14
	btn.TextColor3 = HudTheme.Text
	btn.Text = string.format("%s %s", i18n.t("LocaleToggle", locale), string.upper(locale))
	btn.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn
	local stroke = Instance.new("UIStroke")
	stroke.Color = HudTheme.Accent
	stroke.Parent = btn

	local function refreshLocaleBtn(loc: string)
		btn.Text = string.format("%s %s", i18n.t("LocaleToggle", loc :: any), string.upper(loc))
	end

	btn.MouseButton1Click:Connect(function()
		local nextLocale = LocaleController.toggle(player)
		refreshLocaleBtn(nextLocale)
	end)

	LocaleController.onChanged(function(loc)
		refreshLocaleBtn(loc)
	end)
end

print(string.format(
	"[Bears Bootcamp] Client ready (locale=%s, teams %d–%d)",
	LocaleController.get(),
	Config.Teams.MinPlayersPerTeam,
	Config.Teams.MaxPlayersPerTeam
))
