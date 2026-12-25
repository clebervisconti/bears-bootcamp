> **Historical, 2026-12-23.** The campaign design in [`campanha-scope.md`](campanha-scope.md) is the new design document. This file stays as the record of the 12 Dec meeting rules. Its locked rules still apply to the defense game on `main` (`Config.Mode = "defesa"`). For the campaign, D1 is a working default until Cleber's test, not an approval ([`DECISIONS.md`](DECISIONS.md)); the three zombie types stay as designed today (Cleber, 23 Dec 2026, 17:56).

# Bears Bootcamp — Zombie defense scope

**For:** Cleber Visconti  
**From:** the meeting with Lorenzo and his friends, 12 December 2026 (America/Sao_Paulo)  
**Build this.** School roleplay missions and Capture the Flag are no longer the game.  
**History:** [`locked-decisions.md`](locked-decisions.md) stays as the record of the earlier call. Where that file and this one disagree, this meeting wins.

Two Studio facts sit next to the meeting rules and do not change them:

- One Roblox **Experience**, and one **Place** per defend site (school, church, parking lot, each later site, mansion).
- The first Lorenzo test is Studio **Play**, then **Server and Clients**, for 1–5 players. That test happens before any public publish.

Numbers marked **Recommendation** were not spoken in the meeting. Locked rows are the meeting.

Player-facing text is always Portuguese and English. The world stays Maple Bear Alto de Pinheiros (Leopoldina): red, white, black, recognizable, not photoreal. Inspired by the campus, not a copy of the school’s name, logo, or branding. Photos stay private reference. Open source on Origin and public GitHub is unchanged, and it comes after a dad-and-son build Cleber and Lorenzo can play.

Rockbot Designer is a later pass. This doc ends with the asset list. No art is generated here.

**Locked 2026-12-12:** after the school, the church, parking lot, middle sites, and mansion are generic neighborhood places, not real buildings Lorenzo would recognize. The school Place stays the recognizable Leopoldina-inspired campus.

**Locked 2026-12-13:** the waves use three zombie types only. Basic is **Zombie** (Zumbi). Second is **Lava Zombie** (Zumbi de lava). Third is **King Zombie** (Zumbi rei). They spawn far from the place or house, from different places, and walk in to conquer it.

| Wave | Mix |
| --- | --- |
| 1 | Mostly basic Zombie |
| 2 | 80% Zombie, 20% Lava Zombie |
| 3 | 70% Zombie, 20% Lava Zombie, 10% King Zombie |

**Set 2026-12-13 for the first city playtest (guess, confirm with Cleber):** wave 1 is 90% Zombie and 10% Lava Zombie, because Cleber asked for "some lava" on wave 1. Lava Zombie: faster (13), 70 health, glows orange. King Zombie: slow (9), 220 health, crown, knocks players back, cannot be stunned. Zombies only attack players and cover, never each other. The defended school sits in the middle of the city of Pinheiral; zombies spawn on the ring road about 290 to 350 studs away, from eight directions.

This replaces the earlier five-type wave mix (Shambler, Runner, Batter, Breaker, Brute). Wave size is unchanged: 5×, 10×, then 30× the player count.

---

## 1. What changed

The earlier lock was school roleplay missions plus Capture the Flag, parties of 2–4, and public matchmaking with strangers. That is the old mode.

The game is now a **night zombie-defense campaign** for ages **9 to 14**. One to five players hold a place, build cover, and buy weapons from a shop inside that place. They clear the school, then a church, then a parking lot, then several more neighborhood sites, and they finish at a mansion.

What stays:

- Bilingual UI and game text (Portuguese and English).
- Leopoldina colors and a recognizable school, not a photoreal copy, and not official Maple Bear branding.
- Dad and Lorenzo get a playable build before any public Roblox publish.
- Open source later, on Origin and public GitHub.
- MVP first: the first playable thing is the school, not the whole campaign.

Where older research conflicts with the meeting, the meeting stays. The conflicts are named in section 7. The important ones:

- Paintball-only weapons are out. The meeting list is knife, hammer, baseball bat, pistol, pump shotgun.
- “About ages 8–14, plus strangers” is out. The audience is 9–14, and the squad is 1–5 people who came to play together.
- A round timer that can lose the game is out. Time only schedules zombies.

---

## 2. Locked rules

These are the meeting. Do not soften them.

| Rule | Lock |
| --- | --- |
| Who it is for | Ages **9 to 14** only. Not younger. Not older. Night invasion is wanted. |
| Squad | **1 to 5** players. |
| Order | **(1)** The real school, many rooms, the whole school is the core. **(2)** Church, three waves, only if the school is held. **(3)** Parking lot, three waves. **(4)** About five or six further places. **(5)** Last place is a mansion / big house. |
| Waves | Exactly **three** per place. Zombies arrive **gradually**. |
| Wave size | Wave 1 = **5 × player count**. Wave 2 = **10 × player count**. Wave 3 = **30 × player count**. Four players means **20, then 40, then 120**. Five players on wave 3 means **150**. |
| Health | Player health is **1 to 100**. |
| Damage | Zombie damage scales with the **wave** and with the **zombie type**. |
| Zombies | **Three** types, locked 2026-12-13: Zombie, Lava Zombie, King Zombie. They spawn far away and walk in. Zombies may use only **knives and baseball bats**. |
| Win a place | Kill **every** zombie in its three waves and still hold the place. |
| Lose a place | Zombies kill **every** player. They take the place. No other lose condition. |
| Building | Players may build **blocks, walls, and other cover** from resources around the place. |
| Weapons | Shop inside the place being defended. Access order: **knife, hammer, baseball bat, pistol, pump shotgun**. No machine gun. |
| Start | Players **start holding the knife**. The meeting listed the knife first in the access order (“start by” knife). The knife is not a first purchase. |
| Economy | Earn currency from **zombies killed**, **waves completed**, and **places protected**. All three sources exist. |
| Campaign | Clearing the campaign through the mansion pays a **specific bonus**. |

