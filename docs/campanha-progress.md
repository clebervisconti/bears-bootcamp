# Campaign progress — cycle 7c (Act 1 "A Escola")

**Branch:** `design/campanha-l4d2-fase1`, on top of `0ed2a58` (cycle 7b items 1-3). **Date:** 24 Dec 2026.
**Input:** Studio run of `0ed2a58` in Studio (auto-drive 195/0, device drives, two solo bot runs, defense check) and cycle7c.md items 1-5 (7b items 4-5 carried over). Written without Studio. Same hard rules; defense unchanged (the only shared-code changes are a campaign-only branch in ZombieService and a refused-buy toast gate that sends the same toast less often).

## Commits (cycle 7b + 7c)

| Commit | Item |
| --- | --- |
| `83fc800` | C7b-1 the Loja sells anywhere in FinalePrep and finale pauses |
| `91452b0` | C7b-2 solo finale wave 3: Pump with a full 36 reserve, boxes fill the Pump to 36, one Zumbi rei solo (13/4/1) |
| `0ed2a58` | C7b-3 act card gives way to the hold button / prompt chip |
| `5cdddba` | C7c-1 hold button out of the centre band on TV/big screens |
| `d2d84bc` | C7c-2 no spawns behind the shut cantina door; no-path bodies re-placed |
| `677c3ca` | C7c-3 the lantern stays with a falling bear; dropped carry items can be picked up while walking |
| `765d01a` | C7c-4 Loja ammo row "Munição cheia" |
| `f0c74a6` | C7c-5 refused-buy toast gate |

## What was built (numbers)
1. **Hold button on TV/big screens:** the new rule `HudSlots.holdClearBand` (campaign only, in MatchChrome). If the hold box crosses the UiAudit centre band (x 33-67 %, y 20-78 %), its top moves to just under the band and its bottom stays put, so the 12 px gap to the hotbar is kept, as long as the box stays at least max(44, 1.6 × text floor) tall. If that does not fit, it goes beside the hotbar (left first, then right), with bottoms aligned. Otherwise it stays where it is. Xbox 1919 × 992: the hold goes from y 766 h 85 to y 775 h 76, width 389. A 24 px text floor (22 px rule) fits. In coop, "Pronto" goes on the outer side when the hold sits beside the hotbar. Phones, tablets and short screens are unchanged: they are already clear, or use the top slot.
2. **Cantina "sem caminho":** (464, 1395-1404) is the `PEnrolar` doorway, the rolling door between the Cantina and CorredorOeste. It stays shut until the climax bar is full. `SpawnReach` counted CorredorOeste as reachable from Descanso1, so wanderers (500,0) and (560,0), the horde point (474,0) and stuck-body re-placement could all put zombies behind the shut door. They walked to it, found no path 8 times and were dropped, and wave bodies were lost the same way. Now `SpawnReach.rooms(..., shut)` builds a second room set with the door shut. CampaignService gives the Director the set that matches the door (`setRolling` re-applies it on every open/shut change). Also, in campaign a wave/horde body without a path is now re-placed once at an out-of-sight point (same once-then-remove rule as stuck bodies, log `zumbi sem caminho reposto/removido`). Wanderers and defense still drop. The chapter-2 `zumbi preso reposto` lines end at (420-435, 1364-1436), which are the climax onda slots in the kitchen and inner yard. Those are where re-placed bodies were sent, and the bodies most likely came from behind the door, so they should mostly disappear. The finale `zumbi preso removido em (624, 1389)` is a second strike: the body was re-placed once and stuck again for 20 s, away from bears and not attacking. That is by design (cycle 6 item 1b). Not changed; watch it.
3. **Lantern at the Escape:** a fall drops every carried item, and `refreshObjectivePrompts` re-enabled the dropped lantern's "Pegar" prompt in every state. But the pickup handler returned unless the state was `Traversal`, so in Finale/Escape the prompt showed and did nothing. That is why the bot stood holding it at (727, 1377), where it went down in wave 3. Now `ChapterRule.dropOnFall`: the lantern stays with a falling bear (crank and fuel can still drop; out/leave still drops everything). `ChapterRule.carryPickup` (Traversal, ClimaxPrep, Climax, FinalePrep, Finale, Escape) drives both the prompt and the handler. An objective is still completed only in Traversal. A dropped item is not collidable, so it never blocks the gate.
4. **Pump ammo with a full reserve:** the server already refused it with `Full` ("Munição cheia") before `trySpend`, and the desk check (`TooFar`) also comes first. Lune now checks this order. The bot's `PumpAmmo 5 -> 5` and `0 -> 0` were refused buys during a finale wave and in the Escape, where the Loja only sells at a desk. No coins were taken. New: the campaign Loja ammo rows show "— Munição cheia" in grey and do not fire (`AmmoRule.shopRow`). They repaint only when the full state flips. Defense rows are unchanged. Still open: a nearly full reserve (e.g. 30/36) pays the full R$ 70 for +6.
5. **Refused-buy spam:** `ToastGate`. The same refusal (per bear and reason) is resent only after 1.5 s; the toast stays up for 2.2 s, so what is on screen is the same. A bot pressing every 0.25 s for 10 s gets 7 toasts instead of 40. "Comprado" and other reasons always show.

## Checks run
- `selene src`: 0 errors (same 6 older warnings). `stylua --check src tests`: clean. `rojo build default.project.json -o /tmp/bb-cycle7c.rbxlx`: builds.
- Lune: 28 files, all pass. New `cycle7c`: 126 checks. `module_fields` passes with the new modules.
- Not run: Studio, Device Simulator, the bot, luau-lsp.

## To check in Studio
- Xbox drive: 0 AUDIT fails, with no `CENTER SchoolHud/HoldSkip` (expected about x 659 y 775 w 389 h 76). Other device drives unchanged.
- Solo bot: no `zumbi sem caminho removido` at (464, ~1400). In chapter 2, no zombie in CorredorOeste before the rolling door opens, and wanderers/hordes there after it opens. After a fall in the finale the bear keeps the lantern, and there is no "Pegar" in the yard at the Escape.
- Loja in a finale pause with Pump 36/36: the ammo row says "Munição cheia", tapping does nothing, coins unchanged.

---

# Cycle 6 (kept for reference)

**Branch:** `design/campanha-l4d2-fase1`, on top of `3c7a9b3`. **Date:** 24 Dec 2026.
**Input:** cycle 5 Studio run + player-like bot (cycle6.md items 1-12), then the device simulator runs of the cycle 5 and 6a builds (B1-B6, B13-B16) and three solo bot runs of 6a (B7-B12, B17). Written without Studio; every item has Lune checks and/or Studio `PASS`/`FAIL` lines. Same hard rules; defense unchanged unless noted (B17 path fallback and the hurt-wakes-wanderer rule live in the shared ZombieService; defense has no wanderers and the path change only adds retries before a removal).

**Build line:** for Studio run `tools/build.sh` (Rojo, then `inject_props.py`). The `/tmp/bb-cycle6.rbxlx` check build is Rojo only.

## Hotfix after `ba13004`: CameraFade error on every frame

- **What broke in Studio:** `CameraFade:129: attempt to perform arithmetic (mul) on Vector3 and nil` on every frame. The B6/B15 block in `CameraRule.luau` (`Hidden`, `Margin`, `Behind`, `Cell`, `segmentHits`, `cells`) had been pasted inside `CameraRule.fade()`, so those fields only existed after a mid-distance `fade()` call. The Lune tests called `fade()` first, so they passed anyway.
- **Fix:** the block now sits at module level and `fade()` is back to what it was. No other file changed since `be4befc` has a module field or function defined inside a function body. The two nested `MatchChrome.*` functions are older and are meant to be there.
- **Guard:** the new `tests/module_fields.luau` test loads each shared module that `src` requires (Lune load where possible, a static scan of the source for the modules that touch Roblox globals). It checks every `X.field` read against what the module exports at load, before any function runs. It covers 406 fields. On the old `CameraRule` it fails 7 checks.
- **FinaleRule:** this module does not exist; the finale rules live in `BreakerRule`, `ChapterRule` and `Balance`. The test covers all of these, plus `CameraRule` and `StoryLines`.
- **luau-lsp 1.71 analyze** (Roblox defs, rojo sourcemap) on the files changed since `be4befc`, counting only lines added since then: no real errors. It does flag false positives: `.Shape` on parts typed `BasePart` (they are created as `Part`), unions and `unknown` inference, and iterating a table without an indexer. Older code also shows notes not touched here: `MatchChrome` has `setCaption` defined twice (lines 1392 and 1483), and `ZombieService` has an unused `lastPop`.
- **Studio:** a campaign start must show no `CameraFade` errors. Walls between the camera and the bear fade (B6/B15).

## Commits (cycle 6)

| Commit | Item |
| --- | --- |
| `00b4534` | 1 lost/stuck bodies never hold a wave |
| `be4befc` | 2 last 3 zombies outlined |
| `68dc0df` | 3 courtyard as a school yard, lamps per wave |
| `1423053` | 4 yard breakers |
| `0521591` | 5 camera: local bear fade + view lift |
| `06b6818` | 6 lantern toast once |
| `a879dda` | 7 full energy at every prep |
| `9ace085` | 8 chapter 3 room group |
| `6b90241` | 9 no blank sheets, SurfaceGui faces |
| `759668e` | 10 zombie fill lights |
| `408efdb` | 11 story lines |
| `2120cd7` | B1 toasts fit their pill |
| `6dccb7d` | B2/B13 act card refit, PLAYTEST END reasons |
| `cd72296` | B3/B14 TV/handheld scale, text floor |
| `fca8e15` | B4 end cards speak alone |
| `4ecbd2b` | B5 chapter 2 radio |
| `cd27f9a` | B6/B15 occluders hidden |
| `2177092` | B16 two prompts on a phone |
| `3047e20` | B7 perder picks two bodies; room check skip |
| `c05f60e` | B8 finale checkpoint at the generator |
| `8e8eb37` | B9 solo/duo finale balance |
| `c009672` | B10 chapter 1 door hold |
| `b42013b` | B11 warm rest rooms |
| `4693a23` | B12 camera fade Studio check |
| `5e08077` | B17 doorways clear, wanderers wake, wall paths |

