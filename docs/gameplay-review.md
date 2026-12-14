# Gameplay review — Bears Bootcamp (dad + Lorenzo)

**Reviewed:** Origin `main` @ `954792f` (2026-12-12, America/Sao_Paulo)  
**Lens:** Fun blockers, softlocks, UX clarity, multiplayer fairness, kids safety, missing juice  
**Audience:** Cleber + Lorenzo (~11), hub missions + CTF paintball, PT/EN, Leopoldina-inspired campus  
**Coordination:** High-severity blockers **P0-1…P0-3** are owned by Lorenzo pass on `cursor/lorenzo-ready-gameplay-7134` ([Lorenzo gameplay pass](bc-11995bff-6786-5df9-94df-deb825977134)). This doc is review-only — no overlapping fix PR from the reviewer.

**Lorenzo progress (transcript skim):** Started P0-2 path in `Config.luau` (`ObjectiveCooldownSeconds`) + `HubService.luau` (objective cooldown, `mustLeavePad` leave-pickup gate). P0-1 (`awardMission`/`points`) and P0-3 (leave-CTF → hub) were **not yet mentioned in their work** at skim time — still assigned to that branch; reviewer will not land them.

Sources: `docs/locked-decisions.md` (Project store), repo `docs/FIRST_PLAYTEST.md`.

---

## Verdict

MVP loop is coherent (hub missions → CTF paintball → rematch) and bilingual stubs look complete for current HUD keys. Three **P0** issues will wreck the first dad+son hour if unfixed: mission-complete can error mid-award, delivery mission soft-completes on geometry overlap, and leaving CTF strands the player on the arena. After those, clarity/juice (waypoints, package prop, hit feedback) is what makes Lorenzo stay engaged.

IP: no Maple Bear logos/wordmarks in runtime copy or greybox; branding stays “inspired” (see `Strings.luau`, `GreyboxBuilder.luau` comments). Good.

---

## Ranked findings

Severity: **P0** play-breaking · **P1** session-hurting · **P2** polish / juice · **P3** backlog

### P0 — Fun blockers / softlocks

#### P0-1. `awardMission` references undefined `points` → mission-complete can throw
**Owned by:** Lorenzo (`cursor/lorenzo-ready-gameplay-7134`)

`ProgressionService.awardMission` renames the arg to `_points` but the final `print` still uses `points`. Attributes/leaderstats update first, then the print can error and skip the rest of `HubService.completeMission`’s event/state push path depending on call order — Lorenzo can finish a tour and get silence / stuck HUD instead of “Missão concluída!”.

```69:96:src/server/Hub/ProgressionService.luau
function ProgressionService.awardMission(player: Player, _points: number)
	-- ...
	print(string.format(
		"[Progression] %s missions=%d tier=%d (+%d pts)",
		player.Name,
		missions,
		tier,
		points
	))
end
```

Called from `HubService.completeMission` at `src/server/Hub/HubService.luau:118` **before** `Completed` + `pushState` (`:126–127`).

**Fix direction:** use `_points` (or drop the pts field from the format).

---

#### P0-2. `courtyard_delivery` soft-completes — WelcomeBoard sits inside Courtyard.Pad
**Owned by:** Lorenzo (`cursor/lorenzo-ready-gameplay-7134`)

Greybox places Courtyard pad at `z=48`, size `60×1×40` → Z covers ~28–68. WelcomeBoard is at `(18, …, 42)` — inside that volume.

```462:500:src/server/Greybox/GreyboxBuilder.luau
-- Courtyard.Pad @ (0, y, 48), size LAYOUT.CourtyardPad (60,1,40)
-- WelcomeBoard @ (18, …, 42)
```

Mission flow (`MissionTypes.luau:69–80`): pickup = WelcomeBoard TouchPad → dropoff = Courtyard CarryToPad.  
`HubService.startMission` teleports to first objective (`HubService.luau:79–88`). Next Heartbeat tick (`TOUCH_RADIUS = 10`, `:28`, `:214–224`) sees player already “near” courtyard with `carrying == true` (`:185–188`) via `BindToGreybox.isNear` extent math (`BindToGreybox.luau:402–421`).

**Result:** delivery finishes in ~0.25–0.5s with no walk. Feels broken, not “mission done.”