Holding the place means at least one player is still alive inside that place. It is not a flag capture and not a “stand on the point” meter. The place has a fence the players cannot walk out of, so “hold” is the building and its yard, and running to another room still counts.

**Studio shape (not a meeting change).** One Experience. Each defend site is its own Place: the school, the church, the parking lot, each later site, and the mansion. The first Lorenzo test is Studio Play, then Server and Clients, for 1–5 players.

---

## 3. Recommended numbers

Everything in this section is a **Recommendation** unless the table says Locked.

### 3.1 Time

Cleber said each wave has a specific time and did not give seconds. The clock is a **spawn schedule**. It is not a lose condition.

| Moment | Time | What the clock does |
| --- | --- | --- |
| Opening build, before wave 1 | 60 seconds | Shop is open. Pieces can be placed. All players can press **Pronto / Ready** to start early. |
| Wave 1 spawn clock | 70 seconds | Zombies are released gradually until the quota is out. |
| Build break | 45 seconds | Same as the opening. Health returns to 100. Built cover stays. |
| Wave 2 spawn clock | 100 seconds | Same release rule. |
| Build break | 45 seconds | Same. |
| Wave 3 spawn clock | 160 seconds | Same release rule. The cap in §3.6 will queue many of these. |

Rules for the clock:

- The quota is fixed when the wave starts: `5`, `10`, or `30`, times the number of players in the Place at that moment. A disconnect does not shrink the quota.
- One zombie is **released** every `clock ÷ quota` seconds. Released means “this zombie now exists in the queue or on the map,” not “all of them appear at once.”
- If the players kill the whole quota before the clock hits zero, the wave ends immediately. Leftover seconds are thrown away. Speed does not pay extra coins.
- When the clock hits zero, the label changes from **Chegando / Arriving** to **Acabe com os que restam / Finish the ones still here**. No new names are added. Zombies already released, including ones still in the off-screen queue, still have to be killed.
- The only way to lose during a clock is every player dying.

Two-player school, wave 1: 10 zombies over 70 seconds, one every 7 seconds. Four players, wave 1: 20 zombies, one every 3.5 seconds. Five players, wave 3: 150 zombies released over 160 seconds, about one every 1.1 seconds, with the cap below doing the rest.

### 3.2 Player health and hits

Locked health is 1–100. Players spawn at 100.

| Rule | Recommendation |
| --- | --- |
| Refill | Set health to 100 at the opening build and at each build break. No medkit in the first build. |
| Hit gate | A player takes at most **one zombie hit every 0.4 seconds**. Thirty bodies in one doorway must not erase the bar in a single frame. The wave size stays exactly the meeting formula. |
| Downed, 2–5 players | At 0 health the player drops, cannot swing or shoot, and can look around. A teammate holds the revive for **2.5 seconds** and the downed player gets back up at **50** health. **30** more damage while down finishes that player. There is no bleed-out clock. |
| Solo | At 0 health the place is lost. Nobody is there to revive. |
| Place lost | Every player is finished. Zombies take the place. Retry that place only. |

### 3.3 Zombie damage

Damage scales with type and with wave. Wave 2 is the wave-1 number × 1.5. Wave 3 is the wave-1 number × 2. The integers below are the numbers to script, so nobody rounds differently.

| Type | Wave 1 | Wave 2 | Wave 3 |
| --- | --- | --- | --- |
| Arrastado / Shambler | 6 | 9 | 12 |
| Corredor / Runner | 8 | 12 | 16 |
| Quebrador / Breaker | 10 | 15 | 20 |
| Batedor / Batter | 14 | 21 | 28 |
| Bruto / Brute | 18 | 27 | 36 |

A full-health player survives two Brute hits on wave 3 (36 + 36 = 72) and drops on the third. A Shambler on wave 1 needs many hits. Speeds, health, and behavior are in section 4.

Zombie health does **not** grow with player count. Five players is harder because the meeting count is higher, not because each zombie becomes a sponge.

### 3.4 Weapons, prices, ammo

Access order is campaign-wide. A player cannot buy the bat before the hammer, or the pump before the pistol. The knife is already owned.

Two slots: the best melee they want in hand, and one gun. Buying the hammer does not delete the knife. Buying the pump does not delete the pistol. They swap.

| Order | Weapon | PT / EN | Price (Coins) | Combat |
| --- | --- | --- | --- | --- |
| Owned | Knife | Faca / Knife | 0 | 10 damage, swing 0.5 s, reach 5 studs. No ammo. |
| 1st buy | Hammer | Martelo / Hammer | 80 | 16 damage, swing 0.55 s, reach 5. Stops a Shambler or Runner for 0.3 s. |
| 2nd | Baseball bat | Taco / Baseball bat | 200 | 24 damage, swing 0.65 s, reach 7. Short knockback. No pin. |
| 3rd | Pistol | Pistola / Pistol | 450 | 20 per shot, magazine 12, reload 1.2 s. Comes with 36 rounds. |
| 4th | Pump shotgun | Escopeta / Pump shotgun | 960 | 14 per pellet, 6 pellets, magazine 5, reload one shell at a time (0.55 s). Comes with 20 shells. Strong inside 12 studs. |

Ammo exists only for the pistol and the pump.

| Box | Price | Amount |
| --- | --- | --- |
| Pistol rounds | 40 Coins | 36 rounds |
| Pump shells | 70 Coins | 12 shells |

The shop is the secretariat desk (school) or the matching counter on later Places. It sells during the build and during the wave. Using it during a wave means standing still while zombies are in the room. Friendly fire is off for melee and guns.

A pistol or pump is a chunky red / white / black game tool: a white puff at the muzzle, no realistic metal detail, no blood on the hit. The meeting keeps these two guns. Older “paintball only” research does not.

### 3.5 Coins

