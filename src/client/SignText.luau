--!strict
--[[
	Signs and prompts that were written "português / English" show one language,
	the whole word, in the player's locale. Tool names in the hotbar follow too.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ProximityPromptService = game:GetService("ProximityPromptService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local i18n = require(Shared:WaitForChild("i18n"))
local DefenseHud = require(script.Parent.DefenseHud)

local SignText = {}

local function oneLanguage(text: string, locale: string): string
	local slash = string.find(text, " / ", 1, true)
	if not slash then
		return text
	end
	local pt = string.sub(text, 1, slash - 1)
	local en = string.sub(text, slash + 3)
	return if locale == "en" then en else pt
end

local function paintLabel(label: TextLabel, locale: string)
	local both = label:GetAttribute("Both")
	if typeof(both) ~= "string" then
		local marks = 0
		if string.find(label.Text, " / ", 1, true) then
			local _n
			_n, marks = string.gsub(label.Text, " / ", "")
		end
		if marks == 1 then
			label:SetAttribute("Both", label.Text)
			both = label.Text
		else
			return
		end
	end
	if typeof(both) ~= "string" then
		return
	end
	local text = oneLanguage(both, locale)
	label.Text = text
	label.AutoLocalize = false
	label.TextScaled = false
	local multiline = string.find(text, "\n", 1, true) ~= nil
	label.TextWrapped = multiline
	label.TextSize = if multiline then 14 elseif #text > 22 then 16 else 20
	local gui = label.Parent
	if gui and gui:IsA("BillboardGui") and not multiline then
		gui.Size = UDim2.fromOffset(math.clamp(#text * 12 + 36, 140, 340), 48)
	end
	if not label:FindFirstChildOfClass("UIPadding") then
		local inset = Instance.new("UIPadding")
		inset.PaddingLeft = UDim.new(0, 8)
		inset.PaddingRight = UDim.new(0, 8)
		inset.Parent = label
	end
end

local function paintTree(locale: string)
	for _, inst in Workspace:GetDescendants() do
		if inst:IsA("TextLabel") then
			paintLabel(inst, locale)
		end
	end
end

local function renameTools(locale: string)
	local player = Players.LocalPlayer
	local function scan(container: Instance?)
		if not container then
			return
		end
		for _, child in container:GetChildren() do
			if child:IsA("Tool") then
				local id = child:GetAttribute("WeaponId")
				if typeof(id) ~= "string" or id == "" then
					id = child:GetAttribute("BothName")
				end
				if typeof(id) ~= "string" or id == "" then
					if child:GetAttribute("BothName") == nil then
						child:SetAttribute("BothName", child.Name)
					end
					id = child:GetAttribute("BothName")
				end
				if typeof(id) == "string" then
					local named = i18n.t(id, locale)
					if named ~= id then
						child.Name = named
						child.ToolTip = named
					end
				end
			end
		end
	end
	scan(player:FindFirstChild("Backpack"))
	scan(player.Character)
end

function SignText.start()
	local function paint()
		local locale = DefenseHud.locale()
		paintTree(locale)
		renameTools(locale)
	end
	paint()
	Workspace.DescendantAdded:Connect(function(inst)
		if inst:IsA("TextLabel") then
			task.defer(function()
				if inst.Parent then
					paintLabel(inst, DefenseHud.locale())
				end
			end)
		elseif inst:IsA("Tool") then
			task.defer(function()
				renameTools(DefenseHud.locale())
			end)
		end
	end)
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("Locale"):Connect(paint)
	player.CharacterAdded:Connect(function()
		task.defer(paint)
	end)
	ProximityPromptService.PromptShown:Connect(function(prompt)
		local locale = DefenseHud.locale()
		for _, field in { "ActionText", "ObjectText" } do
			local current = prompt[field]
			local saved = prompt:GetAttribute("Saved" .. field)
			if
				typeof(saved) ~= "string"
				and typeof(current) == "string"
				and string.find(current, " / ", 1, true)
			then
				prompt:SetAttribute("Saved" .. field, current)
				saved = current
			end
			if typeof(saved) == "string" then
				prompt[field] = oneLanguage(saved, locale)
			end
		end
	end)
end

return SignText
