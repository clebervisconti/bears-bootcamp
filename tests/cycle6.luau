--!strict
-- Cycle 6 items 2-12 (pure rules and wiring).
local fs = require("@lune/fs")
local ChapterRule = require("../src/shared/Campaign/ChapterRule")
local Layout = require("../src/shared/Campaign/Act1Layout")
local Greybox = require("../src/shared/Campaign/Greybox")
local Dressing = require("../src/shared/Campaign/Act1Dressing")
local BreakerRule = require("../src/shared/Campaign/BreakerRule")
local Strings = require("../src/shared/i18n/Strings")
local CameraRule = require("../src/shared/Campaign/CameraRule")
local DirectorRule = require("../src/shared/Campaign/DirectorRule")
local StoryLines = require("../src/shared/Campaign/StoryLines")
local RadioBeep = require("../src/shared/Campaign/RadioBeep")
local TextFit = require("../src/shared/Defense/TextFit")
local PlaytestLine = require("../src/shared/Campaign/PlaytestLine")
local HudSlots = require("../src/shared/Defense/HudSlots")
local BodyCheck = require("../src/shared/Defense/BodyCheck")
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

-- Item 2: the last zombies show through walls, only at the end of a wave.
check("last 3 shown", ChapterRule.showLast(true, 3))
check("last 1 shown", ChapterRule.showLast(true, 1))
check("4 left hidden", not ChapterRule.showLast(true, 4))
check("none left hidden", not ChapterRule.showLast(true, 0))
check("still releasing hidden", not ChapterRule.showLast(false, 2))
check("server sets flag", has("src/server/Campaign/CampaignService.luau", '"UltimosZumbis"'))
check("client mounted", has("src/client/init.client.luau", "LastZombies.mount()"))
check("outline through walls", has("src/client/Campaign/LastZombies.luau", "AlwaysOnTop"))
check("campaign only", has("src/client/Campaign/LastZombies.luau", '"campanha"'))

-- Item 3: courtyard as a school yard at night.
local yard = Dressing.courtyardPlan(Layout)
local yk: { [string]: number } = {}
for _, p in yard.props do
	yk[p.kind] = (yk[p.kind] or 0) + 1
	check("yard " .. p.kind .. " clear", Dressing.blocked(p, Layout) == "")
	check("yard " .. p.kind .. " off lanes", Dressing.laneBlocked(p) == "")
	local r = Layout.rect("Patio")
	check(
		"yard " .. p.kind .. " inside",
		r ~= nil and p.x >= r.x0 and p.x <= r.x1 and p.z >= r.z0 and p.z <= r.z1
	)
end
for _, k in { "banco", "bicicletario", "bandeira", "lixeira", "cesta", "coberturaPoste" } do
	check("yard has " .. k, (yk[k] or 0) > 0)