Cleber said “coins or rubles.” The player-facing name is **Coins** in both languages. Brazilian kids in this age band already say “coins” on Roblox, the word does not look like cash you withdraw, and the counter is the same in Portuguese and English. The shop’s first line explains it once: **“Coins são as moedas do jogo.” / “Coins are the game’s money.”**

**Rubles** (PT: Rublos) stays his alternative. If he wants that word on the counter, it is a one-string swap. The amounts below do not change.

Coins are personal. The player who lands the killing blow gets that kill’s coins. Every player who started the place and is still connected gets the full wave bonus and the full place bonus, including someone who was finished earlier in the wave and is waiting. A dad who goes down is not locked out of the wave pay.

| Source | Coins | Meeting? |
| --- | --- | --- |
| Shambler kill | 8 | Recommendation. The kill source is locked. |
| Runner kill | 12 | Recommendation |
| Batter kill | 16 | Recommendation |
| Breaker kill | 18 | Recommendation |
| Brute kill | 40 | Recommendation |
| Wave 1 cleared | 40 each | Recommendation. The wave source is locked. |
| Wave 2 cleared | 80 each | Recommendation |
| Wave 3 cleared | 140 each | Recommendation |
| Place protected | 200 each | Recommendation. The place source is locked. |
| Campaign cleared through the mansion | **1000** each, once | Recommendation. The bonus itself is locked. |

The 1000 is five place bonuses. It is bigger than any single weapon refill and smaller than a second campaign of kill money. It is paid when the mansion’s third wave is cleared and at least one player is alive, on top of that place’s 200. A failed mansion pays nothing extra. Retry keeps the coins already earned.

Why the prices match a two-player school, if kills are split evenly:

- Wave 1 is 10 Shamblers. Kill pot 80, plus 40 each for the wave, so **80 each**. That is exactly one hammer before wave 2.
- Wave 2 kill pot is 184, so about 92 each, plus 80, and the hammer is already spent. Wallet is about **172**. The bat is 200, so it is bought a few kills into wave 3.
- Wave 3’s kill pot is 654, plus 140 and the place’s 200. After the bat, a player can buy the **pistol on the school victory screen**. The pump waits for the church and the parking lot.

That is the intended first night: knife, then hammer, then bat, and the pistol as the reward for holding the school.

### 3.6 Spawn cap

Wave 3 with 5 players is 150 zombies. That count stays true. Roblox should not simulate 150 Humanoids at once. See section 7 for why.

| Rule | Recommendation |
| --- | --- |
| Active cap | **30** zombies with bodies in the Place. |
| Queue | The rest are data on the server: type, damage, wave. No model, no Humanoid, no physics. |
| Pop-in limit | When a slot frees, spawn at most **2 bodies per second**, at a door or gate on the edge of the Place. |
| HUD | **Zumbis: 12 / 60** counts bodies plus queue. A second line, **Na fila: 18 / In line: 18**, shows the hidden ones. |
| Fallback | If the dad-and-son Studio session stutters, drop the cap to **20** and keep the queue. Do not lower the quota. |

Pooled rigs, client-side animation, and unused Humanoid states turned off (climb, swim, sit) are part of this cap. They are build notes, not new rules.

### 3.7 Build costs

Resources are **Peças / Pieces** found in crates around the place, not Coins. The meeting’s source is the place itself. A shop crate is only a backup so a squad cannot get stuck with zero cover.

| Piece | PT / EN | Cost | Size | Notes |
| --- | --- | --- | --- | --- |
| Block | Bloco / Block | 1 | 4×4×4 studs | Waist-high cover. |
| Low fence | Grade / Low fence | 2 | 6 wide, 3 tall, 1 thick | Blocks walking. Players can see over it. |
| Barricade | Tábua / Barricade | 2 | Snaps to a door or window | Seals that hole. |
| Wall | Muro / Wall | 3 | 6 wide, 8 tall, 1 thick | Full height. Zombies path around it if a gap exists. |

Each Place stocks **40 pieces** (10 crates of 4). Grid snap is 4 studs. A player wall has **80** health. A Shambler hits it for 10. A Breaker hits it for 25, so a Breaker opens a wall in about four hits and a Shambler needs eight. Walls buy time. They are not a permanent fort.

Shop backup: **8 pieces for 60 Coins.**

### 3.8 Who shows up on which wave

**Superseded 2026-12-13.** The mix below was a recommendation. The lock is the three types at the top of this doc: wave 1 mostly Zombie, wave 2 is 80% Zombie and 20% Lava Zombie, wave 3 is 70% Zombie, 20% Lava Zombie, and 10% King Zombie. They spawn far from the place and approach it. The old school and church tables stay here as history.

**School**

| Wave | Mix |
| --- | --- |
| 1 | 100% Shambler |
| 2 | 70% Shambler, 30% Runner |
| 3 | 50% Shambler, 30% Runner, 15% Batter, 5% Breaker, no Brute |

Two players at school: wave 1 is 10 Shamblers. Wave 2 is 14 Shamblers and 6 Runners. Wave 3 is 30 Shamblers, 18 Runners, 9 Batters, 3 Breakers (60 total).

Four players at school: 20, then 40, then 120, with that same mix.

**Church and every Place after it**

| Wave | Mix |
| --- | --- |
| 1 | 70% Shambler, 30% Runner |
| 2 | 40% Shambler, 25% Runner, 20% Batter, 15% Breaker |
| 3 | 35% Shambler, 25% Runner, 15% Batter, 15% Breaker, 10% Brute |

Round to the nearest whole zombie. If the sum is short or long, add or remove Shamblers until it matches the quota. The Brute debuts on the church’s wave 3, at least one when the quota allows.

---

## 4. Five zombie types

**Superseded 2026-12-13.** Waves no longer use Shambler, Runner, Batter, Breaker, or Brute. The roster is Zombie, Lava Zombie, and King Zombie. The stats below are history until new damage and health are set for those three.

