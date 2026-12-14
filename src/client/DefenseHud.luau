--!strict
--[[
	School HUD. Scale frames, CoreUISafeInsets, authored PT/EN, AutoLocalize off.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local HudTheme = require(script.Parent.Hud.HudTheme)
local HudHelpers = require(script.Parent.Hud.HudHelpers)
local LocaleController = require(script.Parent.LocaleController)

local DefenseHud = {}

local player = Players.LocalPlayer
local locale = LocaleController.get()
local handlers: { [string]: () -> () } = {}
local building = false

local banner: TextLabel
local detail: TextLabel
local stats: TextLabel
local toastLabel: TextLabel
local readyBtn: TextButton
local retryBtn: TextButton
local shopBtn: TextButton
local buildBtn: TextButton
local reloadBtn: TextButton

local function label(parent: Instance, name: string, size: UDim2, pos: UDim2): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundColor3 = HudTheme.Panel
	text.BackgroundTransparency = 0.15
	text.TextColor3 = HudTheme.Text
	text.Font = HudTheme.FontBody
	text.TextScaled = true
	text.TextWrapped = true
	text.AutoLocalize = false
	text.Size = size
	text.Position = pos
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Parent = parent
	HudHelpers.corner(text, 8)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.04, 0)
	pad.PaddingRight = UDim.new(0.04, 0)
	pad.Parent = text
	local cap = Instance.new("UITextSizeConstraint")
	cap.MinTextSize = 12
	cap.MaxTextSize = 28
	cap.Parent = text
	return text
end

local function button(parent: Instance, name: string, pos: UDim2): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.Position = pos
	btn.Size = UDim2.fromScale(0.2, 0.07)
	btn.BackgroundColor3 = HudTheme.Panel
	btn.TextColor3 = HudTheme.Text
	btn.Font = HudTheme.FontTitle
	btn.TextScaled = true
	btn.AutoLocalize = false
	btn.Parent = parent
	HudHelpers.corner(btn, 8)
	HudHelpers.stroke(btn, HudTheme.Accent, 2)
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 22
	cap.MinTextSize = 12
	cap.Parent = btn
	return btn
end

function DefenseHud.on(name: string, fn: () -> ())
	handlers[name] = fn
end

function DefenseHud.setBuildLabel(value: boolean)
	building = value
	buildBtn.Text = i18n.t(if building then "BuildOff" else "Build", locale)
end

local function refresh()
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	local phase = if state then state:GetAttribute("Phase") else "build"
	local wave = if state then state:GetAttribute("Wave") else 1
	local clock = if state then state:GetAttribute("Clock") else 0
	local remaining = if state then state:GetAttribute("Remaining") else 0
	local quota = if state then state:GetAttribute("Quota") else 0
	local queued = if state then state:GetAttribute("Queued") else 0
	local releasing = if state then state:GetAttribute("Releasing") else false
	local bannerKey = if state then state:GetAttribute("Banner") else "Hold"
	if typeof(wave) ~= "number" then
		wave = 1
	end
	if typeof(clock) ~= "number" then
		clock = 0
	end
	if typeof(remaining) ~= "number" then
		remaining = 0
	end
	if typeof(quota) ~= "number" then
		quota = 0
	end
	if typeof(queued) ~= "number" then
		queued = 0
	end
	if typeof(bannerKey) ~= "string" then
		bannerKey = "Hold"
	end
	banner.Text = i18n.t(bannerKey, locale)
	if phase == "wave" then
		detail.Text = i18n.f("Wave", locale, wave)
			.. "\n"
			.. i18n.f("ZombieCount", locale, remaining, quota)
			.. "\n"
			.. i18n.f("Queue", locale, queued)
			.. "\n"
			.. i18n.t(if releasing then "Arriving" else "Finish", locale)
			.. "  "
			.. i18n.f("Clock", locale, clock)
	elseif phase == "clear" then
		detail.Text = i18n.t("Safe", locale)
	elseif phase == "lost" then
		detail.Text = i18n.t("Lost", locale)
	else
		detail.Text = i18n.t("Tip", locale) .. "\n" .. i18n.f("Clock", locale, clock)
	end
	local health = player:GetAttribute("Health") or 100
	local coins = player:GetAttribute("Coins") or 0
	stats.Text = string.format(
		"%s %s   %s %s",
		i18n.t("Health", locale),
		tostring(health),
		i18n.t("CoinsWord", locale),
		tostring(coins)
	)
	local equipped = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if equipped and equipped:GetAttribute("WeaponId") == "Pistol" then
		stats.Text ..= string.format(
			"\n%s %s / %s",
			i18n.t("Bullets", locale),
			tostring(player:GetAttribute("PistolMag") or 0),
			tostring(player:GetAttribute("PistolAmmo") or 0)
		)
	end
	if player:GetAttribute("Downed") == true then
		stats.Text ..= "\n" .. i18n.t("Downed", locale)
	end
	readyBtn.Visible = phase == "build" or phase == "break"
	retryBtn.Visible = phase == "lost"
	readyBtn.Text = i18n.t("Ready", locale)
	retryBtn.Text = i18n.t("Retry", locale)
	shopBtn.Text = i18n.t("Shop", locale)
	buildBtn.Text = i18n.t(if building then "BuildOff" else "Build", locale)
	reloadBtn.Text = i18n.t("Reload", locale)
end

function DefenseHud.mount()
	locale = LocaleController.get()
	local gui = Instance.new("ScreenGui")
	gui.Name = "SchoolHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")

	-- Everything sits in the top-right corner, out of the middle of the view.
	local function corner(item: GuiObject, y: number, w: number, h: number)
		item.AnchorPoint = Vector2.new(1, 0)
		item.Position = UDim2.fromScale(0.99, y)
		item.Size = UDim2.fromScale(w, h)
	end
	banner = label(gui, "Banner", UDim2.new(), UDim2.new())
	corner(banner, 0.075, 0.24, 0.05)
	detail = label(gui, "Detail", UDim2.new(), UDim2.new())
	corner(detail, 0.13, 0.24, 0.13)
	detail.BackgroundTransparency = 0.3
	stats = label(gui, "Stats", UDim2.new(), UDim2.new())
	corner(stats, 0.265, 0.24, 0.07)
	stats.TextXAlignment = Enum.TextXAlignment.Left
	toastLabel = label(gui, "Toast", UDim2.fromScale(0.34, 0.05), UDim2.fromScale(0.5, 0.02))
	toastLabel.Visible = false

	shopBtn = button(gui, "Shop", UDim2.fromScale(0.99, 0.35))
	readyBtn = button(gui, "Ready", UDim2.fromScale(0.99, 0.42))
	retryBtn = button(gui, "Retry", UDim2.fromScale(0.99, 0.42))
	reloadBtn = button(gui, "Reload", UDim2.fromScale(0.99, 0.49))
	-- Materials come from the chests; their counts show on the build bar.
	buildBtn = button(gui, "Build", UDim2.fromScale(0.99, 0.56))
	for _, b in { shopBtn, readyBtn, retryBtn, reloadBtn, buildBtn } do
		b.Size = UDim2.fromScale(0.15, 0.06)
	end
	retryBtn.Visible = false

	local localeBtn = button(gui, "Locale", UDim2.fromScale(0.99, 0.015))
	localeBtn.Size = UDim2.fromScale(0.1, 0.05)
	local function localeText()
		localeBtn.Text = if locale == "pt" then "PT · en" else "pt · EN"
	end
	localeText()

	shopBtn.MouseButton1Click:Connect(function()
		local fn = handlers.shop
		if fn then
			fn()
		end
	end)
	buildBtn.MouseButton1Click:Connect(function()
		local fn = handlers.build
		if fn then
			fn()
		end
	end)
	readyBtn.MouseButton1Click:Connect(function()
		local fn = handlers.ready
		if fn then
			fn()
		end
	end)
	retryBtn.MouseButton1Click:Connect(function()
		local fn = handlers.retry
		if fn then
			fn()
		end
	end)
	reloadBtn.MouseButton1Click:Connect(function()
		local fn = handlers.reload
		if fn then
			fn()
		end
	end)
	localeBtn.MouseButton1Click:Connect(function()
		locale = LocaleController.toggle(player)
		localeText()
		refresh()
		local fn = handlers.locale
		if fn then
			fn()
		end
	end)

	LocaleController.onChanged(function(nextLocale)
		locale = nextLocale
		localeText()
		refresh()
	end)

	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 30)
		if state then
			state.AttributeChanged:Connect(refresh)
		end
		player.AttributeChanged:Connect(refresh)
		-- Show the bullet count as soon as the pistol is in hand.
		local function watchTools(character: Model)
			character.ChildAdded:Connect(refresh)
			character.ChildRemoved:Connect(refresh)
		end
		player.CharacterAdded:Connect(watchTools)
		if player.Character then
			watchTools(player.Character)
		end
		refresh()
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or GuiService.MenuIsOpen then
			return
		end
		if input.KeyCode == Enum.KeyCode.R then
			local fn = handlers.reload
			if fn then
				fn()
			end
		end
	end)

	refresh()
	return gui
end

function DefenseHud.toast(text: string)
	toastLabel.Text = text
	toastLabel.Visible = true
	toastLabel.AutoLocalize = false
	task.delay(2.2, function()
		if toastLabel.Text == text then
			toastLabel.Visible = false
		end
	end)
end

function DefenseHud.locale(): string
	return locale
end

return DefenseHud
