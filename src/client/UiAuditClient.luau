--!strict
--[[
	Studio-only UI audit (E15-S3). Runs only when RunService:IsStudio() and
	the Workspace attribute PlaytestAuto is true, so it never runs in a
	published game. Lists every visible GuiButton on this client, including
	Roblox's PlayerGui.TouchGui JumpButton (touch / device emulator), and
	prints numbers the playtest can grep:

	  UI AUDIT START viewport=WxH canvas=WxH input=Touch phase=...
	  UI AUDIT BTN <gui>/<path> x=.. y=.. w=.. h=..
	  UI AUDIT OVERLAP <a> | <b> area=..
	  UI AUDIT SMALL <name> WxH          (a side under 44 px)
	  UI AUDIT CENTER <name>             (in the centre band during play)
	  UI AUDIT JUMP_SHOOT gap=N          (touch, in play: Pular vs Atirar >= 12)
	  UI AUDIT JUMP_SHOOT n/a (KeyboardAndMouse|Gamepad)    (no touch pair)
	  UI AUDIT JUMP_SHOOT n/a (Touch, pausa|construindo|..) (absent on purpose)
	  UI AUDIT JUMP_SHOOT FAIL sem Atirar|sem Pular ...     (touch gap)
	  UI AUDIT LABEL <CampanhaHud/...|SchoolHud/ItemBar> x= y= w= h=
	  UI AUDIT LABEL_CENTER <name>       (campaign label in the centre band)
	  UI AUDIT LABEL_OVERLAP <label> | <button> area=..
	  UI AUDIT WORD_BREAK <path> '<word>' size= largura=  (cycle 4)
	  PASS|FAIL label_word_break count=N
	  PASS|FAIL rail_traversal_only_pause, rail_compact_short (campaign)
	  PASS|FAIL hud_scale_tenfoot | hud_scale_desktop | hud_scale k= pad= (campaign)
	  PASS|FAIL hold_top_slot_<HoldSkip|PromptChip> (short campaign screens)
	  UI AUDIT GAMEPAD_FOCUS ok <path> | n/a (...) | FAIL <menu> aberto ...
	  UI AUDIT RESULT pass|fail buttons=N overlaps=N small=N center=N

	Rectangles use the shared AbsolutePosition space (as TouchFit does); the
	centre band is measured on the HUD canvas (SchoolHud). Buttons inside
	BillboardGui / SurfaceGui (world prompts) are not screen controls and are
	skipped. Runs 8 s after start and again when the viewport, the preferred
	input or the phase changes (at most every 2 s).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Names = require(Shared:WaitForChild("Defense"):WaitForChild("Names"))
local UiAudit = require(Shared:WaitForChild("Defense"):WaitForChild("UiAudit"))
local TextFit = require(Shared:WaitForChild("Defense"):WaitForChild("TextFit"))
local LabelFit = require(script.Parent.Hud.LabelFit)
local Slots = require(script.Parent.Hud.Slots)
local BuildClient = require(script.Parent.BuildClient)
local GamepadFocus = require(script.Parent.GamepadFocus)
local GuiService = game:GetService("GuiService")

local UiAuditClient = {}

local player = Players.LocalPlayer

local function enabled(): boolean
	return RunService:IsStudio() and Workspace:GetAttribute("PlaytestAuto") == true
end

local function shown(obj: GuiObject, root: ScreenGui): boolean
	local node: Instance? = obj
	while node and node ~= root do
		if node:IsA("BillboardGui") or node:IsA("SurfaceGui") then
			return false
		end
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return node == root
end

local function pathOf(obj: Instance, root: Instance): string
	local parts = {}
	local node: Instance? = obj
	while node and node ~= root do
		table.insert(parts, 1, node.Name)
		node = node.Parent
	end
	return root.Name .. "/" .. table.concat(parts, "/")
end

local function phaseNow(): string
	local state = ReplicatedStorage:FindFirstChild(Names.State)
	local phase = state and state:GetAttribute("Phase")
	return if typeof(phase) == "string" then phase else "?"
end

local function visibleIn(hud: Instance?, name: string): boolean
	local d = hud and hud:FindFirstChild(name)
	return d ~= nil and d:IsA("GuiObject") and d.Visible
end

-- Why the touch Pular/Atirar pair may be absent on purpose, or "" in play.
local function touchSkip(hud: Instance?, phase: string): string
	if phase == "lost" then
		return "fim de jogo"
	elseif phase == "clear" then
		return "vitoria"
	elseif visibleIn(hud, "PauseCard") then
		return "pausa"
	elseif BuildClient.isBuilding() then
		return "construindo"
	elseif hud and hud:GetAttribute("HudModal") == true then
		return "menu"
	elseif visibleIn(hud, "EdgeDrawer") or visibleIn(hud, "ShopDrawer") then
		return "gaveta aberta"
	end
	local camp = player:GetAttribute("CampState")
	if (camp ~= nil and camp ~= "Standing") or player:GetAttribute("Downed") == true then
		return "urso caido"
	end
	return ""
end

function UiAuditClient.run(): UiAudit.Report?
	if not enabled() then
		return nil
	end
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return nil
	end
	local cam = Workspace.CurrentCamera
	local viewport = if cam then cam.ViewportSize else Vector2.zero
	local hud = pg:FindFirstChild("SchoolHud")
	local canvasPos = Vector2.zero
	local canvasSize = viewport
	if hud and hud:IsA("ScreenGui") then
		canvasPos = hud.AbsolutePosition
		canvasSize = hud.AbsoluteSize
	end
	local rects: { UiAudit.Rect } = {}
	local indexOf: { [Instance]: number } = {}
	local pending: { { btn: GuiButton, rect: UiAudit.Rect } } = {}
	for _, sg in pg:GetChildren() do
		if sg:IsA("ScreenGui") and sg.Enabled then
			for _, d in sg:GetDescendants() do
				if d:IsA("GuiButton") and shown(d, sg) then
					local size = d.AbsoluteSize
					local pos = d.AbsolutePosition
					local onScreen = size.X > 1
						and size.Y > 1
						and pos.X + size.X > 0
						and pos.Y + size.Y > 0
						and pos.X < viewport.X
						and pos.Y < viewport.Y + 80
					if onScreen then
						local rect: UiAudit.Rect = {
							name = pathOf(d, sg),
							-- Relative to the HUD canvas, so the centre band lines up.
							x = math.floor(pos.X - canvasPos.X),
							y = math.floor(pos.Y - canvasPos.Y),
							w = math.floor(size.X),
							h = math.floor(size.Y),
							parent = nil,
							role = if d.Name == "JumpButton"
								then "jump"
								elseif d.Name == "FireButton" then "shoot"
								else nil,
						}
						table.insert(rects, rect)
						indexOf[d] = #rects
						table.insert(pending, { btn = d, rect = rect })
					end
				end
			end
		end
	end
	-- Nested buttons (a button inside a button) are not overlaps.
	for _, item in pending do
		local node = item.btn.Parent
		while node and not node:IsA("ScreenGui") do
			local idx = indexOf[node]
			if idx then
				item.rect.parent = idx
				break
			end
			node = node.Parent
		end
	end
	local phase = phaseNow()
	local pause = hud and hud:FindFirstChild("PauseCard")
	local modal = phase == "lost"
		or phase == "clear"
		or (pause ~= nil and pause:IsA("GuiObject") and pause.Visible)
	local report = UiAudit.run(rects, canvasSize.X, canvasSize.Y, modal)
	print(
		string.format(
			"UI AUDIT START viewport=%dx%d canvas=%dx%d input=%s phase=%s",
			viewport.X,
			viewport.Y,
			canvasSize.X,
			canvasSize.Y,
			UserInputService.PreferredInput.Name,
			phase
		)
	)
	for _, r in rects do
		print(string.format("UI AUDIT BTN %s x=%d y=%d w=%d h=%d", r.name, r.x, r.y, r.w, r.h))
	end
	for _, o in report.overlaps do
		print(string.format("UI AUDIT OVERLAP %s | %s area=%d", o.a, o.b, o.area))
	end
	for _, r in report.small do
		print(string.format("UI AUDIT SMALL %s %dx%d", r.name, r.w, r.h))
	end
	for _, r in report.center do
		print("UI AUDIT CENTER " .. r.name)
	end
	-- Pular/Atirar exist on screen only on touch. On touch they must both be
	-- there during play; Game Over, Victory, Pause, building, an open menu
	-- or a fallen bear are reasons for them to be absent.
	local jsLine, jsOk = UiAudit.jumpShoot(report, {
		input = UserInputService.PreferredInput.Name,
		skip = touchSkip(hud, phase),
	})
	print("UI AUDIT " .. jsLine)
	-- Gamepad (E15-S8): an open menu must hold the selection.
	local padOk = true
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then
		print("UI AUDIT GAMEPAD_FOCUS n/a (" .. UserInputService.PreferredInput.Name .. ")")
	else
		local menu = if hud and hud:IsA("ScreenGui") then GamepadFocus.openMenu(hud) else nil
		local selected = GuiService.SelectedObject
		if not menu then
			print("UI AUDIT GAMEPAD_FOCUS n/a (sem menu aberto)")
		elseif selected and (selected == menu or selected:IsDescendantOf(menu)) then
			print("UI AUDIT GAMEPAD_FOCUS ok " .. pathOf(selected, hud :: Instance))
		else
			padOk = false
			print(
				string.format(
					"UI AUDIT GAMEPAD_FOCUS FAIL %s aberto, selecao em %s",
					menu.Name,
					if selected then selected:GetFullName() else "nada"
				)
			)
		end
	end
	-- Campaign widgets (labels too): every visible direct child of CampanhaHud
	-- plus SchoolHud.ItemBar. VoltarInicio belongs to the Fim de jogo card.
	local widgets: { UiAudit.Rect } = {}
	local function addWidget(obj: Instance, root: ScreenGui)
		if
			obj:IsA("GuiObject")
			and obj.Visible
			and obj.AbsoluteSize.X > 1
			and obj.AbsoluteSize.Y > 1
		then
			table.insert(widgets, {
				name = pathOf(obj, root),
				x = math.floor(obj.AbsolutePosition.X - canvasPos.X),
				y = math.floor(obj.AbsolutePosition.Y - canvasPos.Y),
				w = math.floor(obj.AbsoluteSize.X),
				h = math.floor(obj.AbsoluteSize.Y),
			})
		end
	end
	local camp = pg:FindFirstChild("CampanhaHud")
	if camp and camp:IsA("ScreenGui") and camp.Enabled then
		for _, child in camp:GetChildren() do
			if child.Name ~= "VoltarInicio" then
				addWidget(child, camp)
			end
		end
	end
	if hud and hud:IsA("ScreenGui") then
		local bar = hud:FindFirstChild("ItemBar")
		if bar then
			addWidget(bar, hud)
		end
	end
	local wr = UiAudit.widgets(widgets, rects, canvasSize.X, canvasSize.Y, modal)
	for _, wgt in widgets do
		print(
			string.format(
				"UI AUDIT LABEL %s x=%d y=%d w=%d h=%d",
				wgt.name,
				wgt.x,
				wgt.y,
				wgt.w,
				wgt.h
			)
		)
	end
	for _, c in wr.center do
		print("UI AUDIT LABEL_CENTER " .. c.name)
	end
	for _, o in wr.overlaps do
		print(string.format("UI AUDIT LABEL_OVERLAP %s | %s area=%d", o.a, o.b, o.area))
	end
	-- Cycle 4 finding 1: on short campaign screens the hold button and the
	-- prompt chip sit in the top objective slot, clear of the centre band
	-- and of every other control.
	local slotOk = true
	local campaign = camp ~= nil and camp:IsA("ScreenGui") and camp.Enabled
	if campaign and canvasSize.Y < 430 and hud then
		for _, name in { "HoldSkip", "PromptChip" } do
			local obj = hud:FindFirstChild(name)
			if obj and obj:IsA("GuiObject") and obj.Visible then
				local r: UiAudit.Rect = {
					name = "SchoolHud/" .. name,
					x = math.floor(obj.AbsolutePosition.X - canvasPos.X),
					y = math.floor(obj.AbsolutePosition.Y - canvasPos.Y),
					w = math.floor(obj.AbsoluteSize.X),
					h = math.floor(obj.AbsoluteSize.Y),
				}
				local why = UiAudit.clearOf(r, rects, canvasSize.X, canvasSize.Y)
				local topOk = r.y + r.h <= canvasSize.Y * 0.2
				if why == "" and topOk then
					print(string.format("PASS hold_top_slot_%s y=%d h=%d", name, r.y, r.h))
				else
					slotOk = false
					print(
						string.format(
							"FAIL hold_top_slot_%s: %s x=%d y=%d w=%d h=%d",
							name,
							if why ~= "" then why else "fora da faixa de cima",
							r.x,
							r.y,
							r.w,
							r.h
						)
					)
				end
			end
		end
	end
	-- Cycle 4 finding 5: campaign rail. Traversal shows Pausa only; on
	-- short screens every rail entry is compact (44..96 px wide, >= 44 tall).
	local railOk = true
	if campaign and hud and not modal then
		local stateNode = ReplicatedStorage:FindFirstChild(Names.State)
		local cs = stateNode and stateNode:GetAttribute("ChapterState")
		local open = hud:GetAttribute("OpenDrawer")
		local shownRail = {}
		for _, name in { "RailBuild", "RailShop", "RailRoles", "PauseButton" } do
			local b = hud:FindFirstChild(name)
			if b and b:IsA("GuiObject") and b.Visible then
				table.insert(shownRail, name)
				if canvasSize.Y < 430 then
					local bw, bh = b.AbsoluteSize.X, b.AbsoluteSize.Y
					if bw > 96 or bw < 44 or bh < 44 then
						railOk = false
						print(string.format("FAIL rail_compact_short %s %dx%d", name, bw, bh))
					end
				end
			end
		end
		if cs == "Traversal" and (open == nil or open == "") then
			if #shownRail == 1 and shownRail[1] == "PauseButton" then
				print("PASS rail_traversal_only_pause")
			else
				railOk = false
				print("FAIL rail_traversal_only_pause: " .. table.concat(shownRail, ","))
			end
		end
		if railOk and canvasSize.Y < 430 then
			print("PASS rail_compact_short n=" .. #shownRail)
		end
	end
	-- Cycle 4 finding 6: campaign HUD scale on TV / gamepad / big desktop.
	local scaleOk = true
	if campaign and hud and hud:IsA("ScreenGui") then
		local sc = Slots.scale(hud)
		local tenFoot = GuiService:IsTenFootInterface()
		local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		local life = hud:FindFirstChild("LifeBar")
		local lifeH = if life and life:IsA("GuiObject") then life.AbsoluteSize.Y else 0
		local tag = if tenFoot or pad then "hud_scale_tenfoot" else "hud_scale_desktop"
		if (tenFoot or pad) and canvasSize.Y >= 900 then
			scaleOk = sc.k >= 1.4 and lifeH >= 34 * 1.35
		elseif canvasSize.X >= 1600 and canvasSize.Y >= 900 then
			scaleOk = sc.k >= 1.15 and lifeH >= 34 * 1.15
		else
			tag = "hud_scale"
			scaleOk = sc.k == 1
		end
		print(
			string.format(
				"%s %s k=%.2f pad=%d,%d vida_h=%d canvas=%dx%d",
				if scaleOk then "PASS" else "FAIL",
				tag,
				sc.k,
				sc.padX,
				sc.padY,
				lifeH,
				canvasSize.X,
				canvasSize.Y
			)
		)
	end
	-- Cycle 4 finding 10: no build preview piece (the red PlaceStain disc)
	-- lies around in the campaign while not building.
	if campaign and not BuildClient.isBuilding() then
		local stray = {}
		for _, name in { "PlaceStain", "PlaceRing", "BuildGhost", "HintArrow" } do
			if Workspace:FindFirstChild(name) then
				table.insert(stray, name)
			end
		end
		print(
			if #stray == 0
				then "PASS no_stray_build_marker"
				else "FAIL no_stray_build_marker: " .. table.concat(stray, ",")
		)
	end
	-- Cycle 4 finding 4: no visible label may wrap inside a word. Wrapped
	-- labels are measured at their size (scaled ones at their minimum).
	local breaks = 0
	for _, root in { hud, camp } do
		if root and root:IsA("ScreenGui") and root.Enabled then
			for _, d in root:GetDescendants() do
				if
					(d:IsA("TextLabel") or d:IsA("TextButton"))
					and d.TextWrapped
					and d.Text ~= ""
					and shown(d, root)
					and d.AbsoluteSize.X > 4
				then
					local size = d.TextSize
					if d.TextScaled then
						local cap = d:FindFirstChildOfClass("UITextSizeConstraint")
						size = if cap then cap.MinTextSize else 8
					end
					local w = LabelFit.inner(d)
					local word = TextFit.brokenWord(d.Text, size, LabelFit.measure(d.Font), w)
					if word then
						breaks += 1
						print(
							string.format(
								"UI AUDIT WORD_BREAK %s '%s' size=%d largura=%d",
								pathOf(d, root),
								word,
								size,
								w
							)
						)
					end
				end
			end
		end
	end
	print(
		string.format(
			"%s label_word_break count=%d",
			if breaks == 0 then "PASS" else "FAIL",
			breaks
		)
	)
	local pass = report.pass
		and breaks == 0
		and railOk
		and scaleOk
		and jsOk
		and padOk
		and slotOk
		and #wr.center == 0
		and #wr.overlaps == 0
	print(
		string.format(
			"UI AUDIT RESULT %s buttons=%d overlaps=%d small=%d center=%d labels=%d label_center=%d label_overlap=%d",
			if pass then "pass" else "fail",
			report.count,
			#report.overlaps,
			#report.small,
			#report.center,
			#widgets,
			#wr.center,
			#wr.overlaps
		)
	)
	return report
end

function UiAuditClient.start()
	if not RunService:IsStudio() then
		return
	end
	local lastRun = 0
	local queued = false
	local function schedule()
		if not enabled() or queued then
			return
		end
		queued = true
		local wait = math.max(1, 2 - (os.clock() - lastRun))
		task.delay(wait, function()
			queued = false
			lastRun = os.clock()
			UiAuditClient.run()
		end)
	end
	task.delay(8, schedule)
	local cam = Workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(schedule)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(schedule)
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild(Names.State, 60)
		if state then
			state:GetAttributeChangedSignal("Phase"):Connect(schedule)
			state:GetAttributeChangedSignal("ChapterState"):Connect(schedule)
		end
	end)
	Workspace:GetAttributeChangedSignal("PlaytestAuto"):Connect(schedule)
	-- Menus opening or closing change what is on screen (and the gamepad focus).
	task.spawn(function()
		local pg = player:WaitForChild("PlayerGui")
		local hud = pg:WaitForChild("SchoolHud", 30)
		if not hud then
			return
		end
		for _, name in
			{ "EdgeDrawer", "ShopDrawer", "PauseCard", "ItemBar", "HoldSkip", "PromptChip" }
		do
			local menu = hud:FindFirstChild(name)
			if menu and menu:IsA("GuiObject") then
				menu:GetPropertyChangedSignal("Visible"):Connect(schedule)
			end
		end
	end)
end

return UiAuditClient