All five read as cartoon people in simple clothes, about player height. The Brute is only a little taller (about 1.3×). Round head, two dot eyes, no wounds, no teeth in close-up. One red scarf so they read against the night. Player WalkSpeed stays at the Studio default of 16. No sprint in the first build, so a Runner is a tie in a straight hall and a closed gap actually matters.

A character is about 5 studs tall. Doors, the shop counter, and cover are built against a dummy of that height.

| # | PT | EN | Weapon | Speed | Health | Swing | Behavior |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Arrastado | Shambler | Knife | 9 studs/s | 40 | 1.1 s | Walks to the nearest living player through the closest gap. |
| 2 | Corredor | Runner | Knife | 16 studs/s | 28 | 0.7 s | Sprints the nearest open gap. Will not take a long walk around a finished wall if a hole is closer. |
| 3 | Batedor | Batter | Bat | 11 studs/s | 64 | 1.2 s | One telegraphed swing. Knocks the player back a few studs. Does not pin, grab, or ride. |
| 4 | Quebrador | Breaker | Bat | 8 studs/s | 72 | 1.0 s on players, 0.5 s on cover | If a door, window, or player wall is in reach, it hits that before it hits a player. |
| 5 | Bruto | Brute | Bat | 7 studs/s | 140 | 1.4 s, with a visible wind-up | Comes through the main entrance only. One at a time in the school’s later mix. Soaks hits. The wind-up is the warning. |

On death: a short knockback (about 6 studs) and a 0.4 second dissolve into flat gray cubes that fade. No ragdoll pile, no flying limbs, no blood decal. The hit sound is a game beep, not a scream.

Damage per hit is the table in §3.3. Those five wave-1 numbers are all different, and they stay different after the wave multipliers.

---

## 5. Places

Ten stops if all six proposals stay. Cut one proposal and the campaign is nine. School, church, parking lot, and mansion are locked. Places 4–9 are **proposals**.

**Roblox shape.** One Experience. One Place per stop, in this order: school, church, parking lot, each later site, mansion. Clearing a Place teleports the squad to the next Place with their Coins, owned weapons, and ammo. Built cover does not carry. The first build can ship the school Place alone. Lorenzo’s first test does not need the other Places to exist.

