# Decisions

Architecture decision records (ADRs) for engineering choices, and the product decisions for the campaign rebuild.

Status values:
- **Accepted**: an engineering decision made inside the agreed scope. It can be reversed by a later ADR.
- **Proposed, awaiting Cleber**: a product decision Cleber has not answered and that is not being used as a working choice.
- **Working default until Cleber's test** ("padrão de trabalho até o teste do Cleber"): on 23 Dec 2026 at 18:38 BRT Cleber asked development to continue in iteration cycles without stopping to ask him, until one complete epic is ready for him to test. The plan's recommendation is used as the working choice. **This is not approval.** Cleber can change it when he tests.
- **Rejected / out of scope**: ruled out by a correction from Cleber.
- **Superseded**: replaced by a later record (linked).

Corrections from Cleber (voice, 23 Dec 2026):
- **17:54 BRT:** the jump and shoot buttons overlap today; the next build's UI must be fully polished, with no overlapping controls (scope §10.3, backlog epic E15).
- **17:56 BRT:** the bears are the players (and any bear allies), never the enemies. The enemies are zombies, and the three existing types stay exactly as designed today: Zumbi, Zumbi de lava, Zumbi rei. The proposed special zombies are not approved (D2).
- **18:38 BRT:** continue in iteration cycles until one complete epic is ready for Cleber to test. D1 and D3 to D8 use the plan's recommendations as working defaults. The plan itself is not marked approved.

Source for the campaign rebuild: the 23 Dec 2026 analysis and plan (Part B), and [`campanha-scope.md`](campanha-scope.md).

---

## Engineering decisions (ADRs)

### ADR-001 — One Place per act, built from one Rojo project

- **Date:** 2026-12-23
- **Status:** Accepted
- **Context:** The plan recommends one Experience with one Place per act. The 12 Dec scope wanted one Place per defend site, but the code today builds the school and the church in the same place (`Balance.ChurchOrigin`). `TeleportService` does not work in Studio, and public publishing is currently blocked by the creator tier, so a design that needs teleports to test would stall phases 2 to 7.
- **Decision:** One Experience. At launch, five Places, one per act; the chapters of an act live in the same map, linked by rest rooms. All Places are built from the **same** `default.project.json` and the same `src/`. A server-side `ActId` (Workspace attribute, with a `PlaceId → ActId` table in `src/shared/Campaign/Acts.luau` for published Places) picks which act builder runs. In Studio, setting the attribute is enough to test any act without teleports.
- **Alternatives:** (a) One Place holding all 15 chapters: simplest to test, but memory and streaming grow with every act, and a 5-act map is heavy for phones. (b) One Place per chapter: 15 teleports per run, more loading screens than a 20–30 minute session can take.
- **Consequences:** Phase 2 to 7 can be built and played fully in Studio. Teleport between acts (and the data it needs, ADR-004) is only wired in phase 8, once publishing works. The same build artifact is uploaded to five Places.

### ADR-002 — Pacing director as a pure rules module plus a thin server service

- **Date:** 2026-12-23
- **Status:** Accepted
- **Context:** The director decides when and where zombies appear (build-up, peak, fade, relax). Its numbers will change a lot during playtests, and the repo already tests pure rules headlessly with Lune (`tests/lives.luau` → `LivesRule`, `HudSlots`).
- **Decision:** Split the director in two:
  - `src/shared/Campaign/DirectorRule.luau`: pure, `--!strict`, no DataModel access. Input: a snapshot (per-bear intensity events, progress distance, alive counts, time). Output: the next phase and a list of spawn requests (`{ kind, count, area }`). All numbers come from `Balance`/`Campaign` config.
  - `src/server/Campaign/DirectorService.luau`: runs on `Heartbeat` at **4 Hz** (accumulated dt), builds the snapshot, calls the rule, and turns requests into spawns through the existing `ZombieService` (which keeps the 30-body cap and the off-screen queue). Picks spawn points by tag (`PontoZumbi`), distance, and a head-height raycast.