## What was built (numbers)
1. **Lost / stuck bodies** (see commit): out at y < -20 or without root, back once; stuck 20 s < 4 studs → re-placed once; batches on free slots 3.5 apart; catch floor + alcove backing.
2. **Last zombies:** ≤ 3 left and all released → warm outline through walls.
3. **Courtyard:** walkway (5 posts + roof), 3 benches, 2 trees, painted court + hoop, bike rack with 3 bikes, flagpole, 3 bins, campfire + 2 tents + string lights, 2 moonlights (60 / 0.45). 6 lamp posts in 3 groups: dim 0.45/24 until a wave is cleared, then 1.6/40. Local ambient lift 30/30/38 (was 18). Props keep 4 studs from the 3 wave lanes.
4. **Breakers:** 3 wall boxes (west 613,-20; north 647,-49; east 731,-22), a different one per wave, trips at max(8 s, 25 % of the wave clock). While out and a body is alive the release clock stops; never blocks the end; reset at wave end / defeat / skip. Hold 1.5 s. Edge text `ObjDisjuntor`, chevrons lead to it.
5. **Camera:** local bear modifier 0 at ≥ 7 studs, 0.65 (35 % opacity) at 3, hidden < 1.5; view rises 1.75 studs while standing (clamped under ceilings). Also downed and at Lost / Won (B12).
6. Lantern toast once per item until a map reset (it repeated because the dropped lantern is picked up again).
7. `waitPrep` restores standing bears to full (ClimaxPrep, FinalePrep, pauses).
8. Cause: the Zeladoria point is 59.9 studs from Descanso2, inside the 60-stud occupied-rest clearance. Room groups now use 40 (wanderers/hordes keep 60).
9. Rest-room sheets were 90-char notes at 40 px/stud (unreadable white). Now a drawn camp map; every act SurfaceGui picks Front/Back toward its room centre.
10. Nearest 6 zombies within 45 studs carry a local fill light (9 / 0.7, no shadows).
11. Story lines (≤ 8 words after the speaker, once per act, 6 s after arriving, 4.6 s apart):
    - Camp room: Téo "Acampar na escola era pra ser divertido..." · Tobias "Ursos? Sou o zelador, Seu Tobias." · Tobias "A luz caiu e veio uma névoa azul." · Nina "E a névoa acordou os zumbis!"
    - After ch1: Bento "Cinco ursos, uma noite. A gente consegue!" · Tobias "Agora a cantina. Fiquem juntinhos."
    - After ch2: Tobias "Com luz, o portão dos fundos abre." · Tobias "O ônibus do acampamento espera lá fora." · Dudu "Então bora ligar esse gerador!"
    - Where next (o bairro): the victory card radio `EndWinRadio`.
- **B1** toasts: one line 15-13 px, else two lines 15-11 px, pill grows; width stays the toast slot (ends before the rail with Pausa).
- **B2/B13** act card: cause was a canvas change mid-slide (fitted on a taller canvas → x 8 y 46; the tween kept moving it there after the refit to the short-screen trophy row). Refit cancels the slide; the check snaps before measuring; rule unchanged. `PLAYTEST END motivo n: …` lines after the END line (110 chars), audit fails carry the last audit detail lines (relayed from the client now).
- **B3/B14** scale: TV/gamepad k = clamp(h/560, 1.6, 2.0) → Xbox 1080p 1.93 (was 1.59); non-touch ≥ 1600 × 900 k = clamp(h/620, 1.4, 1.75) → handheld 1918 × 1078 1.74 (was 1.2). Text floor: ceil(2.2 % of height) on scaled screens (24 px at 1078), 12 px on touch ≥ 700 tall, only where one line fits the label height.
- **B4** EndCard hides Toast, Fallen, KingLine, FalaUrso, AvisoHorda while open; no bear line in lost/clear; server ends radio + bear line at victory/defeat (`BearFimAto` no longer plays under the card). Check `end_card_no_captions`.
- **B5** `RadioCap2` = "Seu Tobias: Na cantina, achem a chave e o botão da porta!"
- **B6/B15** a client 16-stud grid of the act's parts (soft decor has CanQuery off); every frame the segment head → camera (+0.6 past the near plane) hides crossed boxes at 0.92, restored 0.15 s after. Doors and leaves included; downed, end card and spectate too.
- **B16** with two prompts the nearby prompt chip is 60 % wide (left), the hold the rest; the rest-room door prompt replaces "Segure para começar".
- **B7** `BodyCheck.pickForLoss` skips thrown/cut/below-floor bodies; `checkInRoom` gives no verdict when the state/chapter/generation changed during its wait.
- **B8** finale checkpoint when FinalePrep begins (wallets, materials, items key 4, standing pieces). Defeat in FinalePrep/Finale/Escape → back to FinalePrep by the generator (row at 706..718, -42), generator fuelled, crank/can used, full energy, ammo floor, newer pieces removed. Card: "De volta ao gerador".
- **B9** alive cap solo 5 / duo 8 (3+ unchanged), the rest released as bodies fall; solo get-up resets each finale wave; every King in the last third of wave 3 (warning + radio when it is released); campaign Pump R$ 600 (defense 960); first pause hint "Loja: a espingarda ajuda na onda final".
- **B10** after the ch1 radio the teachers' door stays shut until kills ≥ horde size (6 + 2 per extra bear) or 40 s; horde split between the free horde points with the smallest and largest x. Radio "Vou abrir a porta pelo painel. Segurem!", edge "Segurem até a porta abrir · N s".
- **B11** rest rooms: string-light fill per run (18 / 0.9, no shadows), lanterns 14 / 1.2 (was 9 / 0.8), warm lamp 34 / 2.0 (was 28 / 1.7, still the only shadow caster: 3 in the act), local warm ambient +34/26/14 inside rest rooms.
- **B17** chest 430,-18 → 442,-18; `Dressing.doorFront` keeps 6 studs in front of every doorway (props refused; chests, boxes, shops, cover, objectives, yard props Lune-checked; 2 desks and a locker dropped). Hurt wanderers wake. Paths: the bear, then up to 3 open points 2.6 studs around it before a "sem caminho" failure.

## Checks run
- `selene src`: 0 errors (same 6 older warnings). `stylua --check src tests`: clean. `rojo build default.project.json -o /tmp/bb-cycle6.rbxlx`: builds.
- Lune, 25 files, all pass; `cycle6` 1 553 checks (new), `lost_zombies` 345; `cycle4_layout` updated for the new scale rule; `cycle5_looks` easel needle updated.
- Not run: Studio, Device Simulator, luau-lsp, the bot.

## New Studio lines and hooks
- Commands: `disjuntor` (trip / switch back a yard breaker), `perder [corte]` now never picks the same body.
- Drive: `drive_breaker`, `drive_finale_retry`, `drive_finale_retry_coins` (defeat forced in wave 2), plus the existing `no_lost_zombies`.
- Server: `breaker_out_waveN`, `breaker_fixed`, `retry_finale_checkpoint`, `ch1_door_hold_opened`, `[Playtest] <check> pulado …` when a room check is skipped, `PLAYTEST END motivo n: …`.
- Client: `end_card_no_captions`, `camera_fade_<lost|clear|downed>`, `act_card_edge` (rechecked after a canvas change).
- State attributes: `RetryAt` ("gerador"), `ObjectiveKey` `ObjDisjuntor` / `ObjSegurar`; snapshot fields `breaker`, `finaleCheckpoint`, `doorHold`.

## Still missing / to look at in Studio
- Everything needs the Studio + Device Simulator run and the bot: breaker spots and prompt reach, occluder hiding in doorways (could hide a thin wall the bear stands next to), text floor on Xbox/handheld (labels near their box height keep the old size), finale balance with the caps, chapter 1 time with the door hold (target 2.5-4 min).
- Item 12 (optional) not done: the short-screen teammate row (in rest rooms on 316-374 px canvases the four rail buttons leave 0 team rows; in traversal only Pausa shows and 4 rows fit) and the Nina / Dudu perks of scope §3.

---

# Cycle 5 (kept for reference)

**Branch:** `design/campanha-l4d2-fase1`, on top of `6ed7566`. **Date:** 24 Dec 2026.
**Input:** cycle 4 Studio run in Studio (PlaytestDrive victory, 56/0) and a player-like bot playing solo. Written without Studio; every item has Lune checks and/or Studio `PASS`/`FAIL` lines. Same hard rules; defense unchanged (every change is campaign-only).

**Build line:** `rojo build default.project.json -o …` alone leaves `PropTemplates` empty (no pistol model, no school in defense). For Studio, run `tools/build.sh` (Rojo build, then `python3 -I tools/inject_props.py`). The `/tmp/bb-cycle5.rbxlx` check build below is Rojo only.

## Commits (cycle 5)

| Commit | Item |
| --- | --- |
| `0dea88f` | 1 bear costume: wait for the body, real cub scale, reads from behind |
| `d1c23e8` | 2 PLAYTEST END counts every PASS/FAIL |
| `eac3251` | 3 Lia's heart (no red cross) |
| `f5555b1` | 4 ammo: free boxes, retry floor, empty → melee |
| `320acf1` | 5 richer chapters + director |
| `d2c7998` | 6 objectives / pickups as small models |
| `63dde1c` | 7 path chevrons + door-behind cue |
| `563c884` | 8 control words per device |
| `a984e7b` | 9 drawing, exit ground, courtyard light, roof caps |
| `89d14b8` | 10 open generator shed |

## What was built
1. **Bear costume (blocker).** `BearService.dress` now waits (≤ 10 s, 3 tries) until the body is in Workspace with Humanoid, Head, UpperTorso, LowerTorso (`Bears.missingParts`), then dresses; it retries while parts are missing and dresses again if the `TrajeUrso` folder disappears. A ticket per body stops a stale dress (bear switch). Scale: the missing `BodyHeightScale/Width/Depth/HeadScale` NumberValues are created; if the head did not grow, a `HumanoidDescription` built in code (scales + colours, asset ids 0, no avatar lookup) is applied. New proportions height 0.92, width/depth 1.15, **head 1.3**. Character attribute `UrsoEscala` = head growth. From behind: ears 0.56 of the head, centre 0.62 up (≥ 0.3 above the cap top, outside its edge), cap lower/narrower, round tail 0.42 × 1.3 × 0.62 of the LowerTorso in the light colour, light back patch (`Costas`) on every bear without a backpack; Lia's light colour changed for contrast.
2. **Harness.** `PlaytestLine.classify` (pure) knows `PASS …`, `FAIL …`, `UI AUDIT RESULT pass|fail`, `UI AUDIT <TAG> FAIL`. The server hooks `LogService.MessageOut` (any server print), the client `PlaytestRelay` forwards its own result lines through the Studio-only `PlaytestReport` remote. `PLAYTEST END pass=N fail=M (proprios pass=a fail=b; outros PASS=c FAIL=d: names)`; totals include everything. The costume check goes through `Playtest.check`.
3. **Lia:** red heart (two lobes + turned square) on her bag; no part named cross anywhere; scope §3 wording updated. The new kit pickup also carries a heart.
4. **Ammo (solo soft-lock).** `AmmoRule` (pure): free "Caixa de balas" in every rest room (one use per bear per chapter) + cantina + courtyard boxes that come back at every prep / finale pause; each use brings every owned gun's reserve to **pistol 96, pump 24** (never lowers). Retry never restores less than **pistol 12/72**. Campaign: reload with 0 reserve is refused (no "Recarregando"); the last bullet with 0 reserve switches to melee at once with "Sem balas! Usem a faca". Why 96: the bot needed two R$ purchases (2 × 36) per rest room to pass; 96 is a bit more, so a careful solo player reaches the climax with 8 magazines, and the cantina box refills at the prep.
5. **Richer chapters.** New steps (Act1Layout objectives, `ObjectiveSpots.pick` = only rooms reachable with the picked variants, different rooms first):
   - Ch1: lanterna → **2 fusíveis** (of Artes / Sala 2 / Banheiro; never the locked bathroom) → **painel** next to the new corridor grade (x 143; the grade blocks the way to the office until the panel is used) → rádio → professores. One edge line per step: power out (move/explore), "lutem juntos" (fight), panel, "itens no chão" (items); the radio horde (help) and rest-room build stay.
   - Ch2: cantina → **chave** (Biblioteca / Cozinha / Pátio interno) → botão → climax → **escape**: 3 s after the door opens a scripted group of 4 + 2 per extra bear comes from behind, then the director.
   - Ch3: manivela → **galão** (pátio NW, pátio SE or zeladoria; the carrier walks at 70 %) → **abastecer** (generator tank) → gerador.
   - Objective text follows each step (`ObjFusiveis` shows n/2), arrows point at the nearest thing left; retry restores the steps (grade closes, things re-placed, count 0).
   - **Director numbers:** first horde of a chapter 35–60 s after leaving the rest room, then every 60–100 s (was 100–160); Relax still pushes the next horde ≥ 30 s out (calm valleys). Side-room groups at chapter start: ch1 1 per room (2 with 3+ bears), ch2/ch3 2 per room (3 with 3+ bears), ≤ 12 in rooms and always room for a 6-zombie horde under the 30-body cap; never within 30 studs of a bear. Two new wanderer points (cozinha, pátio interno). Ch1 keeps no director hordes. Expected solo: ch1 ≈ 3–4 room zombies + 6 wanderers + the radio horde of 6; ch2 ≈ 6 in rooms + up to 12 wanderers + 2–3 hordes + climax + escape 4. Reason: solo bot runs were 32 s / 90 s / 84 s with 2–7 zombies around; the extra detours (2 fuse rooms, a key room, a slow carry) and the earlier hordes should roughly double to triple time and contact while the ammo boxes keep a solo chapter winnable in 1–3 tries. Needs playtest numbers.