The school is the Leopoldina campus on Av. Imperatriz Leopoldina, 1799, Vila Leopoldina, São Paulo: the Alto de Pinheiros school’s elementary building ([Maple Bear Pinheiros](https://maplebearpinheiros.com.br/)). The playable school is inspired by that massing and by the red / white / black campus notes. It is not a measured copy, and it does not use the school’s logo or name on the building.

Night is a Lighting setup (navy sky, warm window lights, courtyard lamps). Players can read every room without a flashlight. There is no day/night cycle and no “sleep until morning.”

### 5.1 A Escola / The School — locked

The whole school is the core, not one classroom. Ground floor is the first playable volume. A short upper hall and the façade tower can follow the existing greybox. They are not required for the first test.

| Room | PT / EN | Job |
| --- | --- | --- |
| Yard | Pátio / Courtyard | Open build space. Lamps. |
| Front | Portão / Front gate | Zombie entrance A. Main door for the Brute on later Places. On the school, Shamblers start here. |
| Lobby | Entrada / Lobby | Spawn. Shop is the secretariat desk. |
| Halls | Corredor leste / East hall, Corredor oeste / West hall | Connect every room. |
| Classrooms | Sala 1–4 / Classrooms 1–4 | Piece crates. Doors that Breakers care about. |
| Cafeteria | Cantina / Cafeteria | More crates. Interior fall-back if the yard is crowded. |
| Back | Fundo / Back gate | Zombie entrance B. |
| Side | Borda da quadra / Court edge | Zombie entrance C. This is the school’s edge, not the later Quadra Place. |

Fence the yard and the building. Three entrances. Players can run the whole floor. Suggested first fort, not a scripted one: barricade the back door, one wall on the courtyard gap, leave the front gate as the funnel.

### 5.2 A Igreja / The Church — locked

A plain neighborhood hall on the way home, three waves. One nave, pews in two columns, a center aisle, front doors and two side doors. The shop is a small table by the entrance. Warm lamps. No joke about the altar, no scary glass faces, no demons. Zombies use the three doors. The Brute debuts here on wave 3.

### 5.3 O Estacionamento / The Parking Lot — locked

Three waves. Two rows of simple block cars as cover. A booth is the shop. Two driveway mouths are the entrances. Cars do not drive and do not explode. Players wall the gaps between cars.

### 5.4 Middle places — proposals

These are the “about five or six further places.” They are a walk home through Vila Leopoldina / Alto de Pinheiros at night: ordinary stops, fictional names, not real businesses. Drop any one before those Places are built.

| # | Name | Why it fits a school-neighborhood night | One layout |
| --- | --- | --- | --- |
| 4 | **A Praça / The Square** | The walk from Leopoldina crosses a lit square. At night the open middle is the danger, and the benches are the fort. | Oval plaza, kiosk shop in the center, four path mouths, playground frames as fixed cover. Players wall the mouths. |
| 5 | **A Padaria / The Corner Bakery** | A Brazilian school night still has a bright corner bakery. The glass is the breach. The counter is the shop. | Small L-shaped shop, street corner outside, two glass fronts, one back door. |
| 6 | **A Quadra / The Court** | Kids already know a fenced court. Floodlights keep the night readable. This is a separate neighborhood court, not the school’s side edge. | Fenced rectangle, two gates, bleachers as high ground, scorer’s table as the shop. |
| 7 | **O Mercadinho / The Corner Market** | Aisles are lanes. Crates are pieces. A shuttered market is easy to picture. | Three aisles, front shutter, back loading door, checkout as the shop. |
| 8 | **O Parque / The Little Park** | The neighborhood is full of small green spaces. A bandstand is one clear thing to hold. Not a copy of any real park. | Bandstand is the shop and the hold. Four paths. Low hedges as starter walls. |
| 9 | **A Portaria / The Gatehouse** | The last stop before a big house on a residential street is the condo gate. It funnels, and it points at the mansion. | Gate lane, guard-booth shop, pedestrian side door, low walls. Zombies come from the street side. |

Order is the lesson order: open square, then glass breach, then fences, then aisles, then one monument, then a choke, then the house.

### 5.5 A Mansão / The Mansion — locked

The last place. Front garden, low garden wall, main door, hall with stairs to a landing (a lookout, not a second full floor), two side rooms, kitchen back door. The shop is a table in the hall. Zombies come from the garden gate and the back door. Clearing wave 3 pays the place’s 200 and the campaign’s 1000.

---

## 6. School loop, minute by minute

This is the first session Lorenzo can play. Two players (Cleber and Lorenzo). Studio only. About 10–15 minutes. The other Places are not in this session.

**How to run it.** Studio **Play** first: one of them walks the school, checks the knife, the shop, a door, and a crate. Then **Server and Clients** with 1–5 players in that same Studio session, so the wave math is real. Start with the two of them. A 3–5 player Server-and-Clients pass can follow in the same night if the two-player pass feels fair. Output stays open. This is before publish.

Assume an even split of kills so the Coin math is easy to see. A lopsided split still lets the quieter player buy the hammer after wave 2’s 80, because 40 (wave 1) + 80 (wave 2) = 120 even with zero kills.

| Clock | What the two of them see |
| --- | --- |
| 0:00 | Night school. Spawn in the lobby. Each has the **Faca / Knife**, health **100**, **0 Coins**. Banner: **Segurem a escola / Hold the school.** Tip: **Construam, depois eles chegam. / Build, then they come.** |
| 0:00–1:00 | Opening build, 60 seconds. Crates in the classrooms and the cafeteria. A good first fort: barricade the back door (2), one courtyard wall (3), leave the front gate open as the funnel. Shop shows the hammer at 80, grayed until they can pay. **Pronto / Ready** skips the rest of the minute. |
| 1:00 | Wave 1. Drum, one hit. **Onda 1/3 · Wave 1/3.** **Zumbis: 10 / 10.** All Shamblers, from the front gate, one every 7 seconds. Label **Chegando / Arriving**, 70 seconds. |
| ~2:10 | Clock ends or they kill the 10th Shambler first. If any are left, the label flips to **Acabe com os que restam / Finish the ones still here.** |
| ~2:20 | Wave clear. **+40 Coins** each, plus kill coins. Even split is 5 × 8 + 40 = **80**. Health back to 100. Break 45 seconds. Both buy the **Martelo / Hammer**. Wallet returns to 0. |
| ~3:05 | Wave 2. **20** zombies: 14 Shamblers, 6 Runners. Runners prefer the court-edge gap. Clock 100 seconds. |
| ~4:50 | Wave clear. Even split adds about 92 kill coins + 80 wave coins. Wallet about **172**. The bat is 200. Leave it for wave 3. Break 45 seconds. Health 100. Cover from before is still standing. |
| ~5:35 | Wave 3. **60** zombies: 30 Shamblers, 18 Runners, 9 Batters, 3 Breakers. Cap 30, so the HUD shows a queue. Clock 160 seconds. Breakers go for the back door and any player wall. After a few kills the wallet crosses 200 and the **Taco / Baseball bat** unlocks. |
| ~8:30–10:00 | The clock will often hit zero while zombies remain. That is the fight, not a fail. The wave ends when the 60th zombie is dead and both of them, or at least one, are alive. |
| Clear | **+140** wave coins and **+200** place coins, plus the rest of the kills. After the bat, the **Pistola / Pistol** at 450 is affordable on this screen. Banner: **A escola está segura. / The school is safe.** Session ends. The church Place does not have to load. |

If everyone dies, the banner is **Eles tomaram a escola. / They took the school.** Button: **Tentar de novo / Try this place again.** Coins, the hammer, and the bat stay. The school resets: cover gone, crates full, wave 1 again. Earlier places do not exist yet, so there is nothing to replay behind them.

HUD strings to ship with this session:

| Key | Portuguese | English |
| --- | --- | --- |
| Wave | Onda 1/3 | Wave 1/3 |
| Count | Zumbis: 12 / 60 | Zombies: 12 / 60 |
| Queue | Na fila: 18 | In line: 18 |
| Arriving | Chegando | Arriving |
| Finish | Acabe com os que restam | Finish the ones still here |
| Ready | Pronto | Ready |
| Health | Vida | Health |
| Shop | Loja | Shop |
| Owned | Já é sua | Already yours |
| Hold | Segurem a escola | Hold the school |
| Safe | A escola está segura. | The school is safe. |
| Lost | Eles tomaram a escola. | They took the school. |
| Retry | Tentar de novo | Try this place again |

The locale pill stays **PT · en** / **pt · EN**.

---

## 7. Research notes

Meeting rules win when these sources disagree. Links were checked for this doc.

### 7.1 Left 4 Dead and Left 4 Dead 2

**What those games do**

- A campaign is a chain of chapters. Each chapter ends in a safe room where the squad resupplies and the next chapter loads. The last chapter is a finale: the squad starts a defense and holds waves until rescue, with short breathers between waves. Safe rooms are the quiet rooms. Finales are the hold. Sources: [StrategyWiki, Left 4 Dead 2 gameplay](https://strategywiki.org/wiki/Left_4_Dead_2/Gameplay), [Left 4 Dead Wiki, safe room](https://left4deadwiki.com/wiki/Safe_room), [Left 4 Dead Wiki (Fandom), finale](https://left4dead.fandom.com/wiki/Finale).
- **Crescendo events** are horde spikes, often from an alarm. Some are waited out. In Left 4 Dead 2, gauntlet crescendos keep spawning until the squad reaches the shutoff. They are mini-finales, and special infected are mixed into them. Source: [Left 4 Dead Wiki, Crescendo Event](https://left4deadwiki.com/wiki/Crescendo_Event).
- The **AI Director** paces the chapter: build-up, peak, relax. It spawns common infected out of sight, queues a mob when it cannot find a spot, and caps commons it will spawn at **30 at a time**. Mobs are often 10–30 infected. Source: [Left 4 Dead Wiki, The Director](https://left4deadwiki.com/wiki/The_Director). Valve’s GDC talk describes the same idea as emotional intensity with peaks and valleys, and says to treat the whole squad as the player. Source: [Michael Booth, GDC 2009, Replayable Cooperative Game Design](https://cdn.akamai.steamstatic.com/apps/valve/2009/GDC2009_ReplayableCooperativeGameDesign_Left4Dead.pdf).
- **Special infected** each create a rescue: Hunter pins, Smoker pulls, Boomer covers someone and calls a horde, Tank is a boss, Witch punishes a loud mistake. Left 4 Dead 2 adds Charger, Jockey, and Spitter. Their job in the design is “do not go out alone.” Sources: the GDC PDF above, and [StrategyWiki](https://strategywiki.org/wiki/Left_4_Dead_2/Gameplay).
- **Shops and ammo.** There is no currency shop. Weapons are found. Ammo piles were pulled back in Left 4 Dead 2 so players would scavenge and switch guns. Finales still got ammo piles, so the hold had a home base. Source: [Developer Commentary, Left 4 Dead 2](https://left4deadwiki.com/wiki/Developer_Commentary_(Left_4_Dead_2)) (Matt Boone on ammo piles).
- **Incapacitated.** At 0 health the survivor drops and cannot move. A teammate needs about five seconds to pick them up, and the helper is exposed. The squad cannot win if it abandons the downed player. Source: [Developer Commentary, Left 4 Dead](https://left4deadwiki.com/wiki/Developer_Commentary_(Left_4_Dead)) (Matt Campbell). A later “third strike” rule benches a player who goes down too often, so the others can keep playing (Sean Keegan, same commentary).
- **Friendly fire** is real and gets harsher on higher difficulties. Easy deals none. The wiki’s difficulty page and its tactics page disagree on the exact percents after Easy. The design fact we need is the one they agree on: teammates can hurt each other, and on Expert it is severe. Sources: [Difficulty](https://left4deadwiki.com/wiki/Difficulty), [Tactics](https://left4dead.fandom.com/wiki/Tactics).
- **Why a squad of four feels fair.** The horde is obviously too big for one person. Specials punish wandering off and reward the friend who turns around. A helpless teammate is an invitation to help, not a fail screen. Resources are shared on purpose. Intensity drops after a peak so the squad can heal. Sources: the GDC PDF and the developer commentary above.

**Take**

- A campaign of holds, with a quiet build between waves (our break is the safe-room idea, without a loading door).
- Zombies spawn out of sight and walk in. A cap of about 30 bodies, and a queue for the rest.
- Five readable types, each with one behavior.
- A downed teammate who can be picked up, because a total wipe is our only loss.
- Resupply at the hold. In Left 4 Dead that is an ammo pile. In our game the meeting already made it a shop.

**Leave**

- Gore, dismemberment, blood, and the grim joke tone.
- Hunter pins, Smoker pulls, Boomer bile, Witch one-hits, Tank rocks, Charger grabs, Jockey rides, Spitter pools. Those are too frightening for 9–14, and several of them take control of the player’s body.
- The third-strike bench. A kid who goes down should be revivable, not sent to watch.
- Friendly fire.
- The Director’s habit of spawning fewer infected when the squad is hurt. Our counts are a fixed formula.
- Endless crescendos and “fail if you never reach the shutoff.” Our waves are finite. The clock never fails the squad.
- Molotovs, pipe bombs, and a rescue vehicle. The win is “every zombie is dead and someone is alive.”

### 7.2 Minecraft: nights, doors, raids, emeralds

**What the game does**

- A bed skips the night in the Overworld when the sleep rules are met (in multiplayer, enough players have to be in bed). Monsters nearby block sleep. Source: [Minecraft Wiki, Bed](https://minecraft.wiki/w/Bed).
- Zombies at night path to doors. On Hard, a zombie that chooses a wooden door can break the top half in about ten seconds. Source: [Minecraft Wiki, Zombie](https://minecraft.wiki/w/Zombie).
- A village raid is waves of illagers walking in from outside toward a center, with a horn at each wave. Easy is 3 waves, Normal is 5, Hard is 7. Source: [Minecraft Wiki, Raid](https://minecraft.wiki/w/Raid).
- Java village sieges are a separate midnight zombie event, up to about 20 zombies, not the model for our quotas. Source: [Minecraft Wiki, Zombie siege](https://minecraft.wiki/w/Zombie_siege).
- Emeralds are the village currency, earned and spent by trading. Source: [Minecraft Wiki, Trading](https://minecraft.wiki/w/Trading).

**Take, for the build-to-defend layer**

- Walls change where the threat walks. A gap is a path. A sealed door is a timer the players can hear.
- Waves start from outside and walk to the place. A single drum hit marks the start (the raid horn, shortened).
- Pieces found in the place are the building material. Coins are the emerald idea: you earn them by dealing with the threat, and you spend them at a counter in the place.
- Our wave count stays **three**, on every Place. Minecraft’s 5 and 7 are not our rule.

**Leave**

- Sleeping to skip the night. The meeting wants the night invasion.
- Zombies burning at sunrise. The night does not end until the quota is dead.
- Villagers who can die, iron golems that fight for you, evokers, and vexes.
- Breaking only the top half of a door as a physics puzzle. Our doors and windows break on hits, Breakers faster, and the hole becomes a path.

### 7.3 Two Roblox experiences

High level only. These are references for the loop, the sitting length, and the monetization to refuse. They are not templates to copy.

**Tower Defense Simulator** (Paradoxum Games). Players place towers on a path and stop waves, usually with friends. A parent review in August 2026 describes matches on the order of 20 minutes, blocky bloodless combat, and a Minimal maturity label, and flags mystery crates plus some towers that look Robux-only. A tracker estimated average sessions around 12 minutes. Sources: [Roblox listing](https://www.roblox.com/games/3260590327/Tower-Defense-Simulator), [Level Check review](https://levelcheckgames.com/games/tower-defense-simulator/), [StatRoblox](https://statroblox.com/games/1176784616/tower-defense-simulator).

Take the shape: a short co-op sitting, waves that get bigger, money from the fight spent on the defense. Leave towers-that-play-for-you, player-versus-player, mystery crates, and anything that must be bought with Robux to keep up. Our first build has no monetization.

**Zombie Attack** (Zombie Attack Official). Players clear waves, earn cash, and buy weapons from a shop, in order. The listing’s maturity label is Mild. Died players can wait out the wave or spawn in as a zombie and attack the people still alive. Bosses feed keys for crates. The public gun list runs through machine guns and a minigun, and community pages describe bloody headshot pops plus cash gamepasses. Sources: [Roblox listing](https://www.roblox.com/games/1240123653/Zombie-Attack), [Roblox Wiki, gameplay summary](https://robloxs.wiki/wiki/zombie-attack-official/zombie-attack/).

Take the shape: a shop in the defense, weapons that unlock in order, cash from kills. Leave machine guns, bloody headshots, pets that shoot, crates and keys, paid cash multipliers, a fail timer, and “come back as a zombie and hit your friends.” That last one is PvP. Our zombies are never players.

### 7.4 Roblox ages and the content bar

Roblox does not have a switch labeled “9–14 only.” Account bands and maturity labels are the real controls. Source: [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select), [Content ratings](https://create.roblox.com/docs/production/promotion/content-ratings), [Content Maturity Ratings (Support)](https://en.help.roblox.com/hc/en-us/articles/8862768451604-Content-Maturity-Ratings).

| Label, as Roblox describes it | Who gets it by default |
| --- | --- |
| Minimal. Occasional mild violence, light unrealistic blood. | Kids (about 5–8) and Select (about 9–15). |
| Mild. Repeated mild violence, heavy unrealistic blood, mild fear. | Kids and Select. |
| Moderate. Moderate violence, light realistic blood, moderate fear. | Select (about 9–15) and standard Roblox (16+). Not Kids by default. |

The meeting’s audience is the design audience: 9 to 14, night included, not a horror game and not a preschool game. The platform cannot ban a 15-year-old from a Mild or Moderate experience, and a Mild label is also open to ages 5–8. We do not invent a fake “Ages 9–14” rating to paper over that. At publish time Cleber answers Roblox’s real questionnaire. The private dad-and-son test does not need that questionnaire.

The content bar that keeps the night inside this age band:

- Violence is animated and cartoon. Hits are direct (a swing, a shot) and unrealistic in the result: knockback, then the zombie dissolves. Roblox’s own examples of unrealistic reactions are “disappearing or poofing into smoke.”
- No blood. No gore. Gore, in Roblox’s words, is a graphic or disturbing depiction of injury.
- Fear stays on the “scary” side of Roblox’s line: non-realistic monsters, mild tension, a drum and a dark blue sky. It stays off the “horrifying” side: jumpscares, sustained dread, disfigured mouths, missing flesh, realistic wounds, eerie screams. Those examples are Roblox’s, in the [content ratings](https://create.roblox.com/docs/production/promotion/content-ratings) fear section.
- Weapons read as game tools. The pistol and the pump are in the game because the meeting locked them. They are chunky and bright, not photoreal firearms. Zombie Attack’s bloody headshots are the kind of hit we refuse even though that experience is labeled Mild.
- A school-like setting can count as a “realistic world” in the questionnaire even when the art is blocky. The cartoon reaction (dissolve, no wounds) is what keeps the violence in the mild band. We do not add gore to “match” a real neighborhood.
- No playable gambling, no mystery crates, no custom unfiltered chat. Use Roblox chat or no chat for the first test.

**Conflict, kept in the meeting’s favor.** Designing the content this way does not create a platform lock that excludes every player under 9 and every player over 14. The lock is who we design for, and what we refuse to show. Night stays.

### 7.5 Performance at 150 zombies

Official guidance: a Humanoid is expensive. Disable unused states, pool models instead of creating and destroying them, play NPC animation on the client, and do not spawn crowds the players are nowhere near. Instance streaming is on by default for new places. Leave the streaming minimum radius at the default unless a test proves otherwise. Sources: [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Instance streaming](https://create.roblox.com/docs/workspace/streaming).

A developer write-up, not an official cap, measured default moving Humanoids at roughly 17 KB/s for 25 of them and 40 KB/s for 75, and described replication getting rough as that traffic climbs. Source: [DevForum, custom NPC replication notes](https://devforum.roblox.com/t/performance-tips-network-bandwidth-client-framerate-etc-for-custom-npc-replication/4202236). Treat the kilobyte figures as one author’s test.

Left 4 Dead’s Director already refuses to have more than 30 commons spawned at once and queues the rest. We copy that shape. **Recommendation:** 30 active bodies, an off-screen queue for the remainder, HUD counts that still add up to 5 / 10 / 30 times the player count. One hundred and fifty Humanoids in one wave is the quota, not the number of rigs.

---

## 8. What we are not adding, and why

| Left out | Why |
| --- | --- |
| School roleplay missions and Capture the Flag as the mode | The meeting replaced them. Old decisions stay in `locked-decisions.md` as history. |
| Machine guns, miniguns, and any gun past the pump | The access list ends at the pump shotgun. |
| Gore, realistic blood, dismemberment, wound textures | The age band is 9–14, and the content bar in §7.4 is the dissolve and the knockback. |
| PvP, teams scoring on each other, and “play as a zombie against your friends” | Zombies win only by killing every player. Friends are on one side. |
| A lose-by-timer, an endless horde, or a “reach the button or fail” crescendo | The clock only releases zombies. The win is still “all of them are dead.” |
| Friendly fire | A missed shotgun blast should not down Lorenzo. Off for the first test and after. |
| Hunter / Smoker / Boomer / Witch / Tank / Charger / Jockey / Spitter | One behavior per type is enough. Grabs, pins, bile, and one-hit scares miss the age band. |
| The AI Director shrinking the wave because the squad is hurt | The 5× / 10× / 30× counts are locked. |
| Sleeping to end the night, or sunlight deleting zombies | The night is the mode. |
| Flashlight as a requirement to see | Rooms and yards are lit. A flashlight can be a later parking-lot toy. It is not in the first test. |
| Sprint, medkits, vehicles, exploding cars | The first school is knife, cover, and three waves. |
| Monetization, crates, keys, pets, paid revives, paid coin multipliers | The family build is play, not a shop of Robux. |
| Strangers in matchmaking | 1–5 players who joined this session. Public discovery waits until after Cleber and Lorenzo have played. |
| Maple Bear logos, the school name on the mesh, photoreal façades, real students or staff | Inspired campus. Private photos only. |
| Custom unfiltered chat, and any prompt that asks for a real name, address, or photo | Roblox chat or silence. |

---

## 9. Asset list for a later Rockbot Designer pass

No art in this pass. Names are the brief. Priority **School** means the first Lorenzo test. **Later** means that Place’s turn.

### Zombies

| ID | PT / EN | Priority | Read |
| --- | --- | --- | --- |
| Z_Shambler | Arrastado / Shambler | School | Player height, knife, slow, red scarf, dot eyes. |
| Z_Runner | Corredor / Runner | School | Same face, knife, leaning run. |
| Z_Batter | Batedor / Batter | School | Bat held up, a bit wider. |
| Z_Breaker | Quebrador / Breaker | School | Bat low, aimed at doors. |
| Z_Brute | Bruto / Brute | Later (church wave 3) | 1.3× height, same face, bigger shirt, bat. |

Shared death: knockback then gray-cube dissolve. Shared hit spark on the player: white, no blood.

### Weapons

| ID | PT / EN | Priority | Read |
| --- | --- | --- | --- |
| W_Knife | Faca / Knife | School | Short tool, owned at spawn. |
| W_Hammer | Martelo / Hammer | School | Chunky hammer. |
| W_Bat | Taco / Baseball bat | School | Bat, slightly longer reach. |
| W_Pistol | Pistola / Pistol | School (bought at the end of the night) | Chunky, red/white/black, white muzzle puff. |
| W_Pump | Escopeta / Pump shotgun | Later | Chunky pump, same colors, wider puff. |

### Build pieces and pickups

| ID | PT / EN | Priority | Read |
| --- | --- | --- | --- |
| P_Block | Bloco / Block | School | 4×4×4, red/white. |
| P_Fence | Grade / Low fence | School | 6×3×1. |
| P_Barricade | Tábua / Barricade | School | Snaps to door and window holes. |
| P_Wall | Muro / Wall | School | 6×8×1, full height. |
| P_Crate | Caixa de peças / Piece crate | School | Glows, +4 pieces, label in PT and EN. |
| P_Coin | Coin | School | Red circle icon. The word on the counter is Coins. |

### School rooms

| ID | PT / EN | Priority |
| --- | --- | --- |
| R_Courtyard | Pátio / Courtyard | School |
| R_FrontGate | Portão / Front gate | School |
| R_Lobby | Entrada / Lobby | School |
| R_ShopDesk | Secretaria / Shop desk | School |
| R_HallEast | Corredor leste / East hall | School |
| R_HallWest | Corredor oeste / West hall | School |
| R_Class1 … R_Class4 | Sala 1–4 / Classrooms 1–4 | School |
| R_Cafeteria | Cantina / Cafeteria | School |
| R_BackGate | Fundo / Back gate | School |
| R_CourtEdge | Borda da quadra / Court edge | School |
| R_Fence | Cerca / Fence | School |
| L_Night | Lighting de noite / Night lighting | School |

Dummy at 5 studs while these are built. Anchor the shell. UI for the HUD in section 6 is a ScreenGui, scale not offset, so Portuguese lines fit.

### Later sites

| ID | PT / EN | Priority | One prop set |
| --- | --- | --- | --- |
| Place_Church | A Igreja / The Church | Later | Nave, pews, three doors, entrance table. |
| Place_Lot | O Estacionamento / The Parking Lot | Later | Block cars, booth, two driveways. |
| Place_Square | A Praça / The Square | Later, proposal | Kiosk, benches, playground frames, four paths. |
| Place_Bakery | A Padaria / The Corner Bakery | Later, proposal | Counter, two glass fronts, back door. |
| Place_Court | A Quadra / The Court | Later, proposal | Fence, two gates, bleachers, scorer table. |
| Place_Market | O Mercadinho / The Corner Market | Later, proposal | Three aisles, shutter, loading door, checkout. |
| Place_Park | O Parque / The Little Park | Later, proposal | Bandstand, hedges, four paths. |
| Place_Gate | A Portaria / The Gatehouse | Later, proposal | Gate, booth, side door. |
| Place_Mansion | A Mansão / The Mansion | Later | Garden wall, hall, stairs to a landing, two side rooms, back door. |

Each of those is its own Place inside the one Experience. The school Place does not contain them.

---

## 10. Open points that block a build

The school Place can be built and tested without an answer. One question blocks the Places after it.

**Church, parking lot, and mansion: generic neighborhood, or a real building Lorenzo should recognize?** Recommendation: generic. The school is the one that has to feel like Leopoldina. A generic hall, a generic lot, and a generic big house can be built from section 5 as soon as the school night is fun. A specific real church or house needs Cleber’s reference before those Places start, and it still cannot copy a trademark or put real people’s faces in the game.

Everything else in this doc is decided. Coins is the counter word. Rubles is the swap if Cleber says so. It does not block the greybox.