**Fix direction (pick one):** shrink/move Courtyard.Pad away from hub board; or move dropoff to a dedicated pad (e.g. PlayStrip / far courtyard edge); or require minimum carry time / leave-pickup-zone before dropoff counts; keep Bind test-pad specs in sync (`BindToGreybox.luau:31–88` fallback positions also overlap).

---

#### P0-3. Leave CTF mid-match does not return player to hub
**Owned by:** Lorenzo (`cursor/lorenzo-ready-gameplay-7134`)

```513:521:src/server/CTF/CtfService.luau
function CtfService.requestLeave(player: Player)
	queued[player.UserId] = nil
	rematchVotes[player.UserId] = nil
	if player:GetAttribute("InCtf") then
		dropFlagFromCarrier(player.UserId)
		PaintballService.stripBlaster(player)
		setInCtf(player, false)
	end
	broadcast()
end
```

Compare `resetToWaiting` (`:456–475`), which **does** teleport to hub spawn. Leave via Join/Leave button (`CtfClient.luau:254–259`) during Active strips the blaster, clears `InCtf` (hub UI reappears over the CTF field), and leaves the kid stranded at midfield with no tool and no way home except walking.

**Fix direction:** reuse hub teleport from `resetToWaiting`; optionally clear tagged/spawn-protect state.

---

### P1 — UX clarity / fairness (session-hurting)

#### P1-1. No world waypoints for mission objectives
Objectives are HUD-only (`HubClient.luau:71–90`). Greybox pads have English billboard labels in Bind fallback (`BindToGreybox.luau:273–287`) but full campus relies on geometry recognition. An 11yo won’t map “quadra” vs “pátio” from left-panel text alone — especially after the welcome-tour teleport dumps them at the door (`HubService.luau:79–88`) with no arrow.

**Ask:** beam/attachment marker + optional camera nudge on objective change.

#### P1-2. Carrying package is invisible
`carrying` is a boolean only (`HubService.luau:19–23`, `:137–139`). No prop welded to the character. HUD note helps (`HubClient.luau:75`, Strings `CarryingPackage`) but FIRST_PLAYTEST expects a tangible “carrying package” moment — without a prop, delivery feels empty even when not soft-completing.

#### P1-3. Silent join failures during Active / full queue
`CtfService.requestJoin` no-ops when `phase` is Countdown/Active (`:479–481`). Client still shows Join (`CtfClient.luau:254–259`) with no toast. Queue/team full do toast (`:487–501`) — Active should too (“partida em andamento”).

#### P1-4. Team rebalance can swap dad/son sides every join
`TeamService.rebalancePlayers` clears and re-alternates all queued players (`TeamService.luau:142–169`), called on every `requestJoin` (`CtfService.luau:492`) and again at `beginActive` (`:437`). Fine for balance; confusing for a 2-player Studio session if a third joins Waiting — existing kids can flip Red↔Blue without UI callout.

#### P1-5. Welcome-tour objective 3 overlaps hub after court return
After visiting Court A (`z≈110`), returning through courtyard auto-hits ObjVisitCourtyard — intended. Risk: if Entrance completion somehow races with courtyard proximity at start (Entrance canopy at façade+9 vs courtyard z-range), first two ticks might skip oddly. Less severe than delivery; verify after P0-2 pad surgery.

#### P1-6. CTF Join button label vs Leave while not queued during RoundEnd
Rematch path auto-queues (`CtfService.luau:528–530`). Join button flips on `queuedUserIds` (`CtfClient.luau:267–274`). Mostly OK; watch for “Leave” showing when player only rematch-voted.

---

### P2 — Missing juice / feedback

#### P2-1. Paintball client FX stub is empty
```88:92:src/client/PaintballClient.luau
fx.OnClientEvent:Connect(function(_payload)
	-- Server already spawns splat parts; reserved for local juice later.
end)
```
Server neon ball splat exists (`PaintballService.luau:183–197`) but no sound, camera punch, or hit marker. CTF feels quiet for an “action” tone (locked decisions).

#### P2-2. No SFX for flag pickup / capture / mission complete
Toasts only (`CtfService` toast keys; `HubClient` Completed text). Kids feel impact through sound first.

#### P2-3. Spawn protection is text-only
HP label turns blue + toast (`CtfClient.luau:292–294`, `PaintballService.luau:146–160`). A brief character highlight / shield tint would sell the 3s window (`Config.CTF.SpawnProtectionSeconds = 3`).