6. **Looks.** `ThingLook` (pure data) + `ThingLooks.apply`: lantern (lens, handle), radio (speaker, dial, antenna), fuse (glass + caps), panel (2 slots, lamp red → green), key, crank, fuel can, fuel cap, generator (machine: base, grille, exhaust, control box with **one** small light, warning label; the yellow stripe box is gone), shutter button on a panel, kit = bag with heart, suco = juice box, apito, gosma jar, espuma can, despertador, balas = small crate, madeira = planks on the build-table chests. Pieces are welded (carried things stay whole), each thing has one soft PointLight (≤ 1 brightness, ≤ 8 range); only tiny lenses/LEDs are Neon. Guide lights over objectives softer (12 / 0.9), none for the fuel cap.
7. **Chevrons** (`ArrowRule`): 4 thin floor chevrons (two 0.28-stud arms), first 7 studs ahead, 5 apart, hidden within 6 studs of the bear, transparency 0.35, not Neon, laid on the floor by raycast. When the close-door target is behind the bear (≤ 22 studs), the edge line says "Porta atrás de vocês" (8 s cooldown).
8. **Control words.** `CampaignText.PerDevice` lines have `Key` (E), `Pad` (B, the prompts' gamepad key) and `Touch` ("o botão") texts plus a neutral one; the objective pill and toasts pick by `PreferredInput`. Covers `ObjFechar` and `HelpHint`, the only campaign lines naming a key (the hold button already showed H / R3).
9. **Details.** Easel drawing is GUI shapes (five bear faces with ears and snouts, a line of hands, yellow bus with windows and wheels, sun, grass); the text note is gone from the notes list. Grass ground under and around the exit yard and street. Courtyard: local ambient +18/18/22 while the bear is in the Pátio (`CourtyardLight`) and 6 low path lights toward the zeladoria and the generator. Every roofed room gets a dark cap 1.5 studs wider each side just above its ceiling, closing the strips between neighbouring walls (the art-room sky gap; not confirmed in Studio — if the camera was inside the wall itself, this will not cover it).
10. **Generator shed:** 24 × 16 studs (was 16 × 16) and its whole courtyard side is open (it touches the Pátio, no door strip). Chosen over a new "zombies slow the warm-up" rule as the low-risk option the brief allowed: no new rule, the finale is played in the open and the camera has room.

## Checks run
- `selene src`: 0 errors (same 6 older warnings). `stylua --check src tests`: clean. `rojo build default.project.json -o /tmp/bb-cycle5.rbxlx`: builds.
- Lune, 23 files, all pass. New: `playtest_line`, `ammo`, `thing_look`, `arrows`, `input_words`, `cycle5_looks`; extended: `bears` (from behind, heart, wiring), `spawn_reach` (spots reachable in every variant combination, 1 977 checks), `director` (horde windows, room groups), `act1_layout`, `act1_dressing`, `radio_beep`.
- Not run: Studio, luau-lsp, Device Simulator.

## New Studio lines (PlaytestAuto)
`PASS/FAIL bear_costume_<bear>` (now in the totals, also checks `escala`), `[Urso] <bear> pecas=n escala=x`, `PLAYTEST END … outros PASS= FAIL=`, `retry_ammo_floor`, `spots_reachable_<fusiveis|chave|galao>`, `[Ato1] <id> em: <rooms>`, `[Diretor] capitulo n: m zumbis nas salas`, `escape_group_ch2`, `objective_<fusiveis|painel|chave|galao|abastecer>`, drive `drive_step_<id>` and `drive_grade_open`.

## Still missing / to look at in Studio
- All of it needs a Studio run (and the bot): costume timing, scale reaction of the default rig, chevron floor height, generator/radio front facing, path-light brightness, the art-room gap.
- Item 11 not done: short-screen teammate row; Nina/Dudu perks.
- Balance numbers are working defaults until Cleber and the bot play them.

---

# Cycle 4 (kept for reference)

**Branch:** `design/campanha-l4d2-fase1`, on top of `9d3b6b7`. **Date:** 24 Dec 2026.
**Input:** cycle 3 Studio run in Studio (24 Dec): PlaytestDrive 56 pass / 0 fail, victory reached, and the first **real touch evidence** — Studio's Device Simulator driven from script on iPhone 7 (canvas 666 × 316), iPhone 16 Pro (750 × 343), iPad 9 (1080 × 752), a 1080p handheld and Xbox. (The cycle 3 note below that "no touch run has happened yet" was true when written and is now out of date.) Written without Studio; every item has Lune checks and/or Studio `PASS`/`FAIL` lines. Same hard rules; defense unchanged unless noted.

## Commits (cycle 4)

| Commit | Item |
| --- | --- |
| `4f08173` | 1 hold button + prompt chip in the top objective slot (short screens) |
| `a959396` | 2 act card in the top edge band (short screens) |
| `5321852` | 3 item row clear of the real thumbstick |
| `298bd6f` | 4 no label wraps inside a word |
| `2f5621a` | 5 rail shows only what can be used now, compact |
| `45ebc2d` | 6 bigger HUD on TV / handheld / big desktop |
| `f47c46e` | 7 five bears (E8) |
| `20e962d` | 8 night school look, props, lights |
| `6cd25e4` | 9 outdoor exit: fence, street, school bus |
| `c6de2b5` | 10 red disc near the bear removed |
| `7f23188` | 11 real Fim de jogo / Vitória card |
| `f1c9f1b` | 12 hit reaction, damage direction, low energy, reload |
| `67a372d` | 13 gamepad L1/R1 spectate switch while sleeping |

## What was built
1. **Hold / prompt chip (FAIL on iPhone 7 fixed).** Canvas < 430 px, campaign: `HoldSkip` moves into Roblox's top-bar band (`GuiService.TopbarInset`, free of Roblox buttons) in place of the objective pill (the pill hides while it is there); fallback is the in-canvas trophy row (y 4, 44 px). New `PromptChip`: prompts switch to `Style = Custom` locally and show as a 44 px chip in the same slot with hold progress; touch presses it (`InputHoldBegin/End`), keys still work. Both side by side when both are wanted. `HudSlots.topSlot` (pure).
2. **Act card** (`HudSlots.card`): short screens → trophy row of the top band (title only, 28 px, slides down); refits when the canvas changes (the Device Simulator switch is the likely reason it was fitted to the wrong size).
3. **Real thumbstick.** `Hud/RealStick` measures `TouchGui…DynamicThumbstickFrame.ThumbstickStart` (rest position, cached per frame size) or the classic `ThumbstickFrame`, converted to canvas pixels. `HudSlots.place(w, h, stick)` keeps the item row, bear line and sign 8 px above it. The check now uses the real ring.
4. **Word wrap.** `TextFit` (pure) + `Hud/LabelFit`: full text, then a short one ("Recarregar" → "Recarga"), largest size where no word is wider than the box; else one scaled line. Applies to hotbar captions in both modes (desktop text unchanged).
5. **Rail.** `RailRule`: traversal, climax, finale waves, escape → Pausa only; rest rooms, prep, finale pause → all four; an open drawer keeps its button. Short screens: 96 px entries with icon + fitted text. `Hud/Slots` now gives every client widget the same boxes (stick + rail + scale) — new HUD widgets should use `Slots.place(gui)`.
6. **Big screens.** `HudSlots.scaleFor`: TV/gamepad at ≥ 900 px tall → k = h/680 clamped 1.4–1.6 (+3 % TV safe pad on ten-foot); desktop ≥ 1600 × 900 → 1.2. Layout runs on the virtual canvas and boxes are multiplied, so the overlap rules are those already tested; `Hud/TextScale` multiplies text sizes. Campaign only.
7. **Bears (E8).** Campaign sets `StarterPlayer.LoadCharacterAppearance = false` (same default R15 body, no avatar parts/clothes/accessories, also stripped if added). `BearService`: free bear on join (`Urso` attribute), fur body colours, scale (height 0.95, width/depth 1.12, head 1.15), 8–9 welded original parts (ears, snout, nose, belly, tail + Téo cap / Lia first-aid bag / Bento headband / Nina backpack + torch / Dudu whistle). Massless, no collide/query/touch, Players group, rebuilt on every body (spawn, respawn, revive, retry). Roles: Téo and Nina Construtor, Lia and Dudu Médico, Bento Atirador (Nina's and Dudu's new perks would change zombie behaviour or add systems, so they map to today's roles — working default). Switch in Funções while Resting (`bear <id>`, server-checked); teammate list shows the bear name. Used a default body instead of `ApplyDescription` to avoid an async appearance load racing the spawn code; colours/scale are set the same way.
8. **Night school.** Moonlit night, ambient (74, 80, 102) so nothing goes black at low graphics, light ColorCorrection, thin blue Atmosphere. Tile corridors/cantina, wood rooms, plaster walls with a coloured lower band, brick courtyard. `Act1Dressing` (pure, Lune-checked: ≥ 4 studs from routes, 3 from doors, 3.5 from spawns/beds, 4 from objectives/chests/shops/cover, 2.5 from item/zombie points) → 124 props: 60 lockers, boards and blackboards with 7 Portuguese evacuation notes, desks, easels, cabinets, cantina counter, 2 unbranded vending machines, 2 tents, 12 lanterns, string lights, 5 lamp posts, generator housing. Lights: 42 planned + 12 lanterns + 2 vending panels + exit lights ≈ 62 PointLights/SpotLights; **3 with shadows** (one warm light per rest room). Every third corridor panel flickers on the client (`Campaign/Flicker`). Studio prints `[Ato1] cenario: N pecas, M luzes (S com sombra)` (also root attributes `DecorParts/DecorLights/DecorShadows`).
9. **Exit.** The exit's walls are invisible collision; a school fence is drawn on them, with the street, street lamps and the parked "Ônibus das Férias" (lights on) beyond. All outside the play rectangles.
10. **Red ellipse** = `BuildClient`'s `PlaceStain` (refused build cell): the defense build tutorial preview followed the cursor / screen centre outside build mode; rest rooms are not build pads, so it showed and could stay behind (hide only ran while the ring was up). Off in the campaign; all preview pieces now hide when not building (also a small fix in defense).
11. **End card** (`Campaign/EndCard`, 440 × 262): title, subtitle, stat tiles, Seu Tobias line, "Jogar de novo" (retry; act again after victory) + "Voltar ao início" (start of act). Fits 316 px; scales on TV; gamepad selects the primary. Pause card shows the current objective.
12. **Combat feel** (`Campaign/CombatFeel`): hit edge flash on the side of the nearest zombie + thump (`HitEdge`, pure), low-energy pulse + heartbeat at ≤ 30, reload clicks. Zombie hit marker and horde cue already existed.

## Checks run
- `selene src`: 0 errors (same 6 older warnings). `stylua --check src tests`: clean.
- Lune, 17 files, all pass: `act1_dressing` 184 (new), `act1_layout` 468, `bears` 460 (new), `campaign_store` 44, `campaign_text` 108 keys / 351, `chapter` 381, `cycle4_layout` 929 (new), `director` 54, `downed` 53, `hit_edge` 8 (new), `hud_ownership`, `items` 50, `lives` 9 screens, `radio_beep` 117, `spawn_reach` 105, `touch_fit` 255, `ui_audit` 64.
- `rojo build default.project.json -o /tmp/bb-cycle4.rbxlx`: builds. Not run: Studio, luau-lsp.

## New Studio lines (PlaytestAuto)
`PASS/FAIL hold_top_slot_HoldSkip|PromptChip`, `act_card_edge`, `item_bar_layout_<input>` (now vs the real ring; `ITEM BAR stick n/a` when none), `UI AUDIT WORD_BREAK …` + `label_word_break`, `rail_traversal_only_pause`, `rail_compact_short`, `hud_scale_tenfoot|hud_scale_desktop|hud_scale`, `bear_costume_<Teo|Lia|Bento|Nina|Dudu>`, `no_stray_build_marker`, `end_card_fit`, and the `[Ato1] cenario` count line. Re-run the same Device Simulator set (iPhone 7, 16 Pro, iPad 9, 1080p handheld, Xbox).

## Still missing / to look at in Studio
- Everything above needs the Studio + Device Simulator confirmation; the top-bar band size on each device is assumed from Roblox's TopbarInset (fallback exists).
- Bear look is first-pass geometry (fractions of the part sizes); tent wedges and the bus are rough. Check the costume does not clip the camera in 12-stud corridors.
- Night look: tune ambient/exposure on a real phone at low graphics; prop/light counts are moderate but unmeasured on device.
- E8 roles for Nina/Dudu are mapped to today's roles, not the new perks of scope §3.
- Item 13: **done** — gamepad spectate switch: while this bear sleeps and the ◀/▶ switch is on screen, L1/R1 (the weapon slots while playing) are rebound at high priority to previous/next teammate, label shows "· L1/R1"; unbound as soon as the bear is back. **Open** — a short-screen (568 × 320) teammate row and the solo / 5-bear balance pass (needs playtest numbers; nothing was changed blind).
- Content and code review gates (scope §14); D1, D3–D8 still working defaults.

---

# Cycle 3 (kept for reference)

**Branch:** `design/campanha-l4d2-fase1`, on top of `41bf3e5`. **Date:** 24 Dec 2026.
**Scope:** fix the findings of the cycle 2 Studio check (Studio, 23 Dec, Solo Play, desktop 1081 × 661, canvas 1081 × 603), then continue scope §14.1 (E15 remainder, E11, E12, director polish). Same hard rules. Written without Studio; each fix has a Lune test and/or a Studio `PASS`/`FAIL` line.

## Commits (cycle 3)

| Commit | What |
| --- | --- |
| `35a4c83` | F1 item row hidden by `MatchChrome.paint` (blocker) |
| `775312d` | F2 item row under the shop drawer, captions vs key badges |
| `d34c603` | F3 fall log, solo get-up checks |
| `7689c95` | F4 ceilings, Zoom camera in campaign |
| `954c449` | F5 hold button text |
| `8fbf4b9` | JUMP_SHOOT audit wording |
| `adf0610` | A: compact hotbar, gamepad focus, 44 px close |
| `edefc24` | B: teammate list, spectate switch, label audit |
| `624ead5` | C: mist, downed camera/edges, radio beeps |
| `7fcaf27` | D: horde sign, suco drop |

## C3.1 Findings fixed

### F1 — campaign item row never visible (blocker)
- **Cause**: `MatchChrome.paint()` hides every direct `SchoolHud` child that is not in `SHOW_WHILE_PLAYING` or in a hard-coded exception chain. `ItemBar` (added by `ItemClient` in cycle 2) was in neither. `paint` runs on every `DefenseState` attribute change, and the campaign republishes `StatTempo` about once per second, so `ItemClient.layout` showed the row and the next tick hid it (seen in Studio: visible after `HudModal` true→false, hidden again ~0.27 s later). The bear line and act card live in their own `CampanhaHud` ScreenGui, so they were not affected; `ItemBar` was the only campaign child of `SchoolHud`.
- **Fix**: the two name lists moved to `src/shared/Defense/HudOwnership.luau` (pure). `OwnVisibility` lists the children whose owner sets `Visible` (the old exception chain plus `ItemBar`); `paint` skips them. `ItemClient` stays the only owner of the row: campaign + playing + standing + no drawer/pause/modal, on every input (touch included); in defense `campaign()` is false, so it stays hidden. Defense behaviour is unchanged (same names hidden as before).
- **Checks**: `tests/hud_ownership.luau` (33). Studio client check `ItemBarCheck` (Studio + `PlaytestAuto`): after an item is given, or the phase/mode/input changes, it waits ≥ 3 `StatTempo` ticks (max 8 s) and prints `PASS item_bar_visible_<phase>_<input>` / `FAIL ...: Visible=false ...`; in defense `PASS item_bar_hidden_defesa_<input>`. When the row is hidden on purpose it prints `ITEM BAR skip <reason>`.

### F2 — item keys and row layout
- Keys 3/4/5 (and pad D→/L3/L2) already used the items while the row was hidden (confirmed in Studio); unchanged.
- The row now also hides while the **shop drawer** is open (it uses the same left box as the edge drawer, so they overlapped). `ItemClient` watches `EdgeDrawer`, `ShopDrawer` and `PauseCard` visibility, including ones added later.
- The key badge sits in a top strip and the caption below it (caption scales 9–13 pt), so the badge never covers the text; on touch the badge is hidden and the caption uses the whole slot.
- Geometry is unchanged and already covered by `tests/lives.luau` (row vs bear line, thumbstick 156 px zone, Atirar/Pular, centre band, 44 px on 9 screens). The Studio check adds `PASS/FAIL item_bar_layout_<input>`: captions set, badges shown except on touch, caption not under the badge, slots ≥ 44 px, clear of the drawers, `CampanhaHud.FalaUrso` and the thumbstick zone (plus Roblox's classic `ThumbstickFrame` when present).

### F3 — solo "Fim de jogo" on a fall in chapter 1
- **Result: not reproducible as a rule defect; most likely a second fall.** The only paths to "Todos caíram no capítulo N" are `onZero` with outcome `lose` (a solo bear whose `autoUsed` is already true, i.e. a second fall in the chapter) and `groupDefeated` in `tick` (which never counts a pending solo get-up). `autoUsed` starts false on join, is cleared on every chapter start (`enterChapter` → `newChapter`) and on retry / "Voltar ao início do ato" (`restart` → `reset`). Hits during the solo get-up never make the bear Out. So the first solo fall in chapter 1 does get up; a bear that gets up at 50 next to the same zombies can lose 50 in a few hits (spawn protection is 3 s) and the second fall ends the chapter. The cycle 2 run did not log falls, so "10 → 0" was probably the second one. The rule (D3) is unchanged.
- **Log**: every fall prints in Studio `[Queda] <nome> cap=<n> estado=<s> solo=<b> autoUsed=<b> antes=<s> resultado=auto|downed|lose quedas_no_cap=<n>`, and a get-up prints `[Queda] <nome> levantou sozinho`. With `PlaytestAuto`: `PASS/FAIL solo_first_fall_ch<n>` on every first solo fall, `PASS solo_getup_ch<n>` on every solo get-up.
- **Drive**: `PlaytestDrive` now knocks the bear down in chapter 1 (after the item check) and in chapter 2 right after the retry: `drive_solo_fall_ch1_downed/_getup`, `drive_solo_fall_retry_ch2_downed/_getup` (stands with 50, campaign not Lost). `cair` now skips the spawn protection and prints `autoUsed` and the fall count.
- `tests/downed.luau`: chapter 1 first fall with 6 hits during the get-up, second fall loses, retry gives the get-up back (53 checks).

### F4 — sky gap and camera through walls
- **Causes**: (1) the greybox had no ceilings at all, so with 16-stud walls the camera looked up into the night sky over every corridor and room; (2) `init.server` forced `DevCameraOcclusionMode = Invisicam` in every mode, so in 12-stud corridors the camera went through walls and made them see-through (washed-out view, dark strip at the edge).
- **Fix**: `Act1Builder` adds a ceiling (`Teto_<rect>`) flush with the wall tops over every indoor rectangle (`Greybox.roofed`: descanso, corredor, sala, porta); the patio, its zombie entrances and the exit stay open-air. Ceilings do not cast shadows, so lighting is as before; lamps are at 13 studs, under them. In campaign only: `DevCameraOcclusionMode = Zoom` (the camera stops in front of walls and ceilings) and `CameraMaxZoomDistance = 22`. Defense keeps Invisicam. No raycast in gameplay starts above 16 studs, so throws, line of sight and building are unchanged.
- **Checks**: `tests/act1_layout.luau` (ceiling per indoor rect); Studio `PASS ceilings`, `PASS camera_zoom_occlusion`.

### F5 — "Segure para adiantar" while still in the rest room
- **Intended.** The hold (and "Pronto") only shortens a countdown: the rest-room wait, the prep before the cantina climax and before the finale (`waitPrep`), and the pause between finale waves. It never skips the climax bar or a wave (only the Studio debug `skipNow` does). It needs `ChapterRule.skipNeed(n)` bears holding for 1.5 s. In the screenshots the bear was still in Descanso1/2 because `avancar` had moved the state on without moving the bear.
- **Clearer Portuguese**: the button now says what it skips: "Segure para começar" (rest room), "Segure para pular a preparação" (climax/finale prep), "Segure para pular a pausa" (between waves), with " (H)" on desktop and " (R3)" on gamepad in campaign. R3 is a new gamepad hold (Jump is A, Fire is R2, no overlap). The text scales 11–16 pt inside the 44/48 px button. Defense text is unchanged ("Segure para adiantar").
- **Overlap**: the button is placed 12 px above the top of everything the hotbar draws (cycle 2) and is a `GuiButton`, so the UI audit already measures it (`OVERLAP`, `CENTER`, `SMALL`). Known gap, not changed here: on short phones (height < 430) the spot above the hotbar reaches into the centre band (y 66 % on 568 × 320); see A below.

### Audit wording — JUMP_SHOOT
- The 21+ "sem Pular ou Atirar na tela" lines of the cycle 2 run were all `input=KeyboardAndMouse`, where there is no touch Pular/Atirar: expected, not a gap.
- `UiAudit.jumpShoot` (pure, `tests/ui_audit.luau` +7): desktop/gamepad print `UI AUDIT JUMP_SHOOT n/a (KeyboardAndMouse)` / `n/a (Gamepad)`; on touch it prints `n/a (Touch, fim de jogo|vitoria|pausa|construindo|menu|gaveta aberta|urso caido)` when the pair is absent on purpose, and otherwise `JUMP_SHOOT gap=N` or **`JUMP_SHOOT FAIL sem Atirar|sem Pular ...`**, which also turns `UI AUDIT RESULT` into `fail`. A real touch gap can no longer hide behind this line.

## C3.2 Scope §14.1 work

### A — E15 remainder
- **568 × 320 hotbar (working default, not an approval)**: on short screens (height < 430) where the 274 px Atirar keep-out leaves slots under 44 px, the hotbar becomes **compact**: 3 × 44 + 2 gaps = 144 px, starting right after the unchanged 156 px thumbstick keep-out, only if it ends before the *measured* Atirar + Pular footprint (`HudSlots.CompactRightKeep` = Atirar 112 + gap 12 + Pular 70 + Roblox's 25 px margin + 8 = 227 px). On 568 × 320 that is x 164–308, Atirar sits at x 350 (TouchFit), so there is a 42 px gap. MatchChrome still clamps the hotbar to the live Atirar/Pular (`TouchFit.hotbarRight`). Every other screen is unchanged. Chosen over stacking because it moves nothing else and keeps the bottom row; the thumbstick and Atirar keep-outs are not shrunk elsewhere. `tests/ui_audit.luau` now requires ≥ 44 px on all 8 screens (was: all but 568 × 320) and `tests/lives.luau` checks the hotbar slots.
- **Gamepad focus (S8)**: new `GamepadFocus` client module. With a gamepad, opening the left drawer, the shop drawer, the pause card or the Fim de jogo / Vitória card selects its first button (top-left first), so it is highlighted (thick yellow outline, `PlayerGui.SelectionImageObject`) and A presses it. Each menu is a `SelectionGroup` so the D-pad stays inside it. **B** closes the open drawer or the pause card (while building, B still turns the piece and Y closes building). Back/Select is left to Roblox (UI navigation toggle). Touch and keyboard: nothing is selected. UI audit line `UI AUDIT GAMEPAD_FOCUS ok <path> | n/a | FAIL <menu> aberto, selecao em ...`; the audit now also re-runs when a drawer, the pause card or the item row opens or closes.
- The drawer close button "X" was 32 × 32: now 44 × 44, bodies start 10 px lower.
- **Not done**: the custom prompt / hold-progress chip on the edge. On 568 × 320 there is no free 44 px edge slot during play (left: items, bear line, thumbstick; bottom: hotbar, Atirar, Pular; right: rail; top band ends at 20 %), and a custom prompt also needs its own touch button. World prompts stay the default Roblox UI (world-anchored, like the chests). The same lack of space is why "Segure para…" still reaches the centre band on short phones (F5). Proposal for Cleber: on short screens show the hold and the prompt chip **in place of the top objective pill** while they are active.

### B — E11 teammate list, spectate switch, label audit
- **Teammate list** (`TeamClient`, in `CampanhaHud`): right edge under the four rail buttons, above Pular/Atirar (`HudSlots.team`: bottom 96 px kept for Roblox's jump button). One 22 px label per other bear, sorted by UserId, with a colour mark: "Nome · 62" (energy), "Nome caído · 32 s" (downed timer from `DownedLeft`), "Nome dormindo" (Out). Up to 4 rows (5 bears); if fewer fit, the last row says "+N ursos" (3 rows on 844 × 390 / 667 × 375, 2 on 780 × 360). **No list on 568 × 320** (no room between the rail and Pular) and in solo. Labels only, so no 44 px rule; hidden on Fim de jogo / Vitória.
- **Spectate switch**: while this bear is Out (sleeping), "◀ Vendo: Nome ▶" sits in the item-row box on the left edge (the item row hides while Out). The ◀/▶ buttons are 44 × 44 and move the camera to the previous/next teammate still playing (`DefenseHud.watchNext`); the automatic spectate of cycle 1 keeps the manual pick while it is valid. Not bound to a gamepad button (selectable with the D-pad UI navigation).
- **Label audit (E11-S1)**: `UiAudit.widgets` (pure, tested) checks every campaign widget, labels included — every visible direct child of `CampanhaHud` (team list, bear line, act card, spectate bar) plus `SchoolHud.ItemBar` — against the centre band during play and against every on-screen button (except its own children). Studio lines `UI AUDIT LABEL ...`, `UI AUDIT LABEL_CENTER <name>`, `UI AUDIT LABEL_OVERLAP <label> | <button>`; `RESULT` adds `labels= label_center= label_overlap=` and fails on either. `tests/ui_audit.luau` also checks the real team/items/line boxes on 5 screens and `tests/lives.luau` the team box on 9.

### C — E12 remainder
- **Light-blue mist (E12-S6)**: in campaign a defeated zombie turns into a short puff of pale blue smoke (`Mist`, server, 8 pooled emitter parts reused round-robin, `:Emit(14)`, lifetime 0.35–0.55 s, built-in `smoke_main.dds`). Hooked through the new `ZombieService.setDissolve`; defense keeps the grey cubes. The zombies themselves (look, names, behaviour) are unchanged. Server-side rather than client-side (the scope said client): it needs no new remote and the pool keeps it cheap. Studio: `PASS mist_on_defeat` on the first defeat.
- **Downed camera and edges** (`DownedFx`, client, campaign only): when this bear is Downed the camera drops 2 studs (`Humanoid.CameraOffset`, 0.4 s tween), colours wash out (local `ColorCorrectionEffect`, saturation −0.65; −0.85 while Out) and the four screen edges darken with a soft blue-grey gradient (10 % deep, own ScreenGui under the HUD, centre clear). All of it goes back when the bear stands, on Fim de jogo / Vitória, and on a new body.
- **Radio beep variety**: `RadioBeep` (pure, `tests/radio_beep.luau`, 117 checks) gives each Seu Tobias line a pattern by kind, built-in sounds only, ≤ 3 beeps within 0.6 s: *chamada* (chapter start, two rising pings), *alerta* (scripted horde, cantina, generator, waves 2–3: switch click + two low pings), *boa* (cantina open, rest room, gate: button + high ping). The test reads `CampaignService` and fails if a new `say("Radio…")` has no kind.

### D — Director polish
- **Horde warning sign**: every director horde (and the scripted chapter 1 horde, which goes through the same `DirectorService.spawnHorde`) calls the new `DirectorService.onHorde`; the server sets `HordeAt` / `HordeCount` on the state folder and plays a low double ping. The client shows "Horda chegando! Fiquem juntos" for 3 s with a pulsing outline in `HudSlots.sign`: under the toast slot while that still ends in the top 20 %, else (short screens) the bear-line slot on the left edge, where the bear line gives way. Never in the centre band (`tests/lives.luau`, 9 screens). Studio: `PASS horde_warning`; try it with `horda 6`.
- **Juice drop (E5-S5)**: `DirectorRule.juiceStep` (pure, `tests/director.luau` +15): when the group's average energy (standing bears, downed count as 0, Out left out) stays under 40 for 20 s in a row, one suco drops — on the nearest free heal point within 60 studs of the bear with the least energy, else on the floor 4 studs in front of that bear. Once per chapter; resets on chapter start and retry. Uses the same pickup code as the item points (`makePickup`, refactored out of `fillItems`). Studio: `PASS director_juice_ch<n>`; new debug command `energia <n>` (e.g. `energia 20`, then wait 20 s).

## C3.3 Checks run for this cycle
- `~/.rokit/bin/selene src`: 0 errors, the same 6 older warnings.
- `~/.rokit/bin/stylua --check src tests`: clean.
- `lune run tests/<file>.luau`, 13 files, all pass: `act1_layout` 468, `campaign_store` 44, `campaign_text` 107 keys / 347, `chapter` 381, `director` 54, `downed` 53, `hud_ownership` 33 (new), `items` 50, `lives` 9 screens, `radio_beep` 117 (new), `spawn_reach` 105, `touch_fit` 255, `ui_audit` 64.
- `rojo build default.project.json -o /tmp/bb-cycle3.rbxlx`: builds.
- Not run: Studio (not allowed this cycle), `luau-lsp analyze`.

## C3.4 Studio test guide for cycle 3
Same Workspace attributes as before (`GameMode = "campanha"`, `PlaytestAuto`, `PlaytestDrive`, `DebugDiretor`, `CampanhaCmd`). New lines to look for:
- Client: `PASS item_bar_visible_<phase>_<input>`, `PASS item_bar_layout_<input>`, `PASS item_bar_hidden_defesa_<input>` (defense run), `ITEM BAR skip <reason>`. Give items with `item Suco`, `item Kit`, `item Apito`; the check waits ≥ 3 `StatTempo` ticks.
- Server: `PASS ceilings`, `PASS camera_zoom_occlusion`, `PASS mist_on_defeat`, `PASS horde_warning` (`horda 6`), `PASS director_juice_ch<n>` (`energia 20`, wait 20 s), `PASS/FAIL solo_first_fall_ch<n>`, `PASS solo_getup_ch<n>`, `[Queda] ...` on every fall.
- Drive: `drive_solo_fall_ch1_downed/_getup`, `drive_solo_fall_retry_ch2_downed/_getup`.
- UI audit: `JUMP_SHOOT n/a (KeyboardAndMouse)` on desktop; on touch `JUMP_SHOOT gap=N` or `JUMP_SHOOT FAIL ...`; `GAMEPAD_FOCUS ok|n/a|FAIL`; `LABEL`, `LABEL_CENTER`, `LABEL_OVERLAP`; `RESULT ... labels= label_center= label_overlap=`.
- New debug commands: `energia <n>`; `cair` now skips spawn protection and prints `autoUsed` and the fall count.
- By hand: gamepad (open Construir/Loja/Funções/Pausa, check the yellow focus ring, B closes); 2 clients for the team list (downed timer counts down) and, with one bear Out, the ◀/▶ spectate buttons; the 568 × 320 emulator for the 44 px hotbar.

## C3.5 Still missing for scope §14.1
1. **Studio confirmation** of everything above, including a touch/device-emulator run (no touch run had happened when this was written; corrected in cycle 4: the Device Simulator was run on 24 Dec) and a 5-player run.
2. **E15**: custom prompt + hold-progress chip on the edge (no free 44 px edge slot on 568 × 320); "Segure para…" reaches the centre band on short phones (proposal: show both in place of the objective pill on short screens — needs Cleber's OK); measured captures per device (S10).
3. **E11**: no team list on 568 × 320 (no room); the spectate switch has no dedicated gamepad button.
4. **E8**: the five bears and their roles (not started; the Médica still stands in for Lia).
5. **E7 remainder**: the 1 000 campaign bonus (act 5), cross-place loading (phase 8).
6. **Director**: 50 % Zumbi rei chance on traversals from Act 2 (later acts).
7. Content and code review gates (scope §14); balance from playtests. D1, D3–D8 are still working defaults.

---

# Cycle 2 (kept for reference)

**Branch:** `design/campanha-l4d2-fase1`, on top of `be249ea`.
**Date:** 23 Dec 2026.
**Scope of this cycle:** fix the 8 defects from the first Studio playtest (Studio, 1 player, Solo Play, desktop 1081 × 661), then continue scope §14.1 with E6 items, E7 economy and save, E12 story on the edges and the E15 UI audit. Same hard rules as cycle 1: the only enemies are Zumbi, Zumbi de lava and Zumbi rei (unchanged), no special zombies, Portuguese only, edge HUD, `Config.Mode` stays `"defesa"`. D1 and D3–D8 are still working defaults until Cleber tests, not approvals.

This cycle was again written **without Studio**. Every fix below is checked by Lune, Selene, StyLua, luau-lsp and a Rojo build, and the playtest harness now has a check for each defect. The next Studio run is what confirms them.

## Commits

| Commit | What |
| --- | --- |
| `31c905a` | fix: spawn in the rest room, walk through PlayerDoor, defects 3–8, killer-takes-coins hook |
| `af1e85a` | feat: E6 items (kit, suco, throwables, Despertador) |
| `a521306` | feat: E7 CampaignStore (`CampanhaV1`) with the Studio memory store |
| `701a9f7` | feat: E12 radio per chapter, bear lines, act card fit |
| `fd26ae0` | feat: E15 Studio-only UI audit |

## 1. Playtest defects

| # | Defect | Cause | Fix | Harness check |
| --- | --- | --- | --- | --- |
| 1 | Bear spawned at the world origin | `CharacterAdded` fires **before** the engine parents the character and moves it to a `SpawnLocation`. The campaign had no `SpawnLocation` (defense has one in `SchoolBuilder`), so right after our `PivotTo` in `onChar` the engine dropped the bear at the origin. The resolver was bound and `needsSpawn` was set; the placement was simply overwritten. | (a) Each rest room has an engine `SpawnLocation` (`SpawnMotor`, invisible, `Duration = 0`); only the current chapter's one is `Enabled`, so the engine itself places new bodies in the right room. (b) `PlayerState.settle` places a new body only once it is in Workspace with a root part, one frame later, then watches it for 3 s and puts it back if it drifts more than 60 studs. Any `PlayerState.place` cancels the watch. (c) `setStand` and `place` mark `needsSpawn` when there is no body yet, so retry, "Voltar ao início do ato" and revive also spawn in the room. | `player_spawned_<sala>` (join), `spawn_retry_<sala>`, `spawn_restart_act_<sala>`, `spawn_chapter_jump_<sala>`. Each waits for the body plus 3.5 s, checks the room volume, and fails with the position; near the origin it prints "urso na origem do mundo (x, y, z)". |
| 2 | Bears blocked by `BarreiraZumbi` | Avatar body parts and accessories are added **after** `CollisionGroups.apply` ran in `onChar`. Only the root part was in `Players`; the collidable torsos stayed `Default`, and `Default` collides with `PlayerDoor`. | New `CollisionGroups.keep(root, group)`: applies the group to every `BasePart` and follows `DescendantAdded`. Used on every character (`onChar`), kept across respawn, and re-applied in `setStand` (revive, retry, wake). Zombie models now apply their group last (the Zumbi rei's cape was added after it). `PlayerBoundary` behaviour in defense is unchanged. | `drive_collision_groups` lists any part not in `Players`; `drive_walk_out` walks the bear through the open Descanso0 door with `Humanoid:MoveTo` and fails with the position it stopped at. |
| 3 | Door prompt reach on touch | The prompt sat in the door's centre. | The prompt is on an attachment 2.5 studs inside the rest room at about 3 studs high, `Exclusivity = AlwaysShow`, `ClickablePrompt`, 12 studs reach (server re-check 16). Hold stays 1 s. | `door_prompts_room_side` |
| 4 | Solo downed banner | One text for every downed bear. | The server sets `DownedSolo` (before `CampState`) while a solo auto get-up is pending; the banner reads "Caído! Você levanta sozinho, só desta vez". The duplicate solo toast is gone. The banner stays in the top edge slot. | — |
| 5 | "Segure para começar" 220 × 36 | Fixed 36 px height, 6 px above the hotbar frame. | 44 px (short screens) / 48 px tall, 12 px above the top of everything the hotbar draws (badges included). | UI audit `SMALL` / `OVERLAP` |
| 6 | Zombie stuck in the locked bathroom | Zombie points inside the bathroom were used when variant option 2 locked its only door. | `SpawnReach` (pure, Lune-tested) computes the rooms reachable on foot from the chapter's rest room with the picked variants applied; each `PontoZumbi` has a `Sala` attribute; the director and the scripted climax/finale spawns skip unreachable rooms. Safety net: a campaign zombie with 8 `NoPath` results in a row is removed without a reward. | `[Diretor] pontos fora de alcance` with `DebugDiretor` |
| 7 | "Zumbis afastados: 0" | The driver skipped finale waves with `ZombieService.clear()`, which removes zombies without the kill path, so nothing was counted. Real kills were counted. | Skipped waves use `ZombieService.defeatAll()` (through the kill path). Every kill in traversals, climax and finale counts. | `victory_kills_counted` |
| 8 | Client printed "school defense" in campaign | Hard-coded text. | Prints the mode from the state folder. | — |

## 2. What was built

### E6 — items (scope §7)
- **`ItemRule`** (pure, `tests/items.luau`): slots kit (max 1), suco (max 2), one throwable kind at a time (Apito/Gosma max 2, Espuma max 1), Despertador (max 1). Heal amounts, throw target clamped to 40 studs (NaN/inf rejected), hold-still rule, foam slow factor. All numbers and prices in `Balance.CampaignItems`.
- **`ItemService`** (server-authoritative): the inventory is mirrored on player attributes `ItemKit`, `ItemSuco`, `ItemThrow`, `ItemThrowN`, `ItemAlarm`, `ItemUse`, `ItemUseEnd`. Actions `item <slot> <target>` and `itemCancel` go through the existing remote, are rate-limited in `RemoteActions` and validated (type, state, distance, count).
  - Kit: hold 3 s without walking; heals a standing teammate within 6 studs who needs energy, else yourself (+60; Médica +80 as a stand-in for Lia until E8).
  - Suco: 1 s, can walk, +20.
  - Apito: a glowing whistle that chirps; common zombies within 30 studs walk to it for 6 s.
  - Gosma: marks the nearest zombie with a blue highlight; common zombies within 30 studs follow it for 6 s (a puddle lure if no zombie is near).
  - Espuma: a soft foam circle of 12 studs for 8 s; zombies inside walk at 40 %.
  - No fire, no blasts. The Zumbi rei ignores throwables, so its behaviour is unchanged.
  - Despertador: a world prompt "Acordar (Despertador)" on a sleeping (Out) bear, hold 3 s, wakes it with 50 energy where it lies. Without one: "Precisa de um Despertador (loja)".
- Item points: heal points give a suco (1 in 4 a kit), throw points a throwable (espuma rare), ammo points ammo. Every rest room has a kit cabinet (one kit per bear per chapter). The inventory follows the chapter checkpoint on retry and resets on "Voltar ao início do ato".
- Rest-room shop sells the six items in campaign; prices come from `Balance` on both sides.
- **Item row** (client `ItemClient`): 3 slots on the **left edge above the thumbstick zone** (`HudSlots.items`), 44/48 px, outside the centre band, far from Pular and Atirar. A 6-slot hotbar could not keep 44 px slots on a 568 px phone, so the items got their own row. Hold progress is a thin bar inside the slot. Keys 3 / 4 / 5; gamepad D-pad right / L3 / L2 (L2 is Place only inside the build context, which sinks). Hidden while the left drawer, the pause card or a modal is open.

### E7 — economy and save
- **Killer takes the coins**: `ZombieService.setKillPay` — the bear with the final hit gets the R$ (+toast). Kills with no bear behind them (tower) split. Defense keeps `splitPot` (hook unset).
- Chapter, wave and act pay go to every connected bear (unchanged). Shop prices from `Balance`.
- **CampaignStore** (ADR-004, DataStore **`CampanhaV1`**, key `u_<UserId>`):
  - `CampaignStoreCore` (pure, `tests/campaign_store.luau`, 44 checks): schema 1 with migrations, sanitizing of every field, `UpdateAsync`-only writes, retry with backoff 1–16 s, session lock (a fresh lock from another server refuses; a stale lock after 15 min is claimed; release on leave), and a failed load is an error, never a new profile.
  - `CampaignStore` wrapper: **in Studio the backend is the in-memory store, so Studio never writes the live DataStore.** Published servers open `CampanhaV1`.
  - Saves: every checkpoint (rest-room door close), act end (act 2 unlocked), leave (the last checkpoint, so leaving mid-chapter goes back to the rest room), `BindToClose` (skipped in Studio), and a 5-minute lock refresh. A failed load turns saving off for that session (the player plays, nothing is written over the real save).
  - Saved: R$, owned weapons, ammo, `actUnlocked`, `campaignDone` (ADR-004 fields). Items are not saved (consumables, not in ADR-004).

### E12 — story on the edges
- Seu Tobias on the radio (top pill, ≤ 60 characters): every chapter start, rest room door closed, cantina door open, finale waves 2 and 3 (Zumbi rei warning), gate open.
- Bear lines at the bottom-left above the item row (`HudSlots.line`), 3.5 s, one at a time: Nina (lantern), Téo (first zombie, scripted horde), Lia (a bear down), Bento (rest room, act end), Dudu (gate). Names and lines are the original ones from scope §2.5.
- Act card: placed from `HudSlots` under the vitals and left of the centre band, 4 s; title only on short screens; it gives way to a bear line.
- `tests/campaign_text.luau` now holds every campaign line, radio included, to 60 characters.

### E15 — UI audit
- `UiAudit` (pure, `tests/ui_audit.luau`) + `UiAuditClient` (Studio + `PlaytestAuto` only). It lists every visible `GuiButton` on the client, including `PlayerGui.TouchGui` `JumpButton`, computes pairwise overlaps, the Pular–Atirar gap and targets under 44 px, and checks the centre band. Output: `UI AUDIT START / BTN / OVERLAP / SMALL / CENTER / JUMP_SHOOT / RESULT`.
- Found and fixed: on short phones Atirar's first spot dipped 9 px into the centre band; `TouchFit.centerBand` is now an area to avoid.
- **Known finding, not fixed**: on 568 × 320 the three hotbar slots are 36 px wide (unchanged since cycle 1). Fixing it means changing the thumbstick and Atirar keep-out widths; that needs a decision.

## 3. Checks run for this cycle

- `~/.rokit/bin/selene src`: 0 errors, the same 6 older warnings.
- `~/.rokit/bin/stylua --check src tests`: clean.
- `lune run tests/<file>.luau`, 11 files, all pass: `act1_layout` 429, `campaign_store` 44, `campaign_text` 99 keys / 323, `chapter` 381, `director` 39, `downed` 41, `items` 50, `lives` 9 screens (now also the item row and bear line), `spawn_reach` 105, `touch_fit` 255, `ui_audit` 48.
- `rojo build default.project.json -o /tmp/bb-cycle2.rbxlx`: builds.
- `luau-lsp analyze`: 147 diagnostics, the same count as the cycle 1 baseline; none in the new files.

## 4. Studio test guide for cycle 2

Same Workspace attributes as cycle 1 (section "How to test in Studio" below): `GameMode = "campanha"`, `PlaytestAuto = true`, optional `PlaytestDrive = true`, `DebugDiretor`, `DebugMapa`, `CampanhaCmd`.

New markers to look for in the Output:
- `PASS player_spawned_Descanso0` (and never `FAIL player_spawned: urso na origem do mundo`).
- `PASS drive_collision_groups`, `PASS drive_walk_out`.
- `PASS door_prompts_room_side`, `PASS store_studio_memory`.
- `PASS drive_item_suco`, `PASS drive_item_kit`, `PASS drive_item_throw`.
- `PASS spawn_retry_Descanso1` (after the chapter 2 defeat test), `PASS victory_kills_counted`.
- `PASS bear_line_<key>` as lines play; `alarm_wake` when a Despertador is used.
- `[CampaignStore] salvando em: memoria (Studio)` at start.
- On the client: `UI AUDIT ... RESULT pass|fail` with the numbers. Run it once in the desktop viewport and once per device-emulator preset (phone, tablet).

New debug command: `item <Kit|Suco|Apito|Gosma|Espuma|Despertador>` gives one to every bear.

Manual checks worth doing by hand: walk out of each rest room; take a kit from the cabinet and use it on a teammate (2 clients); throw each throwable near zombies; buy and use a Despertador on a sleeping teammate; leave and rejoin the same Studio server (memory store) and see the R$ come back from the last checkpoint.

## 5. Still missing for scope §14.1

1. **Studio runs**: 1-player and 5-player playtests, the walk test along every wall (E2-S7), zombies reaching bears in every room, and the UI audit on each device preset. Nothing in cycles 1–2 has been confirmed in Studio except the cycle 1 defects.
2. **E15 remainder**: decide the 568 × 320 hotbar width; gamepad focus pass (S8); a custom prompt and progress chip instead of the default world prompt UI; confirm the AbsolutePosition space matches across ScreenGuis with different insets on a real phone.
3. **E8**: the five bears and their roles. The Médica stands in for Lia's bigger kit.
4. **E11**: teammate list on the right edge with the downed timer, spectate switch buttons, forbidden-zone test for every campaign widget (the UI audit covers buttons, not labels).
5. **E12 remainder**: light-blue mist (E12-S6), downed camera drop and desaturated edges, radio beep variety.
6. **E7 remainder**: the 1 000 campaign bonus (only at the end of act 5); cross-place loading (phase 8, ADR-001).
7. **Director polish**: horde warning sign, juice box when the group's energy stays low (E5-S5).
8. **Content and code review gates** (scope §14), and balance from playtests.

---

# Cycle 1 (kept for reference)

**Branch:** `design/campanha-l4d2-fase1`, on top of `d946882`.
**Date:** 23 Dec 2026.
**Scope of this cycle:** make Act 1 playable start to finish at greybox quality (E1, E2, E3), plus D3 downed/rescue (E4), director v1 (E5), the jump/shoot overlap fix (E15, minimal) and a Studio playtest harness. D1 and D3–D8 use the plan defaults as **working choices until Cleber's test**, not approvals. D2 (special zombies) is out of scope: the only enemies are the three existing zombies (Zumbi, Zumbi de lava, Zumbi rei), spawned from `ServerStorage.ZombieTemplates` through the existing `ZombieService`, with no changes to their look, names or behaviour.

Nothing here has been played in Studio yet (this cycle was not allowed to use Studio). Everything below is checked by Lune tests, Selene, StyLua, luau-lsp and a Rojo build only. The first Studio run should use the playtest harness described at the end.

---

## 1. What was built

### E1 — mode flag and skeleton
- `Config.Mode = "defesa" | "campanha"` in `src/shared/Config.luau`, default **`"defesa"`**.
- `src/shared/Campaign/Mode.luau` resolves the mode once on the server. **Only inside Studio**, the Workspace attribute `GameMode` (`"defesa"` or `"campanha"`) overrides the committed default. The server publishes the result as `Mode` on `ReplicatedStorage.DefenseState`; clients read that and never resolve the mode themselves.
- `init.server.luau`:
  - `"defesa"`: same calls in the same order as `35923fb` (WaveService, which builds the city, school and church, plus WeekService and TowerService).
  - `"campanha"`: `CampaignService.start()` builds the act before anyone joins, then each join goes to `CampaignService.join`. WaveService, CityBuilder, SchoolBuilder and WeekService do **not** run.
- New folders: `src/server/Campaign`, `src/shared/Campaign`, `src/client/Campaign`. `Names.luau` lists every tag and attribute in scope §12.2. `Acts.luau` maps `ActId → builder` and has an empty `PlaceToAct` table. The Workspace attribute `ActId` picks the act; a missing or unknown value falls back to `"ato1"` with one warning (E1-S3).

### E2 — Act 1 greybox (`src/server/Campaign/Act1Builder.luau`)
- The layout is pure data in `src/shared/Campaign/Act1Layout.luau`, with its origin at `(0, 0, 1400)` and +x as forward. Walls are generated by `Greybox.luau`: every edge of a floor rectangle gets a wall except where it touches another rectangle. Doorways are 2-stud-deep rectangles between spaces.
- Root: `Workspace.Campanha.Ato1`, with folders `Cap1`, `Cap2`, `Cap3`, `Descanso0`, `Descanso1`, `Descanso2`.
- Rooms, with sizes from scope §12:
  - **Descanso0** "Sala do acampamento" (48 × 36), with sleeping bags, screen and teacher desk.
  - **Cap1**: Corredor A (96 × 12), sala de artes (lanterna), sala 2 (chest), banheiro (variant: open or locked), secretaria (rádio), Corredor B (60 × 12, with the "vão" floor mark).
  - **Descanso1** "Sala dos professores".
  - **Cap2**: Corredor leste (140 × 12), biblioteca (variant: tipped tables block one door), cantina (64 × 48, with the climax button and a 6-wood counter chest), cozinha (N) and pátio interno (S) climax entrances, the rolling door (porta de enrolar), Corredor oeste (120 × 12).
  - **Descanso2** "Enfermaria".
  - **Cap3**: Pátio (120 × 100) with 2 planters and the campfire stage as fixed cover, 4 chests, zeladoria (manivela), casa do gerador, wave entrances O, N and S (3 points each), back gate (16 wide), exit zone (24 × 24). The front gate is locked scenery.
- Rest rooms have a 6 × 8 door, a lintel above it, and an invisible barrier in the `PlayerDoor` collision group: zombies collide with it, bears pass through. Zombies never get into a rest room. The enfermaria barrier is switched off during finale waves so the room cannot be used as a safe camp.
- Every tag and attribute from scope §12.2 is applied in code: `SalaDescanso`, `PortaDescanso`, `Marco` (every 24 studs along each chapter route: 10, 15 and 7 markers), `PontoZumbi`, `PontoItem` (8, 10 and 12), `Objetivo`, `Variante`, `ZonaSaida`. Extra campaign tags: `CaminhaResgate` (rescue beds) and `SpawnDescanso`. Floors outside rest rooms get the Defense tag `BuildPad`, so building works there (`Placement` accepts BuildPad floors, `BuildService` now accepts |x|, |z| < 2000).
- **Tag check (E2-S5)**: `src/shared/Campaign/TagCheck.luau` is pure. The server runs it on the live tags right after building and warns on any problem; the playtest harness prints `PASS tag_check` or a FAIL. `tests/act1_layout.luau` runs it over the declared layout and also checks that it catches a missing door.
- **Walkable and pathable (Lune, geometry level)**:
  - no overlapping rooms;
  - every room reachable from Descanso0 through openings at least 6 studs wide (5 clear after walls; zombies path with `AgentRadius` 2);
  - each doorway joins exactly two spaces;
  - each chapter can only be left through its door (no shortcut around a rest room, the rolling door or the back gate);
  - every point, objective and spawn stands on a floor.
- `DebugMapa` (E2-S6): set the Workspace attribute to `true` before Play to show zombie points and markers.

### E3 — chapter flow (`src/server/Campaign/CampaignService.luau`)
- **`ChapterRule.luau`** (pure, Lune-tested) holds:
  - the states `Resting → Traversal → (ClimaxPrep → Climax →) Traversal → Resting`, and in chapter 3 `FinalePrep → Finale → Escape → Won`; any active state can go to `Lost`, and `Lost` goes back to `Resting` on retry;
  - the close rule (every standing bear inside, nobody downed, Out bears ignored);
  - the exit rule, the checkpoint snapshot/restore, and the finale wave plan (3× / 10× / 18× the player bears, WaveMix 1–3, at least one Zumbi rei in wave 3).
- **One objective at a time** in the top edge pill. The server publishes `ObjectiveKey`, `ObjectiveA`, `ObjectiveB`, `ObjectiveProgress`, `ObjectiveTarget`, `Chapter`, `ChapterState` and `RadioKey` on the state folder. The HUD reuses the existing wave pill (with its progress track), and `PathArrows` draws a yellow trail along a client path toward `ObjectiveTarget`.
- **Act 1 objectives**:
  - Cap1: lanterna (pegar), rádio (usar, 2 s), sala dos professores (chegar + close the door).
  - Cap2: cantina (chegar), botão (usar), porta (resistir), enfermaria (chegar + close).
  - Cap3: manivela (pegar), gerador (usar, needs the crank), pátio (resistir = the three waves), portão (chegar: every standing bear in the exit zone).
  - A carried item drops where its carrier goes down, goes Out or leaves.
- **Rest rooms**:
  - The exit door opens when someone holds the door prompt for 1 s, when everyone presses **Pronto**, or with "Segure para começar" (hold-to-skip).
  - The next room's entrance door stays shut until its objective is current, then opens. It turns green when every standing bear is inside, and closes with a 1 s hold.
  - Closing the door ends the chapter: zombies clear, R$ 60 to each bear, energy back to 100, Out bears move to rescue beds, checkpoint taken.
- **Cantina climax**:
  - The button rings the bell and Seu Tobias speaks. Then a 30 s build (Pronto or hold skips it).
  - Hordes of 4 + 2 per extra bear come every 12 s from the kitchen and the inner yard, 10% Zumbi de lava.
  - The 45 s bar only fills while a standing bear is inside the cantina. The rolling door rises at most 4 studs while it fills (no crawling under), then opens fully.
  - No defeat by timer. The director is locked during the climax: no wanderers, no director hordes.
- **Generator finale**:
  - The crank goes into the generator, followed by a 60 s build (Pronto skips it).
  - Three waves of 3× / 10× / 18× the bears, from the O, N and S entrances, released in groups of 3–5 inside the wave clock. 30 s pauses refill energy.
  - The Zumbi rei comes in wave 3, with the existing king warning. Wave pay is 40 / 80 / 140.
  - Then the back gate opens and every standing bear in the exit zone triggers **Vitória do ato** (R$ 200 each).
- **Defeat and retry (E3-S7)**:
  - When every connected bear is Downed or Out, or on the second solo fall, the **Fim de jogo** modal shows with **Tentar de novo** and **Voltar ao início do ato**.
  - Tentar de novo restores each bear's R$, weapons and ammo from the checkpoint taken when the chapter's rest room door closed, resets that chapter's map pieces, and starts again in that rest room.
  - Voltar ao início restores the act-start wallets.
- **Vitória screen** (central modal, allowed) shows zombies dispersed, teammates saved (revives + wakes), time, and R$ earned. "Jogar de novo" restarts the act.

### E4 — downed, rescue, out (D3 working default; campaign only)
- **`DownedRule.luau`** (pure, Lune-tested):
  - Energy 0 → Downed: the bear sits, cannot attack or move, and tools are removed.
  - A teammate holds the prompt for 2.5 s within 6 studs → Standing at 50 energy.
  - 40 s without help, or 30 more damage while downed → Out.
  - Zombies stop targeting a downed bear after 2 hits (`PlayerState.targets` skips it).
  - Solo: one automatic get-up per chapter after 3 s; the second fall loses the chapter.
  - Group defeat is all Downed or Out.
- An Out bear watches a teammate (the existing `Finished` spectate). When the group closes the next rest-room door, the bear lies on a rescue bed, and a teammate holds 3 s to wake it with 50 energy (topped up to 100 in the rest room).
- `PlayerState` gained hooks that are only bound in campaign mode: `bindFallRule`, `bindHurt`, `bindSpawn`, plus `setDown`, `setOut`, `setStand`, `setHealth`, `place` and `setIgnored`. The 3-lives code path (`LivesRule`) is untouched and is still what runs in "defesa".
- HUD: the "Vidas" slot shows the bear state ("Em pé", "Caído: 32 s", "Dormindo"), "Vida" reads "Energia", and a banner on the edge says what to wait for. A downed bear does not see its own "Levantar amigo" prompt.

### E5 — director v1
- **`DirectorRule.luau`** (pure, Lune-tested):
  - Intensity per bear: damage ×1, downed +40, kill within 8 studs +4, within 16 studs +2, −6/s only after 3 s without being attacked.
  - Group intensity is the highest among standing bears.
  - Phases: BuildUp → Peak (≥ 70) → Fade (after 4 s) → Relax (< 35 and no zombie within 30 studs, or 20 s) → BuildUp (25 s, or 120 studs of progress).
  - Wanderers: 1 per 1 500 studs² (max 12; chapter 1 max 6). Hordes: 6 + 2 per extra bear (max 16) every 100–160 s during BuildUp. 30-body cap.
- **`DirectorService.luau`** runs at 4 Hz on Heartbeat with reused buffers and a `Director` profiler label.
  - Wanderers spawn at `errante` points 40–120 studs from the nearest bear, out of sight (raycast to every standing bear's head), never within 60 studs of an occupied rest room. They stand still until a bear comes within 30 studs.
  - Hordes spawn at `bando` points behind the last bear (by `Marco` distance), 60–120 studs away, out of sight, and run straight at the group.
  - All spawns go through `ZombieService.enqueueAt`, which keeps the cap and 2/s pop-in. Only Zumbi (and 10% Zumbi de lava from chapter 2) spawn there; the Zumbi rei is finale-only.
- Chapter 1 has no director hordes, only the scripted horde after the radio, from behind. Variants are picked at chapter start, and half the item points are filled (ammo +12, juice +20 energy, wood +3; throwables are E6, later).
- `DebugDiretor = true` (Workspace, Studio) logs phase changes, spawns, variant picks and peaks/relaxes per chapter.

### E15 — minimal UI fix
- **Cause of the overlap**:
  1. `MatchChrome` placed Atirar only 8 px left of the jump button, and fell back to the bottom-right corner (on top of Pular) whenever the room check failed or `TouchGui` had not appeared yet.
  2. It never re-fit when the JumpButton moved or resized.
  3. `Controls` gave Atirar a different size (128 × 52) than `MatchChrome` (112 × 44).
- **Fix**: `src/shared/Defense/TouchFit.luau` (pure, Lune-tested) places Atirar from the live `PlayerGui.TouchGui.JumpButton` rectangle.
  - Both rectangles are compared in the shared `AbsolutePosition` space, which converts the TouchGui insets against the HUD's `CoreUISafeInsets` canvas.
  - Atirar keeps at least **12 px** from Pular, stays inside the canvas, and stays clear of the top-right rail.
  - Candidates are tried in order: left of Pular at its middle, left on the bottom row, then above Pular.
  - Girar (build mode) uses the same spot. The hotbar stops before Atirar and Pular when they share its rows.
  - The layout re-fits when `TouchGui` appears, when the JumpButton's position, size or visibility changes, and when `PreferredInput` changes.
- **Touch targets**: Construir, Loja, Funções and Pausa are now 44 px tall on short screens and 48 px elsewhere (were 30 and 34). Hotbar slots are 44 and 48 px tall (were 40 and 44). Atirar is 112 × 48. This applies in both modes. The forbidden-centre and no-overlap tests in `tests/lives.luau` still pass on all 9 screen sizes.
- Not done (E15 remainder): measured rectangles in Studio's device emulator, gamepad focus pass, and a custom prompt chip above the hotbar. World prompts use the default Roblox prompt UI, which is world-anchored like the existing chests.

### Saved data
- Campaign saving (E7-S2) is **not** in this cycle. In "campanha" nothing writes a DataStore: WeekService is not bound, and the `claim` (weekly reward) and `crate` actions are blocked by the campaign handler.
- **Report on "defesa"**: `WeekService` uses DataStore `BearsWeek_v1_Studio` when running in Studio (and `BearsWeek_v1` live). It reads on join and writes with `UpdateAsync` on claim, on tutorial complete and on the scarf. If Studio API access is enabled for the place, a defense playtest in Studio **does write** to the live `BearsWeek_v1_Studio` store. Its behaviour was not changed.

---

## 2. How to test in Studio

Set these **Workspace attributes in Edit mode before pressing Play**. All of them are read only when `RunService:IsStudio()` is true, except `ActId`.

| Attribute | Type | Effect |
| --- | --- | --- |
| `GameMode` | string | `"campanha"` runs the campaign; `"defesa"` (or unset) runs the school defense. |
| `ActId` | string | Act to build; only `"ato1"` exists. Unknown values fall back to `"ato1"` with a warning. |
| `PlaytestAuto` | bool | Prints `PLAYTEST START`, `PASS <check>`, `FAIL <check>: <reason>`. |
| `PlaytestDrive` | bool | With `PlaytestAuto`: drives the whole act by itself (see below) and ends with `PLAYTEST END pass=N fail=M`. |
| `DebugDiretor` | bool | Director log (`[Diretor] ...`). |
| `DebugMapa` | bool | Shows zombie points (red) and markers (blue). |
| `CampanhaCmd` | string | Runs one debug command on the server, then clears itself. The result goes to `CampanhaCmdResult` and the Output. |

**Debug hook** (Studio only): `game.ServerScriptService.CampanhaDebug:Invoke("<comando>", arg)`, or set `Workspace.CampanhaCmd` from the server command bar. It is created only in Studio, and every command re-checks `IsStudio()`.

| Command | What it does |
| --- | --- |
| `estado` | State, chapter, objective, wave. |
| `proximo` | Teleports standing bears next to the current objective target (or the rest-room exit door, or the exit zone). |
| `avancar` | Completes the current step through the real code paths: opens the rest-room exit, picks up or uses the objective, moves everyone into the next rest room and closes the door, skips a prep, pause, climax bar or finale wave, or moves bears into the exit zone. |
| `capitulo <n>` | Restarts at the rest room of chapter n. |
| `cair` | Knocks player 1 to 0 energy. |
| `levantar` | Stands every bear up. |
| `derrota` | Sends everyone Out, which is a group defeat. |
| `tentar` | Tentar de novo (from Fim de jogo); "Jogar de novo" after a Vitória. |
| `matar` | Clears all zombies. |
| `dinheiro <n>` | +R$ n to everyone. |
| `horda <n>` | A director horde of n from behind. |

**Markers printed with `PlaytestAuto`**:
- Start: `server_ready`, `campaign_mode`, `campaign_mode_active`, `tag_check`, `player_spawned_Descanso0`.
- Per chapter: `chapter1_started`, `objective_<id>` for each objective, `chapter1_finished`, and the same for chapters 2 and 3.
- Climax and finale: `climax_started`, `climax_finished`, `finale_started`, `finale_wave1_started`, `finale_wave1_cleared` … `finale_wave3_cleared`.
- End states: `act_victory`, `defeat`, `retry_checkpoint`, `revive`, `wake`.
- From the driver: `drive_defeat`, `drive_retry_resting_ch2`, `drive_retry_restored_coins`, `drive_reached_victory`.

**Quick automated run**: set `GameMode = "campanha"`, `PlaytestAuto = true`, `PlaytestDrive = true`, press Play (solo), and read the Output.
- The driver loops `proximo` + `avancar` until Vitória.
- In chapter 2 it adds R$ 77, forces a defeat, retries, and checks that the R$ went back to the checkpoint.
- A step that makes no progress for about 40 iterations prints `FAIL drive: travou em ...`.

**Manual run**: set only `GameMode = "campanha"` and play. Use 2+ clients (Server and Clients) to try downed → revive and Out → rescue bed.

---

## 3. Checks run for this cycle

- `~/.rokit/bin/selene src`: 0 errors. 6 warnings, all already there before this cycle (unused locals in CityBuilder, BuildService, ZombieService).
- `~/.rokit/bin/stylua --check src tests`: clean. The baseline was not clean, so the first commit of this cycle is a formatting-only `stylua` pass.
- `lune run tests/<file>.luau`, 7 files, all pass:
  - `lives.luau`: 9 screens.
  - `downed.luau`: 41 checks.
  - `chapter.luau`: 381.
  - `director.luau`: 39.
  - `act1_layout.luau`: 429.
  - `touch_fit.luau`: 255.
  - `campaign_text.luau`: 77 keys, 249 checks. It checks that every campaign key has pt text, that lines are ≤ 60 characters (radio ≤ 64), and that toast keys are allowed.
- `rojo build default.project.json -o /tmp/bb-cycle1.rbxlx`: builds.
- `luau-lsp analyze` (rojo sourcemap + Roblox definitions): **0 new diagnostics** compared with the baseline. The total went from 172 to 151, because the `spawnOne` narrowing was fixed along the way; the rest are older Defense-file warnings.

---

## 4. What is missing for the full Act 1 epic (scope §14.1)

1. **Studio playtests**: 1-player and 5-player runs, the walk test along every wall (E2-S7), and confirming that zombies reach bears in every room. Nothing has been run in Studio yet.
2. **E15 remainder**:
   - measured rectangles per device preset (E15-S1, S7, S10);
   - the automatic pairwise overlap check including Roblox controls (S3);
   - gamepad focus (S8);
   - all 5 hotbar slots on touch (S6; the hotbar has 3 today);
   - a custom prompt and progress chip above the hotbar instead of the default world prompt UI.
3. **E6 items**: kit de curativos, suco as a hotbar item, throwables (apito, espuma, gosma), Despertador, lantern on/off. Today the item points give ammo, +20 energy or wood directly.
4. **E7**:
   - CampaignStore save (E7-S2);
   - killer-takes-coins (today kill coins still go through the defense `splitPot`);
   - shop prices from Balance (C9);
   - hiding the mystery crate stand (it is not built in the campaign, but the code is still there).
5. **E8**: the five bears and their roles. Today the existing Construtor / Médica / Atirador roles apply.
6. **E11**: teammate list on the right edge with the downed timer (E11-S2), forbidden-zone test for the new campaign widgets, spectate switch buttons.
7. **E12**:
   - short bear lines at the bottom-left;
   - more Seu Tobias lines;
   - light-blue mist instead of grey cubes (E12-S6);
   - the downed camera drop and desaturated edges.
8. **Director polish**: horde warning sound or edge sign, the juice box when the group's energy stays low (E5-S5), and the 50% Zumbi rei chance on traversals from Act 2.
9. **Balance and feel**: all numbers are scope "Inicial" values and still need playtests. The finale runs in `CampaignService` with `ChapterRule.finalePlan` rather than reusing `WaveService` (ADR-003 suggested reuse; WaveService is tied to the trophy, the school and its own state attributes). That choice should be confirmed in review.

The "defesa" mode is meant to behave exactly as `35923fb`, with two intended exceptions requested in this cycle: the touch layout fix and the 44/48 px targets. Everything else campaign-related is gated by `Mode = "campanha"` or by hooks that are only bound in campaign mode.