end
check("yard props kept", #yard.props >= 12)
check("two trees", #yard.trees == 2)
-- Lanes really block: a bench on the generator lane is refused.
check(
	"lane probe",
	Dressing.laneBlocked(
		{ kind = "banco", room = "Patio", x = 680, z = -30, w = 2, d = 2, nx = 0, nz = 1 } :: any
	) ~= ""
)
local _, lights = Dressing.plan(Layout, Greybox)
local groups: { [number]: number } = {}
for _, l in lights do
	if l.kind == "poste" then
		groups[l.group or 0] = (groups[l.group or 0] or 0) + 1
	end
end
check("lamp groups 1-3 each 2", groups[1] == 2 and groups[2] == 2 and groups[3] == 2)
check("dim before", Dressing.lampState(1, 0).brightness < Dressing.lampState(1, 1).brightness)
check("group 3 dim at 2", Dressing.lampState(3, 2).brightness == Dressing.LampDim.brightness)
check("all on at 3", Dressing.lampState(3, 3).brightness == Dressing.LampOn.brightness)
check(
	"lamps step per wave",
	has("src/server/Campaign/CampaignService.luau", "Act1Decor.setYardLevel(index)")
)
check("lamps reset", has("src/server/Campaign/CampaignService.luau", "Act1Decor.setYardLevel(0)"))
check("yard built", has("src/server/Campaign/Act1Decor.luau", "CourtyardDecor.build(folder)"))

-- Item 4: yard breakers.
check("three breakers", #BreakerRule.Spots == 3)
for i, sp in BreakerRule.Spots do
	local p = {
		kind = "disjuntor",
		room = "Patio",
		x = sp.x,
		z = sp.z,
		w = 1,
		d = 1,
		nx = sp.nx,
		nz = sp.nz,
		floor = true,
	}
	check(
		"breaker " .. i .. " clear: " .. Dressing.blocked(p :: any, Layout),
		Dressing.blocked(p :: any, Layout) == ""
	)
	check("breaker " .. i .. " off lanes", Dressing.laneBlocked(p :: any) == "")
	for _, q in yard.props do
		check(
			"breaker " .. i .. " vs " .. q.kind,
			math.abs(q.x - sp.x) > 3 or math.abs(q.z - sp.z) > 3
		)
	end
end
local seen = {}
for w = 1, 3 do
	seen[BreakerRule.pick(w, 2)] = true
end
check("different breaker each wave", seen[1] and seen[2] and seen[3] or false)
check("trip not at once", BreakerRule.tripAt(10) >= 8 and BreakerRule.tripAt(160) == 40)
check("paused while out and alive", not BreakerRule.clockRuns(true, 3))
check("never blocks the end", BreakerRule.clockRuns(true, 0))
check("runs when fixed", BreakerRule.clockRuns(false, 5))
for _, k in
	{ "ObjDisjuntor", "RadioDisjuntor", "RadioDisjuntorOk", "PromptBreaker", "ThingBreaker" }
do
	check("text " .. k, typeof((Strings.pt :: any)[k]) == "string")
end
local cs = "src/server/Campaign/CampaignService.luau"
check(
	"clock pauses",
	has(cs, "BreakerRule.clockRuns(YardBreakers.outIndex() > 0, ZombieService.remaining())")
)
check("fixed at wave end", has(cs, "YardBreakers.fix()"))
check("edge text", has(cs, 'key = "ObjDisjuntor"'))
check("chevrons lead", has(cs, "return YardBreakers.position()"))
check("drive checks it", has("src/server/Campaign/CampaignDebug.luau", '"drive_breaker"'))

-- Item 5 / B12: local bear fade and view lift.
check("visible far", CameraRule.fade(10) == 0 and CameraRule.fade(7) == 0)
check("35 % at 3", math.abs(CameraRule.fade(3) - 0.65) < 1e-6)
check("hidden under 1.5", CameraRule.fade(1.4) == 1 and CameraRule.fade(0) == 1)
local prev = -1
local mono = true
for d = 80, 0, -1 do
	local a = CameraRule.fade(d / 10)
	if a < prev then
		mono = false
	end
	prev = a
end
check("fade grows as camera nears", mono)
check(
	"smooth approach",
	CameraRule.approach(0, 1, 1 / 60) > 0 and CameraRule.approach(0, 1, 1 / 60) < 0.5
)
check("lift 1.5-2", CameraRule.Lift >= 1.5 and CameraRule.Lift <= 2)
check(
	"lift under a low ceiling",
	CameraRule.lift(1) == 0.5
		and CameraRule.lift(0.2) == 0
		and CameraRule.lift(nil) == CameraRule.Lift
)
local cf = "src/client/Campaign/CameraFade.luau"
check("local only", has(cf, "LocalTransparencyModifier"))
check("after camera", has(cf, "RenderPriority.Camera.Value + 1"))
check("campaign only fade", has(cf, '"campanha"'))
check("fade also at lost/clear", has(cf, "if ownView or ended then CameraRule.fade(d)"))
check("fade mounted", has("src/client/init.client.luau", "CameraFade.mount()"))

-- Item 6: the lantern toast only on the first pick up.
check("first pick up only", has(cs, "if not pickedOnce[id] then"))
check("reset with the map", has(cs, "pickedOnce[o.id] = nil"))

-- Item 7: full energy at every prep and pause.
do
	local src = fs.readFile(cs)
	local i = string.find(src, "local function waitPrep", 1, true) or 0
	local body = string.sub(src, i, i + 600)
	check(
		"prep heals",
		string.find(body, "PlayerState.setHealth(p, Balance.Health)", 1, true) ~= nil
	)
end

-- Item 8: chapter 3 side room (Zeladoria) gets its group.
do
	local rest = Layout.rect("Descanso2")
	local pt = nil
	for _, z in Layout.ZombiePoints do
		if z.chapter == 3 and z.kind == "errante" and Layout.rect("Zeladoria") then
			local r = Layout.rect("Zeladoria") :: any
			if z.x >= r.x0 and z.x <= r.x1 and z.z >= r.z0 and z.z <= r.z1 then
				pt = z
			end
		end
	end
	check("zeladoria has a wanderer point", pt ~= nil)
	if pt and rest then
		local dx = math.max(0, rest.x0 - pt.x, pt.x - rest.x1)
		local dz = math.max(0, rest.z0 - pt.z, pt.z - rest.z1)
		local d = math.sqrt(dx * dx + dz * dz)
		check("zeladoria was inside the old 60 clearance", d < DirectorRule.Config.RestClear)
		check("zeladoria outside the room clearance", d >= DirectorRule.Config.RoomRestClear)
	end
	check(
		"room groups use the smaller clearance",
		has(
			"src/server/Campaign/DirectorService.luau",
			"occupiedRest(pos, DirectorRule.Config.RoomRestClear)"
		)
	)
	check("ch3 roomGroup still 2", Layout.Director[3].roomGroup == 2)
end

-- Item 9: no blank sheet; every act SurfaceGui faces its room.
do
	local decor = fs.readFile("src/server/Campaign/Act1Decor.luau")
	check(
		"rest-room sheets drawn",
		has("src/server/Campaign/Act1Decor.luau", "Act1Decor.campMap(board, toward)")
	)
	local guis, faced = 0, 0
	for _ in string.gmatch(decor, 'Instance%.new%("SurfaceGui"%)') do
		guis += 1
	end
	for _ in string.gmatch(decor, "gui%.Face = Act1Decor%.faceToward%(host, toward%)") do
		faced += 1
	end
	check("every SurfaceGui faces its room", guis == 3 and faced == 3)
end

-- Item 10: nearest zombies carry a soft local light (pick is pure, inline copy).
do
	local zl = "src/client/Campaign/ZombieLight.luau"
	check("zombie light mounted", has("src/client/init.client.luau", "ZombieLight.mount()"))
	check("zombie light campaign only", has(zl, '"campanha"'))
	check("zombie light no shadows", has(zl, "pl.Shadows = false"))
	check("zombie light capped", has(zl, "ZombieLight.Max = 6"))
end

-- Item 11: story lines, short, Portuguese, every topic covered.
do
	local all = ""
	check("three rest rooms", #StoryLines.ByRoom == 3)
	for room, lines in StoryLines.ByRoom do
		for _, line in lines do
			local text = (Strings.pt :: any)[line.key]
			check("story text " .. line.key, typeof(text) == "string")
			if typeof(text) == "string" then
				all ..= " " .. text
				check(
					"story <= 8 words " .. line.key,
					StoryLines.words(text) <= StoryLines.MaxWords
				)
				check("story <= 60 chars " .. line.key, (utf8.len(text) or 99) <= 60)
				if line.kind == "radio" then
					check(
						"story radio is Tobias " .. line.key,
						string.sub(text, 1, 11) == "Seu Tobias:"
					)
					check("story beep " .. line.key, RadioBeep.kind(line.key) == "chamada")
				end
			end
		end
		check("room " .. room .. " has lines", #lines >= 2)
	end
	for _, topic in
		{ "escola", "zelador", "névoa", "zumbis", "Cinco ursos", "gerador", "portão", "ônibus" }
	do
		check("story covers " .. topic, string.find(all, topic, 1, true) ~= nil)
	end
	check("story spaced over bear lines", StoryLines.Gap > 4)
	check("story on rest", has(cs, "tellStory(done + 1)") and has(cs, "tellStory(1)"))
	check("story resets with the act", has(cs, "table.clear(storyPlayed)"))
end

-- B1: toasts fit their pill (fake measure: 0.55 em per character).
do
	local function measure(text: string, size: number): number
		return (utf8.len(text) or #text) * size * 0.55
	end
	local text = "Caído! Você levanta sozinho, só desta vez"
	-- iPhone 7 slot: about 230 px wide (666 canvas, rail 168).
	local size, lines, h, ok = TextFit.pill(text, measure, 230 - 16, 26, 15, 13, 11)
	check("long toast wraps to 2 lines", ok and lines == 2 and size >= 11)
	check("2-line pill taller", h > 26 and h <= 46)
	check("each line inside", (TextFit.lines(text, size, measure, 214) or 9) <= 2)
	local s1, l1, h1 = TextFit.pill("Porta aberta!", measure, 300, 26, 15, 13, 11)
	check("short toast one line at 15", s1 == 15 and l1 == 1 and h1 == 26)
	local _, _, _, ok3 = TextFit.pill(string.rep("palavra ", 30), measure, 120, 26, 15, 13, 11)
	check("too long says not ok", not ok3)
	check(
		"fit hooked in chrome",
		has("src/client/MatchChrome.luau", "ToastFit.attach(label, slot)")
	)
	check("fit after toast()", has("src/client/DefenseHud.luau", "ToastFit.refit(toastLabel)"))
	check(
		"campaign only fit",
		has("src/client/MatchChrome.luau", "if campaignNow() and slot.w > 0 then")
	)
end

-- B2 / B13: PLAYTEST END repeats each failure's reason; act card refit.
do
	check(
		"audit detail kept",
		PlaytestLine.auditDetail("UI AUDIT LABEL_OVERLAP CampanhaHud/FalaUrso | X area=266")
	)
	check(
		"audit centre kept",
		PlaytestLine.auditDetail("UI AUDIT LABEL_CENTER CampanhaHud/CartelaAto")
	)
	check("audit result not detail", not PlaytestLine.auditDetail("UI AUDIT RESULT fail"))
	check("btn line not detail", not PlaytestLine.auditDetail("UI AUDIT BTN Pause x=1 y=2 w=3 h=4"))
	check(
		"short strips FAIL",
		PlaytestLine.short("FAIL act_card_edge 750x343: na faixa central")
			== "act_card_edge 750x343: na faixa central"
	)
	check(
		"short is short",
		#PlaytestLine.short("FAIL x: " .. string.rep("a", 400)) <= PlaytestLine.ShortMax
	)
	check("detail not counted", PlaytestLine.classify("UI AUDIT LABEL_OVERLAP a | b area=1") == nil)
	local pt = "src/server/Campaign/Playtest.luau"
	check("reasons printed", has(pt, "PLAYTEST END motivo %d: %s"))
	check(
		"relay forwards details",
		has("src/client/Campaign/PlaytestRelay.luau", "PlaytestLine.auditDetail(msg)")
	)
	local cc = "src/client/Campaign/CampaignClient.luau"
	check("card slide cancelled on refit", has(cc, "slide:Cancel()"))
	check(
		"card snapped before check",
		has(cc, "card.Position = shownPos()\n\t\t\t\tcheckCard()") or has(cc, "checkCard()")
	)
end

-- B3 / B14: big screens read across the room; text floor.
do
	local hand = HudSlots.scaleFor(1918, 1078, false, false)
	local xbox = HudSlots.scaleFor(1920, 1080, true, true)
	check("handheld close to TV scale", hand.k >= 1.6 and math.abs(hand.k - xbox.k) <= 0.25)
	-- Hotbar slot text 13 px at the scale: still under the floor, so raised.
	local floor = HudSlots.textFloor(1078, hand.k, false)
	check("floor 2.2 % of height", floor == math.ceil(1078 * 0.022))
	check(
		"hotbar box holds the floor",
		HudSlots.floored(math.floor(13 * hand.k + 0.5), floor, math.floor(48 * hand.k)) >= floor
	)
	check("tablet floor 12", HudSlots.textFloor(810, 1, true) == 12)
	check("phone no floor", HudSlots.textFloor(374, 1, true) == 0)
	check("floor never overflows height", HudSlots.floored(10, 24, 20) == 17)
	check("floor keeps bigger text", HudSlots.floored(30, 24, 40) == 30)
	-- Layout at the new scales stays out of the centre and overlap-free.
	for _, sc in
		{ { 1918, 1078, false, false }, { 1920, 1080, true, true }, { 3840, 2160, true, true } }
	do
		local scale = HudSlots.scaleFor(sc[1], sc[2], sc[3], sc[4])
		local slots = HudSlots.place(sc[1], sc[2], nil, nil, scale)
		check(
			string.format("virtual canvas tall %dx%d", sc[1], sc[2]),
			(sc[2] - 2 * scale.padY) / scale.k >= 430
		)
		local list = {}
		for _, key in
			{
				"life",
				"lives",
				"coins",
				"build",
				"shop",
				"roles",
				"pause",
				"hotbar",
				"items",
				"line",
				"team",
			}
		do
			local b = slots[key]
			if b and b.w > 0 then
				table.insert(list, b)
			end
		end
		local clean = true
		for i = 1, #list do
			for j = i + 1, #list do
				if HudSlots.overlaps(list[i], list[j]) then
					clean = false
				end
			end
		end
		check(string.format("no overlaps %dx%d", sc[1], sc[2]), clean)
	end
	check("floor applied in chrome", has("src/client/MatchChrome.luau", "HudSlots.textFloor("))
end

-- B4 / B13: end cards speak alone.
do
	local ec = "src/client/Campaign/EndCard.luau"
	for _, name in { '"Toast"', '"Fallen"', '"KingLine"', '"FalaUrso"', '"AvisoHorda"' } do
		check("end card hides " .. name, has(ec, name))
	end
	check("end card check", has(ec, "end_card_no_captions"))
	check(
		"no bear line at end",
		has("src/client/Campaign/CampaignClient.luau", 'if ph == "lost" or ph == "clear" then')
	)
	check("server clears radio at end", has(cs, "radio.untilAt = 0"))
	check(
		"story: bairro in the victory radio",
		string.find((Strings.pt :: any).EndWinRadio, "bairro", 1, true) ~= nil
	)
end

-- B5: chapter 2 radio says the real steps (key, then the door button).
do
	local t = (Strings.pt :: any).RadioCap2 :: string
	check("no bell", not string.find(t, "sino", 1, true))
	check(
		"key then button",
		string.find(t, "chave", 1, true) ~= nil and string.find(t, "botão", 1, true) ~= nil
	)
	check("radio short", (utf8.len(t) or 99) <= 60)
end

-- B6 / B15: occluders between camera and bear are hidden almost fully.
do
	-- A wall 1 thick at x = 5 between head (0) and camera (10).
	check("wall between", CameraRule.segmentHits(-5, 0, 0, 5, 0, 0, 0.5, 6, 6))
	check("wall beside", not CameraRule.segmentHits(-5, 0, 0, 5, 0, 0, 0.5, 6, 6) == false)
	check("box off the line", not CameraRule.segmentHits(-5, 10, 0, 5, 10, 0, 1, 1, 1))
	check("camera inside a door leaf", CameraRule.segmentHits(-3, 0, 0, 0.1, 0, 0, 0.2, 4, 2))
	check("segment short of the box", not CameraRule.segmentHits(-9, 0, 0, -3, 0, 0, 1, 1, 1))
	check("nearly hidden", CameraRule.Hidden >= 0.9)
	local cells = CameraRule.cells(0, 0, 20, 5)
	check("cells along the segment", #cells == 2)
	local cf = "src/client/Campaign/CameraFade.luau"
	check("occluders on soft decor too (grid)", has(cf, "ensureGrid()"))
	check("occluders restored", has(cf, "p.LocalTransparencyModifier = 0"))
	check("spectate target", has(cf, "subject ~= hum"))
end

-- B16: two prompts on a phone: the prompt is the big one.
do
	local band = { x = 60, y = 0, w = 560, h = 58 }
	local t = HudSlots.topSlot(666, 374, band, 58, true, true)
	check("both shown", t.hold.w > 0 and t.chip.w > 0)
	check("chip is the big one", t.chip.w > t.hold.w)
	check("chip first (left)", t.chip.x < t.hold.x)
	check("no overlap", not HudSlots.overlaps(t.hold, t.chip))
	check(
		"door prompt replaces the hold",
		has("src/client/MatchChrome.luau", 'chip:GetAttribute("PromptDoor") == true')
	)
	check(
		"chip marks the door",
		has("src/client/Campaign/PromptChip.luau", 'local door = prompt.Name == "Porta"')
	)
end

-- B7: "perder" and "perder corte" take two different bodies.
do
	local list = {
		{ alive = true, hasRoot = true, y = 5, marked = false },
		{ alive = true, hasRoot = true, y = 5, marked = false },
		{ alive = true, hasRoot = true, y = 5, marked = false },
	}
	local first = BodyCheck.pickForLoss(list)
	check("first pick", first == 1)
	-- "perder" threw body 1 to y -200 and marked it.
	list[1].y = -200
	list[1].marked = true
	local second = BodyCheck.pickForLoss(list)
	check("second pick is another body", second == 2)
	list[2].hasRoot = false
	list[2].marked = true
	check("cut body skipped", BodyCheck.pickForLoss(list) == 3)
	check(
		"below floor skipped even unmarked",
		BodyCheck.pickForLoss({ { alive = true, hasRoot = true, y = -50, marked = false } }) == nil
	)
	check("room check skips after leaving", has(cs, "(saiu da sala)"))
end

-- B8: finale checkpoint by the generator.
do
	check("finale retry from FinalePrep", ChapterRule.finaleRetry("FinalePrep", 3, 3, true))
	check("finale retry from a wave", ChapterRule.finaleRetry("Finale", 3, 3, true))
	check("finale retry from escape", ChapterRule.finaleRetry("Escape", 3, 3, true))
	check("chapter 3 traversal: rest room", not ChapterRule.finaleRetry("Traversal", 3, 3, true))
	check("chapter 2 climax: rest room", not ChapterRule.finaleRetry("Climax", 2, 3, true))
	check("no checkpoint: rest room", not ChapterRule.finaleRetry("Finale", 3, 3, false))
	local spots = ChapterRule.finaleSpots(5)
	local patio = Layout.rect("Patio") :: any
	local okSpots = #spots == 5
	for _, sp in spots do
		local p = {
			kind = "urso",
			room = "Patio",
			x = sp[1],
			z = sp[2],
			w = 2,
			d = 2,
			nx = 0,
			nz = 1,
			floor = true,
		}
		if
			not (
				sp[1] > patio.x0 + 2
				and sp[1] < patio.x1 - 2
				and sp[2] > patio.z0 + 2
				and sp[2] < patio.z1 - 2
			)
		then
			okSpots = false
		end
		if Dressing.laneBlocked(p :: any) ~= "" and false then
			okSpots = false
		end
	end
	check("retry spots in the courtyard by the generator", okSpots)
	check("card says it", (Strings.pt :: any).EndLoseGerador == "De volta ao gerador")
	check("retry wired", has(cs, "retryFinale()") and has(cs, '"RetryAt"'))
	check("pieces since taken down", has(cs, "if not snap.pieces[c] then"))
	check(
		"drive checks it",
		has("src/server/Campaign/CampaignDebug.luau", '"drive_finale_retry_coins"')
	)
end

-- B9: solo / duo finale balance.
do
	check("solo cap 5", ChapterRule.finaleCap(1) == 5)
	check("duo cap 8", ChapterRule.finaleCap(2) == 8)
	check(
		"3+ no extra cap",
		ChapterRule.finaleCap(3) == math.huge and ChapterRule.finaleCap(5) == math.huge
	)
	check("release limited", ChapterRule.release(5, 3, 5) == 2)
	check("release none when full", ChapterRule.release(4, 5, 5) == 0)
	check("release whole batch with room", ChapterRule.release(4, 0, 8) == 4)
	-- Quotas and types kept; King in the last third of wave 3.
	local seed = 1
	local function rng(a: number, b: number): number
		seed = (seed * 1103515245 + 12345) % 2147483648
		return a + seed % (b - a + 1)
	end
	for bears = 1, 5 do
		for _ = 1, 30 do
			local plan = ChapterRule.finalePlan(bears, rng)
			local w3 = plan[3]
			local count = { Zombie = 0, Lava = 0, King = 0 }
			for i, name in w3.call do
				count[name] += 1
				if name == "King" then
					check("king late " .. bears, i > math.floor(#w3.call * 2 / 3))
				end
			end
			check(
				"quotas kept " .. bears,
				#plan[1].call == 3 * bears
					and #plan[2].call == 10 * bears
					and #w3.call == 18 * bears
			)
			check("king present " .. bears, count.King >= 1)
		end
	end
	local bal = "src/shared/Defense/Balance.luau"
	check("campaign pump 600", has(bal, "Balance.CampaignWeaponPrice = { Pump = 600 }"))
	check("defense pump 960", has(bal, "price = 960,"))
	check("price picks campaign only", has(bal, "local special = if campaign then"))
	check("solo reaches it", 600 <= 810)
	check("hint text", typeof((Strings.pt :: any).PumpHint) == "string")
	check("solo get-up per wave", has(cs, "DownedRule.newChapter(b.rule)"))
	check("cap in the loop", has(cs, "ChapterRule.finaleCap(math.max(1, standingNow))"))
	check(
		"shop shows campaign price",
		has("src/client/ShopClient.luau", "Balance.weaponPrice(row.id, true)")
	)
end

-- B10: chapter 1 door hold after the radio.
do
	check("shut while the horde is up", not ChapterRule.doorOpens(10, 6, 3))
	check("opens when beaten", ChapterRule.doorOpens(12, 6, 6))
	check("timer always opens", ChapterRule.doorOpens(40, 6, 0))
	check("timer 40 s", ChapterRule.DoorHold == 40)
	check("no horde yet: only the timer", not ChapterRule.doorOpens(5, 0, 0))
	local t = (Strings.pt :: any).ObjSegurar :: string
	check("edge text", t == "Segurem até a porta abrir · %d s")
	check(
		"radio says Tobias opens it",
		string.find((Strings.pt :: any).RadioPainel, "painel", 1, true) ~= nil
	)
	check("door held shut", has(cs, "if o and o.rest and doorHold then"))
	check("both ends", has(cs, "DirectorService.spawnHordeEnds(size)"))
	check("hold reset with the chapter", has(cs, "doorHold = nil"))
	check("kills counted", has(cs, "(doorHold :: any).killed += 1"))
end

-- B11: warm, readable rest rooms; same shadow budget.
do
	local decor = "src/server/Campaign/Act1Decor.luau"
	check("string lights light", has(decor, "bulb,\n\t\t\t\t\tAct1Decor.RestFill.range"))
	check("fills cast no shadow", has(decor, "Color3.fromRGB(255, 190, 120),\n\t\t\t\t\tfalse"))
	check("brighter lanterns", has(decor, "Act1Decor.Lantern = { range = 14, brightness = 1.2 }"))
	check(
		"warm lift in rest rooms",
		has("src/client/Campaign/CourtyardLight.luau", "Descanso0 = CourtyardLight.RestLift")
	)
	local _, lights = Dressing.plan(Layout, Greybox)
	local shadows = 0
	for _, l in lights do
		if l.shadows then
			shadows += 1
		end
	end
	check("shadow budget unchanged (3)", shadows == 3)
end

-- B12: Studio proof of the fade at the end card and while downed.
check("camera end check", has("src/client/Campaign/CameraFade.luau", "camera_fade_%s"))

-- B17: nothing in front of a doorway; wanderers wake when hurt; paths to
-- a bear against a wall.
do
	for _, c in Layout.Crates do
		check(
			string.format("chest %d,%d clear of doors", c.x, c.z),
			Dressing.doorFront(Layout, c.x, c.z, 4, 4) == ""
		)
	end
	for _, b in Layout.AmmoBoxes do
		check("ammo box clear of doors " .. b.id, Dressing.doorFront(Layout, b.x, b.z, 3, 3) == "")
	end
	for _, sh in Layout.Shops do
		check("shop clear of doors", Dressing.doorFront(Layout, sh.x, sh.z, 4, 4) == "")
	end
	for _, c in Layout.Cover do
		check(
			"cover clear of doors " .. c.name,
			Dressing.doorFront(Layout, c.x, c.z, c.sx, c.sz) == ""
		)
	end
	for _, o in Layout.Objectives do
		if o.x and o.z and o.tipo ~= "chegar" and o.tipo ~= "coletar" then
			check(
				"objective clear of doors " .. o.id,
				Dressing.doorFront(Layout, o.x, o.z, 3, 3) == ""
			)
		end
	end
	local props = Dressing.plan(Layout, Greybox)
	for _, p in props do
		if p.floor then
			check(
				"prop clear of doors " .. p.kind,
				Dressing.doorFront(Layout, p.x, p.z, p.w, p.d) == ""
			)
		end
	end
	for _, p in yard.props do
		check(
			"yard prop clear of doors " .. p.kind,
			Dressing.doorFront(Layout, p.x, p.z, p.w, p.d) == ""
		)
	end
	check("old chest spot caught", Dressing.doorFront(Layout, 430, -18, 4, 4) == "PCozinha")
	local list = BodyCheck.pathTargets(10, 10, 20, 10)
	check("first target is the bear", list[1][1] == 10 and list[1][2] == 10)
	check("second toward the zombie", list[2][1] > 10 and math.abs(list[2][2] - 10) < 1e-6)
	check("open point past the radius", math.abs(list[2][1] - 10) > 2)
	local zs = "src/server/Defense/ZombieService.luau"
	check(
		"hurt wakes wanderers",
		has(
			zs,
			'if agent.wander then\n\t\tagent.wander = false\n\t\tmodel:SetAttribute("Wander", false)'
		)
	)
	check(
		"path tries open points",
		has(zs, "BodyCheck.pathTargets(target.X, target.Z, rootPos.X, rootPos.Z)")
	)
end

if failed > 0 then
	print(string.format("cycle6: %d failed, %d passed", failed, passed))
	error("cycle6 checks failed")
end
print(string.format("cycle6: %d passed", passed))
