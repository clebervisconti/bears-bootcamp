# Campaign backlog — phases 2 to 8

Epics and user stories for the "A Última Noite em Pinheiral" rebuild. Design source: [`campanha-scope.md`](campanha-scope.md). Engineering choices: [`DECISIONS.md`](DECISIONS.md) (ADR-001 … ADR-007).

How to read this:
- **Priority (MoSCoW)** is per story. **Must** = the phase gate fails without it. **Should** = expected in the phase, can slip one phase. **Could** = nice if time allows. **Won't (now)** = written down so it is not forgotten, not planned.
- **(Dn)** = depends on product decision n in `DECISIONS.md`. Since 23 Dec 2026, 18:38 BRT, D1 and D3 to D8 are **working defaults until Cleber's test** ("padrão de trabalho até o teste do Cleber"), so stories tagged with them can be built; they are not approved and Cleber checks them at the Act 1 test. **(D2)** = rejected / out of scope by Cleber's 17:56 correction: do not build. (D9) and (D10) are still awaiting Cleber.
- **Corrections from Cleber, 23 Dec 2026:** 17:54, jump and shoot overlap today and the UI must be fully polished with no overlapping controls (new epic **E15**, starts in phase 2). 17:56, bears are only the players and bear allies, enemies are zombies, and the three existing types stay as designed today: Zumbi, Zumbi de lava, Zumbi rei. Proposed special zombies are out of scope.
- Story IDs (`E2-S1`) become GitHub Issue titles later; each epic becomes a milestone or label.
- Every story also has the default acceptance criteria below.

## Working method until the first complete playable epic (Cleber, 23 Dec 2026, 18:38 BRT)

Continue in iteration cycles without stopping to ask Cleber, until one complete epic is ready for him to test, with good UX, story and game dynamics. Loop: build → play → write a feedback list (bugs separate from feel) → fix the top item, one change at a time → play again, and rate the core loop's fun 1–10 with reasons. Feel tuning stays single-threaded.

**First complete playable epic: the full Act 1 "A Escola"** (scope §14.1), made of:
- E1, E2, E3: campaign skeleton, Act 1 greybox, chapter flow, rest rooms, objectives, cantina climax, generator finale.
- E4, E5, E6, E7: downed → rescue → out and group defeat (D3 working default), solo rule, director v1, items, economy and checkpoint.
- E12 (Act 1 lines only): act card, Seu Tobias radio, short bear lines, Portuguese, on the edges.
- E15 and E11: UI audit and control layout done, jump and shoot separate, no overlapping controls on phone, tablet, desktop and gamepad.
- E8 (five bears) if it fits before the test; otherwise Act 1 uses the current roles and the test report says so.
- Gates: rule tests, 1-player and 5-player playtests, UI audit with measurements, content audit, code review. Then Cleber (and family co-op testers) test it. Acts 2 to 5 start only after that.

Enemies in every epic: only Zumbi, Zumbi de lava, Zumbi rei.

**Default acceptance criteria for every story**
1. All player-facing text is Portuguese and comes from `src/shared/i18n/Strings.luau`.
2. Nothing new appears in the center of the screen during gameplay (only Fim de jogo, Vitória, Pausa may be central modals).
3. No gore; defeated zombies dissolve into mist.
4. Server-authoritative: any client action goes through `DefenseAction`/`RemoteActions` with server validation.
5. `--!strict`, Selene and StyLua clean; Lune tests pass (`lune run tests/...`).
6. Works with `Config.Mode = "defesa"` unchanged (ADR-005) until the mode flips.
7. No on-screen controls overlap, and touch targets are at least 44 px (48 px preferred), on phone, tablet, desktop and gamepad (E15).
8. Bears are only players and bear allies. Enemies are zombies: only Zumbi, Zumbi de lava, Zumbi rei.

---

## Phase 2 — Act 1 greybox

