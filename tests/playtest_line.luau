--!strict
-- Cycle 5 item 2: every harness PASS/FAIL line is recognised.
local PL = require("../src/shared/Campaign/PlaytestLine")
local passed, failed = 0, 0
local function check(name: string, ok: boolean)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name)
	end
end
check("pass", PL.classify("PASS bear_costume_Teo pecas=9") == "pass")
check("fail", PL.classify("FAIL bear_costume_Teo: pecas 0 de 8") == "fail")
check("audit result pass", PL.classify("UI AUDIT RESULT pass buttons=4 overlaps=0") == "pass")
check("audit result fail", PL.classify("UI AUDIT RESULT fail buttons=4 overlaps=1") == "fail")
check("audit jump fail", PL.classify("UI AUDIT JUMP_SHOOT FAIL sem Atirar") == "fail")
check("audit focus fail", PL.classify("UI AUDIT GAMEPAD_FOCUS FAIL gaveta aberta") == "fail")
check("audit n/a", PL.classify("UI AUDIT JUMP_SHOOT n/a (KeyboardAndMouse)") == nil)
check("audit ok", PL.classify("UI AUDIT GAMEPAD_FOCUS ok a/b") == nil)
check("item bar skip", PL.classify("ITEM BAR skip drawer") == nil)
check("lowercase", PL.classify("pass x") == nil)
check("non string", PL.classify(5) == nil)
check("passed word inside", PL.classify("[Queda] PASS x") == nil)
check("name", PL.name("FAIL bear_costume_Teo: pecas 0 de 8") == "bear_costume_Teo")
check("name pass", PL.name("PASS drive_x") == "drive_x")
-- Wiring: server counts other lines, client relays its own.
local fs = require("@lune/fs")
local srv = fs.readFile("src/server/Campaign/Playtest.luau")
check("server log hook", string.find(srv, "MessageOut", 1, true) ~= nil)
check("server outros", string.find(srv, "outros PASS=%d FAIL=%d", 1, true) ~= nil)
check("server studio gate", string.find(srv, "IsStudio", 1, true) ~= nil)
local cli = fs.readFile("src/client/Campaign/PlaytestRelay.luau")
check(
	"client relay",
	string.find(cli, "MessageOut", 1, true) ~= nil
		and string.find(cli, "FireServer", 1, true) ~= nil
)
check("client studio gate", string.find(cli, "IsStudio", 1, true) ~= nil)
local bear = fs.readFile("src/server/Campaign/BearService.luau")
check("bear check via Playtest", string.find(bear, "Playtest.check(", 1, true) ~= nil)
if failed > 0 then
	print(string.format("playtest_line: %d failed, %d passed", failed, passed))
	error("playtest_line checks failed")
end
print(string.format("playtest_line checks passed (%d)", passed))