- **Alternatives:** One stateful service mixing logic and spawning (harder to test, every tweak needs Studio). A behaviour-tree library (more than this needs).
- **Consequences:** Phase timing, intensity math and population limits get Lune tests. The service stays small. Clients never see the director phase; it is server-only (nothing about it is replicated).

### ADR-003 — Chapter and run state live in one server-authoritative CampaignService

- **Date:** 2026-12-23
- **Status:** Accepted
- **Context:** Today `WaveService` owns the night (phase, wave, site) and publishes it through a `ReplicatedStorage` folder named by `Names.State`. The campaign adds acts, chapters, objectives, rest rooms, and checkpoints.
- **Decision:**
  - `src/server/Campaign/CampaignService.luau` owns the run: `actId`, `chapter`, `objectiveId`, `objectiveProgress`, chapter state (`Resting`, `Traversal`, `Climax`, `Finale`, `Won`, `Lost`), and the checkpoint snapshot (each bear's R$, weapons, ammo when the rest room door closed).
  - The state machine itself is a pure module, `src/shared/Campaign/ChapterRule.luau`, tested in Lune like `LivesRule`.
  - Clients read a **read-only mirror** as attributes on the existing state folder (`ReplicatedStorage.<Names.State>`): `Act`, `Chapter`, `Objective`, `ObjectiveProgress`, `ChapterState`. No new RemoteFunction for reading state.
  - Player actions (use objective, close door, revive, wake) go through the existing `DefenseAction` remote and `RemoteActions` dispatcher, validated on the server (distance, state, rate limit).
  - Per-bear state (`Standing`, `Downed`, `Out`, downed timer) stays in `PlayerState`, replacing the lives fields in campaign mode (D3 is a working default until Cleber's test).
- **Alternatives:** Extending `WaveService` (it is already 480 lines and built around three waves per site). State in client-visible ValueObjects written by many systems (no single owner).
- **Consequences:** `WaveService` becomes the finale-wave runner, called by `CampaignService`. One owner per piece of state, and one place to look when a chapter does not end.

### ADR-004 — Campaign progress saved per player in a DataStore keyed by UserId

- **Date:** 2026-12-23
- **Status:** Accepted
- **Context:** Acts are separate Places (ADR-001) and sessions are 20–30 minutes, so R$, bought weapons and the furthest act reached must survive leaving and teleporting. Teleport data sent by the client cannot be trusted. Only `WeekService` uses a DataStore today.
- **Decision:** A `CampaignStore` module saves `{ schema, coins, owned, ammo, actUnlocked, campaignDone }` in a DataStore named `CampanhaV1`, key `u_<UserId>` (one player per key, so a deletion request can remove exactly that key). Load on join, save on rest room door close, on act end, on leave, and in `BindToClose`, with retry and backoff. Mid-chapter state is not saved: leaving mid-chapter returns to the last rest room checkpoint. Between acts the server reads the store, not teleport data.
- **Alternatives:** Teleport data only (forgeable, lost on crash). No save (a 2-hour campaign in one sitting does not fit the audience).
- **Consequences:** Needs Studio API access enabled for local tests, a schema version from day one, and a test with a mocked store. Phase 3 delivers the module; phase 8 wires cross-place loading.

### ADR-005 — A mode flag keeps the current defense game playable during the rebuild

- **Date:** 2026-12-23
- **Status:** Accepted
- **Context:** The rebuild replaces the core loop, but `main` is the playable (and once published, public) game. Phases 2 to 7 take weeks.
- **Decision:** `Config.Mode = "defesa" | "campanha"` in `src/shared/Config.luau`, default `"defesa"` on `main`. `init.server.luau` starts `WaveService` + city/school builders for `"defesa"`, and `CampaignService` + the act builder for `"campanha"`. Campaign code lives in new folders (`src/server/Campaign`, `src/shared/Campaign`, `src/client/Campaign`) and reuses shared systems (combat, build, shop, zombie, player state, HUD slots). The default flips to `"campanha"` only after Act 1 passes the phase 3 gate and Cleber approves. The defense-only code is deleted in a later cleanup PR, not left in parallel forever.
- **Alternatives:** A long-lived rebuild branch (merge pain with every fix on `main`). Replace in place (no playable build for weeks).
- **Consequences:** Every campaign PR can merge to `main` without changing what players get. Two loops coexist for a while; the cleanup PR is a backlog item (E14-S3).
- **Update (2026-12-24):** With Cleber's approval, the committed default flipped to `"campanha"` (E14-S2): live servers now launch Act 1 ("A Escola"). In Studio only, the Workspace attribute `GameMode` still overrides it, so `GameMode = "defesa"` still forces the defense game for a playtest; live servers ignore the attribute. There is no in-game mode selector. The defense code stays until E14-S3.

### ADR-006 — Map content uses CollectionService tags and attributes as the contract

- **Date:** 2026-12-23
- **Status:** Accepted
- **Context:** The director, chapter logic and item spawner all need to know where rest rooms, spawn points, item points, objectives and progress markers are. The greybox is code-built now and may be hand-built in Studio later.
- **Decision:** The tags and attributes listed in `campanha-scope.md` §12.2 (`SalaDescanso`, `PortaDescanso`, `Marco`, `PontoZumbi`, `PontoItem`, `Objetivo`, `Variante`, `ZonaSaida`) are the only contract between map and logic. Builders apply the tags in code. Names live in `src/shared/Campaign/Names.luau`. One manager per tag on the server; clients handle streamed-in and streamed-out instances.
- **Alternatives:** Hard-coded positions in `Balance` (what `EdgeSpawns` does today; does not scale to 15 chapters).
- **Consequences:** A map can change without touching logic. A Lune or Studio check validates that each chapter has the required tags.

### ADR-007 — Progress along a chapter uses placed distance markers, not live pathfinding

- **Date:** 2026-12-23
- **Status:** Accepted
- **Context:** The director needs "who is ahead, who is behind, how far has the group moved" several times per second for up to 5 bears.
- **Decision:** Each chapter places `Marco` parts every ~24 studs along the main route with a `Distancia` attribute. A bear's progress is the `Distancia` of the nearest marker (checked at 4 Hz). Horde spawns prefer points whose nearest marker is behind the last bear.
- **Alternatives:** `PathfindingService` per bear per tick (costly, noisy on open maps).
- **Consequences:** Cheap and predictable. Level builders must place markers; the tag check in ADR-006 enforces it.

---

## Product decisions (plan section B.14)

None of these is approved by Cleber. Each shows the plan's recommendation. D1 and D3 to D8 are **working defaults until Cleber's test** (18:38 BRT). D2 is **rejected / out of scope** (17:56 BRT). D9 and D10 stay **Proposed, awaiting Cleber**. Work that depends on one is marked (Dn) in [`campanha-scope.md`](campanha-scope.md) and in the backlog.

### D1 — Approve the plan and replace the 12 Dec locked rules

- **Status:** Working default until Cleber's test ("padrão de trabalho até o teste do Cleber"). Not approved.
- **Question:** Approve the plan, and confirm that the chapter campaign replaces the 12 Dec locked rules (exactly three waves per place, three zombie types only, win a place by killing every zombie)?
- **Recommendation:** Approve. Keep three waves inside each act finale so the spirit of the locked rule stays, and keep the three base zombies.
- **Working choice:** The chapter campaign is built as the plan recommends, with three waves inside each act finale. The "three zombie types only" rule is **kept**: per the 17:56 correction, the enemies stay Zumbi, Zumbi de lava and Zumbi rei. The 12 Dec rules still apply to the defense game on `main` (`Config.Mode = "defesa"`, ADR-005).
- **Blocks:** nothing while it is the working default; Cleber confirms or changes it at the Act 1 test.

### D2 — Mild special zombies

- **Status:** Rejected / out of scope, by Cleber's correction of 23 Dec 2026, 17:56 BRT.
- **Question:** Approve mild special zombies (pull, knock down, separate, slime, divert), which the old scope left out for the age band?
- **Recommendation (plan):** Approve the mild versions: warning sound 3 s before, auto-release, no one-hit downs, never a dark screen, one new special per act.
- **Outcome:** Cleber said the bears are the players, the enemies are zombies, and the three existing types stay as designed today (Zumbi, Zumbi de lava, Zumbi rei). The proposed specials (Zumbi Balão, Zumbi Laçador, Zumbi Saltitante, Zumbi Trator, Zumbi Gosma, Zumbi Carona, Zumbi Sonolento) are not approved and are out of scope unless Cleber approves them later. Their description stays in scope §4.2 only as a record marked "não aprovado / fora do escopo".
- **Blocks:** nothing. Backlog epic E9 is Won't (now).

### D3 — Replace 3 lives with downed, rescue, out

- **Status:** Working default until Cleber's test ("padrão de trabalho até o teste do Cleber"). Not approved. Applies to campaign mode only; the defense game keeps 3 lives.
- **Question:** Replace the current 3 lives with automatic return by "downed → teammate rescue → out until the next rest room", with defeat when everyone is down?
- **Recommendation:** Approve, with the solo rule of one automatic get-up per chapter (§9.4) so solo players are not punished harder than today.
- **Blocks:** nothing while it is the working default; Cleber confirms or changes it at the Act 1 test.

### D4 — Campaign size

- **Status:** Working default until Cleber's test ("padrão de trabalho até o teste do Cleber"). Not approved.
- **Question:** 5 acts with 3 to 4 chapters each, starting with a complete Act 1? Or fewer acts at first?
- **Recommendation:** 5 acts × 3 chapters (15 total), and build and playtest Act 1 fully before starting Act 2. Only continue if Act 1 is fun.
- **Blocks:** nothing while it is the working default. Acts 2 to 5 start only after Cleber tests the complete Act 1.

### D5 — Story and names

- **Status:** Working default until Cleber's test ("padrão de trabalho até o teste do Cleber"). Not approved.
- **Question:** Approve "A Última Noite em Pinheiral", the mist that makes everyone sleepwalk, and the ending where sleepwalkers wake at dawn?
- **Recommendation:** Approve.
- **Blocks:** nothing while it is the working default. Act 1 story text is part of the first complete playable epic.

### D6 — The five bears

- **Status:** Working default until Cleber's test ("padrão de trabalho até o teste do Cleber"). Not approved. Bears are only the players and bear allies, never enemies (17:56 correction).
- **Question:** Approve the five bears (Téo, Lia, Bento, Nina, Dudu) and the two new roles (Explorer, Distraction)?
- **Recommendation:** Approve. Roles stay small bonuses, never exclusive.
- **Blocks:** nothing while it is the working default.

### D7 — Computer-controlled bear allies

- **Status:** Working default until Cleber's test ("padrão de trabalho até o teste do Cleber"). Not approved. Working choice: optional; ship the solo rule first.
- **Question:** Add bear allies controlled by the computer when players are missing?
- **Recommendation:** Optional. Ship the solo rule first (§9.4); add allies only if solo playtests show frustration.
- **Blocks:** nothing in phases 2–3; an optional epic later.

### D8 — Player count

- **Status:** Working default until Cleber's test ("padrão de trabalho até o teste do Cleber"). Not approved. Working choice: keep 1 to 5 players and the server cap of 5.
- **Question:** Keep 1 to 5 players (the reference game uses 4) and the cap of 5 per server?
- **Recommendation:** Keep 1–5 and the server cap of 5 (already in code: `Balance.ServerCap`, `MaxPlayers = 5`).
- **Blocks:** nothing (current behaviour).

### D9 — Extra modes

- **Status:** Proposed, awaiting Cleber
- **Question:** After the campaign, consider a timed survival mode? Does Versus/PvP stay out, like in the old scope?
- **Recommendation:** Keep Versus/PvP out. Consider a survival mode only after the campaign ships.
- **Blocks:** nothing now.

### D10 — Public publishing eligibility

- **Status:** Proposed, awaiting Cleber
- **Question:** Who checks and fixes public publishing eligibility on the owner account? Today Roblox refuses with "Public publish not allowed by creator tier."
- **Recommendation:** Cleber (account owner) checks the publishing permissions in Creator Hub and finds which requirement is missing. Until then, all testing stays in Studio.
- **Blocks:** phase 8 publishing only.