#### P2-4. Hub “Carrying” event briefly overwrites step HUD
`HubMissionEvent` `Carrying` sets objective label to package-only string (`HubClient.luau:266–269`) before `Objective`/`HubState` refresh. Flicker; prefer appending to step line only.

#### P2-5. Mission buttons don’t use world MissionSlots
Slots set `MissionId` attributes (`GreyboxBuilder.luau:514–525`) but Hub only starts via UI remotes (`HubClient.luau:223–225`). Touching colored slots does nothing — missed teaching affordance for younger players.

#### P2-6. Thin-lobby solo CTF is valid but lonely
`AllowThinLobbyStart` + `MinPlayersToStart = 1` (`Config.luau:45–47`) — good for Studio. No bot / practice target; Lorenzo alone paints air. Acceptable MVP; juice later with training dummies on court.

---

### P3 — Kids safety / fairness / backlog

#### P3-1. Kids safety — generally solid for MVP
- Paintball paint tags, no gore (`PaintballService` header; bright pink paint `Config.luau:21`).
- Friendly fire off (`Config.Paintball.FriendlyFire = false`).
- Server-authoritative fire + origin clamp (`PaintballService.luau:289–308`).
- No custom voice/chat; rely on Roblox defaults.
- Public matchmaking strangers allowed per locked decisions — keep paint-only combat; no scavenger text chat features in-game for MVP.

#### P3-2. Respawn camping mitigated, not eliminated
Random back-base spawns + face midfield (`BindToGreybox.luau:360–378`) + 3s protect. Campers can still hold flag stands; capture still needs own flag home (`CtfService.luau:305–307`). OK for MVP.

#### P3-3. `recordCapture` stub can skew score
Public `CtfService.recordCapture` (`:673–684`) bypasses normal capture rules — fine if unused; don’t wire to remotes.

#### P3-4. Locale default PT is correct; toggle works
`Config.DefaultLocale = "pt"`; toggle top-right (`init.client.luau:32–69`). FIRST_PLAYTEST step 5 should pass if no raw keys — current Strings table covers HUD keys used by Hub/CTF clients. Watch new Lorenzo strings for missing PT/EN pairs.

#### P3-5. Trademark / IP
No Maple Bear logos in `src/` runtime. Docs correctly warn inspired-only. Keep geometric red feature panel (not leaf) as in `GreyboxBuilder.luau` / `Names.FeaturePanel`.

---

## FIRST_PLAYTEST.md mapping

| Checklist step | Risk on current main |
| --- | --- |
| Welcome tour 1→3 | Works if pads bound; clarity weak without waypoints (P1-1) |
| Courtyard delivery | **Fails fun test** — soft-complete (P0-2) |
| Language toggle | Expected OK |
| Join CTF / thin lobby | OK in Studio |
| Steal flag → capture | OK mechanically |
| Painted → random spawn | OK |
| Rematch | OK |
| Leave mid-match | **Strands on field** (P0-3) |
| Mission complete toast/tier | **May error** (P0-1) |

---

## Suggested priority for Lorenzo pass (non-binding)

1. P0-1, P0-2, P0-3 (claimed on `cursor/lorenzo-ready-gameplay-7134`)
2. P1-1 waypoints + P1-2 package prop (biggest “hand laptop to Lorenzo” gains)
3. P2-1/P2-2 one hit SFX + capture sting
4. P1-3 silent join toast; P2-5 optional slot touch → start mission

---

## Out of scope this review

- Façade art / photoreal
- Public matchmaking fill
- Publishing / Experience settings (`docs/ROBLOX_PUBLISH.md`)
- Merging or rebasing Lorenzo’s branch (not pushed at review time)

---

## File index touched by findings

| Area | Files |
| --- | --- |
| Hub missions | `src/server/Hub/HubService.luau`, `ProgressionService.luau`, `src/shared/Hub/MissionTypes.luau`, `src/client/HubClient.luau` |
| CTF | `src/server/CTF/CtfService.luau`, `src/client/CtfClient.luau` |
| Paintball | `src/server/Tools/PaintballService.luau`, `src/client/PaintballClient.luau` |
| Teams | `src/server/Teams/TeamService.luau` |
| Greybox / binds | `src/server/Greybox/GreyboxBuilder.luau`, `BindToGreybox.luau` |
| Config / i18n | `src/shared/Config.luau`, `src/shared/i18n/Strings.luau` |
