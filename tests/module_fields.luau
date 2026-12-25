--!strict
-- Every `X.field` read in src for a shared module X (required through
-- Shared / CampaignShared) must exist on the module table right after
-- require, before any function runs. Catches typos and fields defined in the
-- wrong scope (cycle 6 hotfix: CameraRule.Behind lived inside fade()), which
-- selene and the other Lune tests miss.
local fs = require("@lune/fs")

local passed, failed, skipped = 0, 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end

-- Shared modules by name -> repo path without extension.
local shared: { [string]: { string } } = {}
local function scanShared(dir: string)
	for _, entry in fs.readDir(dir) do
		local path = dir .. "/" .. entry
		if fs.isDir(path) then
			scanShared(path)
		else
			local name = string.match(entry, "^(.-)%.luau$")
			if name and name ~= "init" then
				shared[name] = shared[name] or {}
				table.insert(shared[name], (string.gsub(path, "%.luau$", "")))
			end
		end
	end
end
scanShared("src/shared")

-- Strip comments and string literals so `X.y` inside them is not counted.
local function code(text: string): string
	text = string.gsub(text, "%-%-%[(=*)%[.-%]%1%]", "")
	text = string.gsub(text, "%-%-[^\n]*", "")
	text = string.gsub(text, '"[^"\n]*"', '""')
	text = string.gsub(text, "'[^'\n]*'", "''")
	return text
end

local loaded: { [string]: any } = {}
local failedLoad: { [string]: boolean } = {}
local function load(path: string): any
	if loaded[path] ~= nil or failedLoad[path] then
		return loaded[path]
	end
	-- Modules that touch Roblox globals cannot load in Lune: checked
	-- statically below instead.
	local src = code(fs.readFile(path .. ".luau"))
	for _, g in
		{ "script", "game", "Color3", "Vector3", "CFrame", "Enum", "UDim", "UDim2", "Instance" }
	do
		if string.find(src, "%f[%w_]" .. g .. "%f[^%w_]") then
			failedLoad[path] = true
			return nil
		end
	end
	local ok, m = pcall(require, "../" .. path)
	if ok and type(m) == "table" then
		loaded[path] = m
	else
		failedLoad[path] = true
	end
	return loaded[path]
end

local function srcFiles(dir: string, out: { string })
	for _, entry in fs.readDir(dir) do
		local path = dir .. "/" .. entry
		if fs.isDir(path) then
			srcFiles(path, out)
		elseif string.match(entry, "%.luau$") then
			table.insert(out, path)
		end
	end
	return out
end

local seen = 0
for _, file in srcFiles("src", {}) do
	local raw = fs.readFile(file)
	-- alias -> module path, from `local Alias = require(...)` spanning up to
	-- the closing paren of the require call.
	local aliases: { [string]: string } = {}
	for alias, call in string.gmatch(raw, "local%s+([%a_][%w_]*)%s*=%s*require(%b())") do
		if string.find(call, "Shared", 1, true) then
			local names = {}
			for s in string.gmatch(call, '"([%w_]+)"') do
				table.insert(names, s)
			end
			local name = names[#names]
			local folder = names[#names - 1]
			local candidates = name and shared[name]
			if candidates then
				local pick = candidates[1]
				for _, c in candidates do
					if folder and string.find(c, "/" .. folder .. "/", 1, true) then
						pick = c
					end
				end
				aliases[alias] = pick
			end
		end
	end
	local body = code(raw)
	for alias, path in aliases do
		local m = load(path)
		if m == nil then
			skipped += 1
		end
		local src = code(fs.readFile(path .. ".luau"))
		local done: { [string]: boolean } = {}
		for _, field in string.gmatch(body, "([^%w_%.:])" .. alias .. "%.([%a_][%w_]*)") do
			if not done[field] then
				done[field] = true
				seen += 1
				local isType = string.find(src, "export%s+type%s+" .. field .. "[%s<=]") ~= nil
				local ok
				if m ~= nil then
					ok = m[field] ~= nil or isType
				else
					-- Static: the module defines the field somewhere (`X.f =`,
					-- `function X.f`, or `f =` in a table constructor).
					ok = isType
						or string.find(src, "%f[%w_]" .. field .. "%s*=[^=]") ~= nil
						or string.find(src, "function%s+[%w_]+%." .. field .. "%f[^%w_]") ~= nil
				end
				check(file .. ": " .. alias .. "." .. field, ok)
			end
		end
	end
end

-- Regression: the B6/B15 fields exist without calling fade() first.
local CameraRule = require("../src/shared/Campaign/CameraRule")
check("CameraRule.Behind at load", type(CameraRule.Behind) == "number")
check("CameraRule.segmentHits at load", type(CameraRule.segmentHits) == "function")

check("fields seen", seen > 100)
print(
	string.format(
		"module_fields: %d passed, %d failed (%d fields, %d aliases checked statically)",
		passed,
		failed,
		seen,
		skipped
	)
)
if failed > 0 then
	error("module_fields failed")
end
