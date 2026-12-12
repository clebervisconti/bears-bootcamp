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

-- Language toggle (PT ↔ EN) — clear pill for kids / parents
do
	local HudHelpers = require(script.Hud.HudHelpers)
	local gui = Instance.new("ScreenGui")
	gui.Name = "LocaleToggle"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	local btn = Instance.new("TextButton")
	btn.Name = "Toggle"
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.Position = UDim2.new(1, -16, 0, 12)
	btn.Size = UDim2.fromOffset(128, 40)
	btn.BackgroundColor3 = HudTheme.Panel
	btn.Font = HudTheme.FontTitle
	btn.TextSize = HudTheme.BodySize
	btn.TextColor3 = HudTheme.Text
	btn.AutoButtonColor = true
	btn.Parent = gui
	HudHelpers.corner(btn, HudTheme.ButtonCorner)
	HudHelpers.stroke(btn, HudTheme.Accent, 2)

	local function refreshLocaleBtn(loc: string)
		-- Show both options with active language emphasized: PT | EN
		if loc == "pt" then
			btn.Text = "PT  ·  en"
		else
			btn.Text = "pt  ·  EN"
		end
	end

	refreshLocaleBtn(locale)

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