### E1 — Campaign skeleton and mode flag

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E1-S1 | As a developer, I want a `Config.Mode` flag so the campaign can be built on `main` without changing the live defense game. | Must | `Config.Mode` defaults to `"defesa"`. With `"defesa"`, Play behaves exactly as `35923fb`. With `"campanha"`, `WaveService`, `CityBuilder` and `SchoolBuilder` do not start and the campaign bootstrap runs. |
| E1-S2 | As a developer, I want `src/server/Campaign`, `src/shared/Campaign`, `src/client/Campaign` folders with `Names.luau` and `Acts.luau`. | Must | Folders sync through the existing Rojo tree without changes to `default.project.json`. `Names.luau` lists every tag and attribute in scope §12.2. `Acts.luau` maps `ActId` → builder and has an empty `PlaceId → ActId` table. |
| E1-S3 | As a tester, I want to choose the act in Studio with a Workspace attribute `ActId`. | Must | Setting `ActId = "ato1"` before Play builds Act 1. Missing or unknown value falls back to `"ato1"` with one `warn`. |

### E2 — Act 1 greybox map

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E2-S1 | As a player, I want to start in the Sala do Acampamento (`Descanso0`) and leave through a door. | Must | Room 48 × 36 at origin `(0, 0, 1400)` as in scope §12.3. Bears spawn inside. Holding the exit door 1 s, or everyone pressing **Pronto**, opens it. |
| E2-S2 | As a player, I want chapter 1 (camp room → corridors → secretaria → sala dos professores). | Must | Layout and sizes from scope §12.4; ~230 stud main route; 10 `Marco` parts; 8 `PontoItem`; 6 wanderer + 3 horde `PontoZumbi`; bathroom door `Variante`. |
| E2-S3 | As a player, I want chapter 2 (east corridor → cantina → west corridor → enfermaria) with the rolling-door climax area. | Must | Layout from scope §12.5; 14 markers; 10 item points; 8 wanderer, 4 horde and 2 `onda` spawn points; library `Variante`. |
| E2-S4 | As a player, I want chapter 3 (courtyard, zeladoria, generator house, back gate, exit zone). | Must | Layout from scope §12.6; 3 wave entrances (W, N, S) with 3 points each; fixed cover (2 planters, fire stage); `ZonaSaida` 24 × 24 outside the back gate. |
| E2-S5 | As a developer, I want an automatic check that every chapter has its required tags. | Must | A server check (and a Lune check over the builder's declared layout) fails if a chapter lacks a rest room, an entry and exit `PortaDescanso`, ≥ 5 `Marco`, ≥ 1 `PontoZumbi`, or its `Objetivo` parts. |
| E2-S6 | As a tester, I want debug colours for spawn points and markers. | Should | A `DebugMapa` attribute shows red spawn points and blue markers; off by default. |
| E2-S7 | As a player, I want no spot where my bear gets stuck. | Must | Walk test with the 5-stud dummy along every wall and corner of all three chapters; zombies reach bears in every area (no navmesh holes). Recorded in the PR. |

### E3 — Chapter flow, rest rooms and objectives (greybox level)

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E3-S1 | As a player, I want the chapter to end when every standing bear is inside the rest room and the door is closed. | Must | `ChapterRule` (pure, Lune-tested) moves `Traversal → Resting` only when all standing bears are inside `SalaDescanso` and the door is closed. Door turns green when the condition is met. Zombies cannot enter. |
| E3-S2 | As a player, I want one objective at a time in the top edge pill, with a world arrow. | Must | `CampaignService` publishes `Objective` and `ObjectiveProgress` attributes on the state folder; the HUD uses the existing `trophy` slot; `PathArrows` points to the current `Objetivo`. |
| E3-S3 | As a player, I want objectives of type chegar, pegar, usar, resistir. | Must | Each type works on the Act 1 objectives: lanterna (pegar), rádio (usar), cantina door (usar + resistir 45 s), manivela (pegar), gerador (usar), exit zone (chegar). A carried item drops where its carrier goes down. |
| E3-S4 | As a player, I want the Act 1 finale: 60 s build, three waves (3×, 10×, 18× the number of player bears) with 30 s breaks, then the back gate opens. | Must | Reuses `WaveService` wave release, `WaveMix` and the 30-body cap; `CampaignService` starts it from the generator objective; Pronto skips the build. |
| E3-S5 | As a player, I want the cantina climax: alarm, 30 s build, continuous hordes until the bar fills. | Must | Triggered only by the button; no defeat by timer; hordes from the two `onda` points every 12 s (4 + 2 per bear). |
| E3-S6 | As a player, I want rest rooms to refill energy and open the shop. | Must | Energy to 100 on door close; shop desk works only inside rest rooms and during finale build/breaks. |
| E3-S7 | As a player, I want to restart from the last rest room after a defeat, with the R$ and weapons I had when I entered it. | Must | Checkpoint snapshot taken on door close; "Tentar de novo" restores it; Lune test on the snapshot/restore rule. |
| E3-S8 | As a player, I want the act to end with a Vitória screen showing stats. | Should | Central modal (allowed) with zombies dispersed, teammates saved, time, R$ earned; button to replay the act. |

### E15 — UI audit and control layout (Cleber, 23 Dec 2026, 17:54 BRT) — starts in phase 2

Dedicated UI/UX workstream. Today the jump and shoot buttons overlap. The next build must be fully polished, with no overlapping controls. This is not deferred to phase 6.

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E15-S1 | As a developer, I want an inventory of every on-screen control with its measured rectangle, starting with jump vs shoot, then hotbar, build, shop, functions (roles), pause, thumbstick, jump button and the other Roblox default controls (menu, chat, player list, backpack), plus drawers, captions and progress bars. | Must | Table of each control: name, owner (game or Roblox), ScreenGui, and `AbsolutePosition`/`AbsoluteSize` in play, for each device preset. The jump/shoot overlap is reproduced and its cause recorded before any fix. |
| E15-S2 | As a touch player, I want Atirar and Pular as separate buttons that never overlap. | Must | Atirar sits left of the live Roblox `JumpButton` (read from `PlayerGui.TouchGui`, insets converted), with at least 12 px gap between their rectangles; neither covers the other in any state (combat, build, rest room, downed, menus closed). Layout re-fits when `TouchGui` appears and when `PreferredInput` changes. |
| E15-S3 | As a player, I want no two controls that can be visible at the same time to overlap. | Must | Automatic check compares every pair of visible interactive controls (including Roblox default touch controls) and fails on any intersection; run for every gameplay state pair (hotbar + fire/jump, open drawer + hotbar, teammate list + top-right buttons, toast + objective pill, spectate buttons + hotbar). |
| E15-S4 | As a kid on a phone or tablet, I want big, well-spaced buttons. | Must | Every touch target ≥ 44 px on its shorter side, 48 px preferred; at least 8 px gap between neighbouring controls. Includes the top-right Construir, Loja, Funções, Pausa buttons (today 30 px tall on short screens, 34 px otherwise) and hotbar slots (today 40 px on short screens). |
| E15-S5 | As a phone player, I want controls clear of the notch, top bar and home indicator. | Must | Interactive UI in a `ScreenGui` with `ScreenInsets = CoreUISafeInsets`; measured from the ScreenGui's own `AbsoluteSize`; nothing clipped on notched phone presets in landscape. `StarterGui.ScreenOrientation = LandscapeSensor`. |
| E15-S6 | As a touch player, I want all 5 hotbar slots reachable. | Must | The game's own hotbar shows all 5 slots on phone and tablet (the default Roblox backpack shows only 3 on touch), selectable by tap; no slot hidden or covered. |
| E15-S7 | As a player, the layout fits phone, tablet, desktop and gamepad. | Must | Captures plus measured rectangles for small phone (~667 × 375), phone (~780–850 × 360–390), tablet (1024 × 768), desktop, and gamepad. Layout chosen from `UserInputService.PreferredInput`; switching touch → gamepad → mouse without respawning keeps controls correct. |
| E15-S8 | As a gamepad player, I can reach every button and never get stuck in a menu. | Must | Controller-only session: every menu and drawer reachable by focus, focus kept inside open menus, focus cleared on close so jump and attack work again; button glyphs match the controller. |
| E15-S9 | As a player, the UI rules stay: Portuguese only and nothing in the center during gameplay. | Must | All labels Portuguese from `Strings.luau`; forbidden-zone test (E11-S1) passes; only Fim de jogo, Vitória and Pausa use a center modal. |
| E15-S10 | As a reviewer, I want UI evidence saved with the playtest. | Must | Captures and the measured-rectangle table for each device saved in the playtest evidence folder and linked from the PR; overlaps reported as measured, not inferred from a screenshot alone. |

**E15 gate:** zero overlapping controls on every device preset and gameplay state, targets ≥ 44 px, safe areas respected. Required before the Act 1 test build goes to Cleber.

**Phase 2 gate:** you can start, traverse and finish Act 1 with 1 and with 5 players in Studio, with no softlock, and E15-S1 and E15-S2 are done (jump and shoot separated).

---

## Phase 3 — Rules core

### E4 — Downed, rescue, out, defeat (D3)

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E4-S1 | As a player at 0 energy, I sit down dazed instead of losing a life. (D3) | Must | `PlayerState` uses a pure `DownedRule` with states Standing/Downed/Out. Lune test: health 0 → Downed. `LivesRule` is no longer called in campaign mode. |
| E4-S2 | As a teammate, I can lift a downed bear by holding the interact button for 2.5 s within 6 studs. | Must | Release resets progress; bear returns at 50; progress bar sits above the hotbar, not in the center; Lune test for timing. |
| E4-S3 | As a downed bear, I go Out after 40 s without help or 30 more damage. | Must | Timer shown on my row in the teammate list; Lune tests for both paths. |
| E4-S4 | As an Out bear, I watch a teammate and wake up in a rescue bed in the next rest room. | Must | Spectate camera follows a teammate, switchable from edge buttons; bed appears on door close; holding 3 s wakes me with 50 energy. |
| E4-S5 | As a group, we lose the chapter when every bear is Downed or Out at once. | Must | Lune test: all down → Lost; Fim de jogo modal with "Tentar de novo" and "Voltar ao início do ato". |
| E4-S6 | As a solo player, I get one automatic get-up per chapter; the second fall loses the chapter. (D3, D7) | Must | Lune test for both falls; counter resets at each rest room. |
| E4-S7 | As a player, zombies stop hitting me after 2 hits while I am downed. | Should | Combined with the existing 0.4 s hit gate. |

### E5 — Pacing director v1

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E5-S1 | As a developer, I want `DirectorRule` as a pure module with the intensity math and phases from scope §6. | Must | Lune tests: damage, downed, nearby kills raise intensity; no decay while attacked within 3 s; BuildUp → Peak at ≥ 70 → Fade after 4 s → Relax when < 35 and no zombie within 30 studs (or 20 s) → BuildUp after 25 s or 120 studs of progress. |
| E5-S2 | As a player, I meet wanderers spawned out of sight. | Must | Density 1 per 1 500 studs², max 12; spawn point has no raycast line to any bear's head and is 40–120 studs from the nearest bear; never within 60 studs of an occupied rest room. |
| E5-S3 | As a player, hordes come from behind every 100–160 s during build-up. | Must | Size 6 + 2 per extra bear (max 16); spawn points behind the last bear by `Marco` distance; 30-body cap and 2/s pop-in respected. |
| E5-S4 | As a developer, I want a director log for playtests. | Should | Server prints phase changes and spawns when `DebugDiretor` attribute is true; counts peaks and relaxes per chapter (success criterion S6). |
| E5-S5 | As a player, the director picks which item points are filled and adds a juice box when the group is low. | Should | 50% of `PontoItem` filled per chapter; one juice box if average energy < 40 for 20 s. |
| E5-S6 | As a player, the map changes a little between runs. | Could | One option picked per `Variante` at chapter start. |
| E5-S7 | As a developer, the director runs at 4 Hz on Heartbeat with no per-tick allocations. | Must | MicroProfiler label `Director`; reuse buffers; under 0.5 ms per tick with 5 bears and 30 zombies. |

### E6 — Items

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E6-S1 | As a player, I have a 5-slot hotbar: melee, ranged, big heal, small heal, throwable. | Must | Extends the current hotbar in `HudSlots`; stays on the bottom edge; existing HUD tests updated. |
| E6-S2 | As a player, I can use a kit de curativos on myself or a teammate (+60, 3 s still). | Must | Server-validated; cancel on move; price R$ 60. |
| E6-S3 | As a player, I can drink a suco de caixinha (+20, 1 s, can walk). | Must | Price R$ 25; spawns at item points. |
| E6-S4 | As a player, I can throw an apito luminoso that pulls common zombies for 6 s. | Must | Radius 30; does not pull the King. |
| E6-S5 | As a player, I can throw a bomba de espuma that slows zombies to 40% for 8 s. | Should | Radius 12; foam is a soft white/blue effect. |
| E6-S6 | As a player, I can throw a pote de gosma azul that marks a zombie for 6 s. | Could | Commons target the marked zombie. |
| E6-S7 | As a player, I can buy one Despertador to wake an Out teammate on the spot. (D3) | Should | Max 1 per bear; price R$ 80; 3 s hold. |
| E6-S8 | As a player, I carry the lanterna grande after picking it up in chapter 1. | Should | Toggle on/off; lights dark areas. |

### E7 — Economy and save

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E7-S1 | As a player, I earn R$ per chapter (60), per finale wave (40/80/140), per act (200) and once for the campaign (1 000). | Must | Values in `Balance`; everyone connected gets chapter/act pay, including Out bears; Lune test of the payout table. |
| E7-S2 | As a player, my R$, weapons and furthest act are saved. | Must | `CampaignStore` per ADR-004: DataStore `CampanhaV1`, key `u_<UserId>`, schema field, retry with backoff, save on door close, act end, leave, `BindToClose`; mocked-store test. |
| E7-S3 | As a player, shop texts show the real price from `Balance`. | Must | Fixes "Comprar balas R$40" vs price 10 (scope conflict C9); no hard-coded prices in `Strings`. |
| E7-S4 | As a player, I do not see the mystery crate in the campaign. | Must | `MysteryCrate` disabled in campaign mode (conflict C8). |

**Phase 3 gate:** automated rule tests (downed at 0, everyone down → end, director phases, payouts, save) pass; solo and 2+ player playtests pass.

---

## Phase 4 — Characters (specials out of scope)

### E8 — The five bears (D6)

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E8-S1 | As a player, I pick one of five bears at the start of an act; two players cannot pick the same bear. (D6) | Must | Picker in the left drawer, not center; late joiners get a free bear. |
| E8-S2 | As Téo (Construtor), I keep double personal chests and build 25% faster. (D6) | Must | Values in `Balance`; existing Builder perk preserved. |
| E8-S3 | As Lia (Médica), I take 15% less damage, revive in 1.6 s, and my kits heal +20 more. (D6) | Must | Existing Medic perk preserved. |
| E8-S4 | As Bento (Atirador), I deal +10% gun damage and reload 15% faster. (D6) | Must | Existing Shooter perk preserved. |
| E8-S5 | As Nina (Exploradora), chests and items within 40 studs are outlined for 8 s every 20 s, and I use objectives 30% faster. (D6) | Must | Outline uses `Highlight`, client-only. |
| E8-S6 | As Dudu (Distração), my whistle (30 s cooldown) pulls commons within 30 studs for 4 s, and I revive downed teammates in half the time. (D6) | Must | Server-validated cooldown. |
| E8-S7 | As a player, each bear looks original and readable at a distance. (D6) | Must | Original bear models in school red/white/black with one accessory each; content audit signed off; free audited assets only, listed in `docs/campanha-assets.md`. |
| E8-S8 | As a player, I see teammates' outlines through walls in their colour. | Should | `Highlight` outline only, `AlwaysOnTop`. |
| E8-S9 | As a solo player, I can bring up to 2 computer bear allies. (D7) | Could | Allies follow, fight, revive; never carry objective items or count toward wave quotas. |

### E9 — Mild specials (D2) — Won't (now): rejected / out of scope

Cleber's 17:56 BRT correction: the bears are the players, the enemies are zombies, and the three existing types stay as designed today (Zumbi, Zumbi de lava, Zumbi rei). The proposed specials are not approved and are not built unless Cleber approves them later. The stories below are kept only as a record; none is planned work.

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E9-S1 | Shared "soft special" framework. (D2) | Won't (now) | Out of scope (17:56 correction). |
| E9-S2 | Zumbi Balão in Act 1 chapter 3. (D2) | Won't (now) | Out of scope (17:56 correction). |
| E9-S3 | Zumbi Laçador in Act 2. (D2) | Won't (now) | Out of scope (17:56 correction). |
| E9-S4 | Zumbi Saltitante in Act 2. (D2) | Won't (now) | Out of scope (17:56 correction). |
| E9-S5 | Zumbi Trator and Zumbi Gosma in Act 3. (D2) | Won't (now) | Out of scope (17:56 correction). |
| E9-S6 | Zumbi Carona and Zumbi Sonolento in Act 4. (D2) | Won't (now) | Out of scope (17:56 correction). |
| E9-S7 | Age-band audit per special. (D2) | Won't (now) | Out of scope (17:56 correction). |

**Phase 4 gate:** visual and age-band audit of the five bears; enemies are still only the three existing zombie types.

---

## Phase 5 — Acts 2 to 5 (D4)

### E10 — Act maps and finales

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E10-S1 | As a player, I play Act 2 "O Bairro" (street, square with fountain climax, church bell finale). (D4) | Must | Uses Pinheiral city streets; finale = resist until the bell stops (three waves). |
| E10-S2 | As a player, I play Act 3 "A Chuva de Névoa" (parking lot, store alarm climax, battery collection finale). (D4) | Must | Collection finale: carry 6 batteries to the radio under waves. |
| E10-S3 | As a player, I play Act 4 "O Caminho de Volta" (bakery, dark alley, mansion traversal finale). (D4) | Must | Traversal finale reaches the exit with the map item. |
| E10-S4 | As a player, I play Act 5 "A Estação" (avenue, platform breakers climax, lighthouse finale until dawn, board the bus). (D4) | Must | Campaign Vitória with 1 000 bonus; optional 8 s bus cutscene with skip. |
| E10-S5 | As a player, the mist gets denser and the night darker act by act, while everything stays readable. | Should | Lighting/Atmosphere preset per act; readability checked in screenshots. |
| E10-S6 | As a developer, every act passes the tag check and a 5-player performance run. | Must | ≥ 50 fps desktop, ≥ 30 fps mid phone, 30 active zombies, 5 players. |
| E10-S7 | As a player, damage scales by act (acts 1–2 wave-1 column, 3–4 wave-2, 5 wave-3). | Must | Values in `Balance`; Lune test. |

**Phase 5 gate:** playtest per act; performance with 30 active zombies and 5 players.

---

## Phase 6 — Interface and story (D5)

### E11 — Edge HUD for the campaign

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E11-S1 | As a developer, I want an automatic "forbidden zone" test in `HudSlots`. | Must | Lune test fails if any gameplay slot overlaps the middle third between 20% and 80% height at phone, tablet and desktop sizes. |
| E11-S2 | As a player, I see a teammate list on the right edge (bear, name, energy, state, downed timer). | Must | Up to 5 rows; scales on phone; no overlap with the top-right buttons. |
| E11-S3 | Small special warning icon on the right edge. (D2) | Won't (now) | Out of scope: specials rejected by the 17:56 correction. |
| E11-S4 | As a player, the "lives" slot becomes "Energia" in campaign mode (D3 working default). (D3) | Must | Strings and slot updated; old lives tests replaced. |
| E11-S5 | As a mobile player, touch targets are ≥ 44 px (48 px preferred) with 8 px spacing, nothing under the thumbstick. | Must | Covered by E15; device emulator captures and measured rectangles on small phone, phone, tablet, desktop and gamepad. |

### E12 — Story delivery (D5)

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E12-S1 | As a player, I see an act card at the top-left for 4 s. (D5) | Must | Never central; slides in and out with TweenService. |
| E12-S2 | As a player, I read Seu Tobias's radio messages in the objective pill with a beep. (D5) | Must | ≤ 90 characters; all lines original and listed in `Strings`. |
| E12-S3 | As a player, I read short bear lines at the bottom-left. (D5, D6) | Should | ≤ 60 characters, 3–4 s, never two at once, rate-limited. |
| E12-S4 | As a player, the act Vitória screen shows stats. | Must | Zombies dispersed, teammates saved, time, R$. |
| E12-S5 | As a player, I never see English. | Must | `en` table removed from `Strings.luau` (conflict C10); test that every key has a Portuguese value. |
| E12-S6 | As a player, defeated zombies turn into light-blue mist instead of grey cubes. | Should | Client-side particle burst, pooled; ≤ 0.6 s. |

**Phase 6 gate:** UX audit: nothing in the center during play; Portuguese only; phone and controller. The control-overlap fix itself is E15 and is done from phase 2, not deferred here.

---

## Phase 7 — Polish and balance

### E13 — Tuning

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E13-S1 | As a group of 2, we beat Act 1 in at most 2 tries on Normal. | Must | Success criterion S4 measured in at least 3 playtests. |
| E13-S2 | As a player, each act takes 15–30 minutes. | Must | Success criterion S3 measured. |
| E13-S3 | As a player, at least 70% of downs are rescued in co-op. | Should | Server counter (S5); tune downed timer, revive time, zombie interest. |
| E13-S4 | As a player, camera feel matches scope §11 (zoom 6–18, FOV 70, small rare shakes, no dark screen). | Should | Checked in a recorded session. |
| E13-S5 | As a younger player, I can pick an Easy difficulty. | Could | Hordes −30%, damage −30%. |
| E13-S6 | As a returning player, I can replay any finished act. | Could | Act select in the start rest room. |

**Phase 7 gate:** full campaign playtest.

---

## Phase 8 — Audit, PR, merge, publish (D10)

### E14 — Release

| ID | Story | Priority | Acceptance criteria |
| --- | --- | --- | --- |
| E14-S1 | As a player, I travel between acts without losing progress. | Must | Five Places in the Experience; `PlaceId → ActId` table filled; teleport after act Vitória; progress read from `CampaignStore` on arrival (ADR-001, ADR-004). |
| E14-S2 | As the owner, I flip `Config.Mode` to `"campanha"` on `main`. | Must | Only after the phase 3 gate passed and Cleber approves. **Done 2026-12-24** (Cleber approved): default is `"campanha"`; Studio `GameMode` attribute still overrides (ADR-005). |
| E14-S3 | As a developer, I remove the defense-only loop after the flip. | Should | Delete code only used by `"defesa"` (yard night, church-in-school-place, lives) in a separate cleanup PR. |
| E14-S4 | As the owner, the `.rbxlx` build is verified against `src/`. | Must | `tools/build.sh` output matches; code review done. |
| E14-S5 | As the owner, content and originality audit passes before publishing. | Must | No names, characters, maps, dialogue, art or sounds from Left 4 Dead; no paid assets; asset list complete. |
| E14-S6 | As the owner, public publishing eligibility is resolved. (D10) | Must | Creator Hub publishing permissions fixed on the owner account; until then the build stays verified but unpublished. |
| E14-S7 | As a family, Cleber and family co-op testers (ages 9–14) play the full campaign before it goes public. | Must | Human test recorded. |
| E14-S8 | As a player, a timed survival mode exists after the campaign. (D9) | Won't (now) | Only reconsidered after release. |
| E14-S9 | As a player, I play Versus against other players. (D9) | Won't (now) | Out by the 12 Dec scope. |
