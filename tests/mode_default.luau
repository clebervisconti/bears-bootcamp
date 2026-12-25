--!strict
-- E14-S2: the committed default is "campanha"; only Studio's GameMode attribute overrides it.
local fs = require("@lune/fs")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
local function has(path: string, needle: string): boolean
	return string.find(fs.readFile(path), needle, 1, true) ~= nil
end

local config = "src/shared/Config.luau"
local mode = "src/shared/Campaign/Mode.luau"
check("default is campanha", has(config, 'Mode = "campanha" :: GameMode,'))
check("defesa still a mode", has(config, 'export type GameMode = "defesa" | "campanha"'))
check("starts from the default", has(mode, "local mode: GameMode = Config.Mode"))
check("override only in Studio", has(mode, "if RunService:IsStudio() then"))
check("override reads GameMode", has(mode, "Workspace:GetAttribute(Names.Studio.GameMode)"))
check(
	"override takes both modes",
	has(mode, 'if override == "defesa" or override == "campanha" then')
)

if failed > 0 then
	print(string.format("mode_default: %d failed, %d passed", failed, passed))
	error("mode_default checks failed")
end
print(string.format("mode_default: %d passed", passed))
