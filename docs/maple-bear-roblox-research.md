# Maple Bear Roblox — Research Report

**Project:** Bears Bootcamp (CLEBER VISCONTI)  
**Goal:** Fun multiplayer Roblox experience for Cleber’s son and friends, with a recognizable Maple Bear school replica as the map centerpiece.  
**Audience:** ~ages 8–14 (friends/family first; optional public later)  
**Research date:** December 2026  
**Uncertainty flag:** Roblox publishing, Kids/Select, chat, and monetization rules change often. Treat fee amounts and evaluation thresholds as “as of Dec 2026”; re-check Creator Hub / Support before paying or publishing.

---

## 1. Roblox accounts, age, parents, Studio, publishing (2025–2026)

### Player accounts

| Topic | Current picture (Dec 2026) | Action for this project |
| --- | --- | --- |
| Minimum age | Accounts for ages **5+**; minors need parent/guardian involvement | Cleber creates/links parent account; kids use their own |
| Under 18 | Parent/guardian must accept Terms; Parent Linked Accounts manage minors | Set up Parent Linked Account before playtests |
| Roblox Kids (≈5–8) | Mild/Minimal content only; chat off by default; strong parental controls | Not the primary target, but school friends may include this tier |
| Roblox Select (≈9–15) | Mild → Moderate (9+); chat gradually unlocked after age check + parent settings | Primary audience band |
| Roblox (16+) | Broader content (not Restricted 18+ by default) | Useful for Cleber’s creator account tier |

**Sources:** [Terms of Use](https://en.help.roblox.com/hc/en-us/articles/115004647846-Roblox-Terms-of-Use), [Kids and Select (Creator Hub)](https://create.roblox.com/docs/production/publishing/kids-and-select), [What are Roblox Kids and Select?](https://en.help.roblox.com/hc/en-us/articles/48163847200532-What-are-Roblox-Kids-and-Roblox-Select)

### Parental controls (use these)

- Link parent ↔ child accounts.
- Control **Experience chat**, **Direct chat**, friends, screen time, spending, private-server joining.
- **Approved Experience** controls can allow a specific game even if it isn’t broadly listed for Kids.
- Note: parental “Experience chat” toggles do **not** cover custom chat UIs creators build—prefer Roblox’s built-in chat, or disable custom chat for kids.

**Sources:** [Parental Controls](https://about.roblox.com/parental-controls), [Safety Features](https://en.help.roblox.com/hc/en-us/articles/203313120-Safety-Features-Chat-Privacy-Filtering)

### Roblox Studio

- Free desktop app (Windows / Mac).
- **Minimum:** Windows 10 or macOS 10.14, 3 GB RAM.  
  **Recommended:** Windows 11 / macOS 14+, 8 GB RAM, 1600×900+.
- Sign in with the **creator** Roblox account (Cleber’s adult account recommended as owner).
- Download path: Creator Hub → Download Studio.

**Source:** [Studio setup](https://create.roblox.com/docs/studio/setup)

### Publishing tiers (critical for family + friends)

| Tier | Who can play | What creator needs |
| --- | --- | --- |
| **Personal Use** | People with edit permissions | Account in good standing |
| **Early testers** | Up to **10** invited testers (age-checked / eligible) | Age check; watermarked preview; no full Kids/Select evaluation required |
| **16+ / Trusted Friends** | Age-checked 16+ and trusted friends | Age check; content questionnaire (simplified path possible → “Content May Vary”) |
| **All ages** (Kids + Select) | Under-16 players in discovery | Age check + ID (18+) or facial estimate (<18); **2FA**; maturity rating Minimal/Mild/(Moderate 9+); **fee or 2+ month Plus/Premium**; **evaluation** |

**All-ages fee/subscription options (Support, Dec 2026):**

- One-time refundable **1,000 Robux** publishing fee per game, **or**
- One-time refundable **50,000 Robux** expedited review, **or**
- Active **Roblox Plus or Premium for 2 consecutive months**

**Evaluation (All ages):** Game starts on 16+; needs ~**100 unique Highly Engaged Player** plays in 60 days, then safety review, then Kids/Select eligibility. Track in Creator Hub → Publish Settings → Manage Audience.

**Practical implication for Bears Bootcamp:**  
For “son + friends only,” you often **do not** need full All-ages discovery. Paths:

1. **Team Create + Early testers (≤10)** — fastest for a small friend group.  
2. **Private servers** after the experience is public (can be free) — invites/friends only.  
3. **Trusted Friends / 16+** — limited for 8–14 friends unless parents complete age checks and friend/trust settings allow access.  
4. Full **All ages** — only if you want schoolmates discovering it on Roblox Kids/Select.

**Uncertainty:** Exact “Trusted Friends” eligibility and regional early-tester availability vary; verify in Studio Collaborate / Creator Hub for Cleber’s region.

**Sources:** [How to Publish Games](https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox), [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)

---

## 2. How Roblox experiences are built

### Core pieces

| Piece | What it is |
| --- | --- |
| **Experience (Universe)** | The game listing players open |
| **Place** | One playable map/level inside the experience (can be multi-place later) |
| **Data model** | Hierarchy: Workspace (world), ReplicatedStorage (shared), ServerScriptService (server), StarterPlayer/Gui, Lighting, etc. |
| **Luau** | Roblox’s scripting language (typed Lua dialect) |
| **Team Create** | Real-time co-editing in Studio (great for dad + son map building) |
| **Packages** | Versioned reusable models/assets with update history / AutoUpdate |
| **Assets** | Meshes, images, audio uploaded to Roblox with ownership (user or group) |

### Recommended collaboration style for this family team

**Studio-native first** (no Rojo/Git required for MVP):

1. Cleber owns the experience (or a Roblox Group).
2. Enable **Team Create**; invite son (and maybe one friend) with edit rights.
3. Build map in Workspace; put reusable props (desks, lockers, flags) in **Packages**.
4. Scripts: server in `ServerScriptService`, client in `StarterPlayerScripts` / `StarterGui`, shared modules in `ReplicatedStorage`.
5. Publish place versions often (Studio version history is your undo/backup).

**Later (optional):** Script Sync or Rojo + Git if coding grows; Asset place + packages if art grows. Official workflow comparison: [File-based workflows](https://create.roblox.com/docs/projects/file-based-workflows), [Packages](https://create.roblox.com/docs/projects/assets/packages), [Data model](https://create.roblox.com/docs/projects/data-model).

### Minimal systems for a competitive kids mode

- Lobby / team select  
- Round timer + win/lose  
- Teams (TeamService or custom)  
- Tools (paintball gun / flag)  
- Respawn / safe zones  
- Score UI  
- Optional: DataStore for wins (skip for MVP)

---

## 3. Modeling approaches (Maple Bear school exterior)

| Approach | Fit for school replica | Pros | Cons / caveats |
| --- | --- | --- | --- |
| **Roblox Studio native** (Parts, CSG, Terrain) | **Best for MVP** | Fast, Team Create friendly, easy collision, kid can help | Less “architectural” detail; can look blocky if unstyled |
| **Blender → Studio** (FBX/glTF → MeshPart) | Best for landmark façade | Real silhouette, windows, roof lines | Learning curve; triangle budgets; collision fidelity; UV/textures |
| **Marketplace / Creator Store kits** | Good for interiors/props | Speed (desks, playground, trees) | License/permission; visual mismatch with real school; avoid trademarked kits |
| **AI-assisted** (concept images, mesh helpers) | Moodboards / texture ideas | Speeds ideation | Mesh quality uneven; still need manual cleanup; don’t paste copyrighted school logos as textures without rights |
| **Photogrammetry** (photos → 3D) | Tempting for “exact” school | Authentic look | Heavy meshes, messy topology, privacy (kids/staff in photos), IP/likeness of buildings, poor collision; **not recommended for v1** |

### Recommended build method for Maple Bear centerpiece

1. **Blockout in Studio** at real-ish proportions (footprint, floors, main entrance, playground, parking/field).  
2. Walk the exterior with the kids: “What makes it feel like our school?” (color, logo wall, gym, playground shape)—capture **notes + phone photos for reference only**.  
3. Upgrade the **front façade** and signature landmarks in Blender (or refined Studio modeling).  
4. Keep interiors **simple playable volumes** (hallways as corridors, classrooms as rooms)—don’t CAD the whole campus.  
5. Dress with free/created props; unique colors so it reads as Maple Bear without copying protected brand assets illegally.

**Blender → Studio checklist:** Configure Blender units for studs; export FBX/glTF correctly; Import in Studio; prefer group ownership for assets; watch triangle counts and collision. Docs: [Blender](https://create.roblox.com/docs/art/blender), [Importer](https://create.roblox.com/docs/studio/importer).

**Legal/privacy caveats:** A private friends game can resemble their school more freely than a public commercial product using Maple Bear branding. For public release, confirm rights to school name, logo, and distinctive architecture; blur/exclude people from any reference photos used as textures.

---

## 4. Safety, privacy, COPPA / teen considerations

### Platform baseline

- Roblox states **COPPA** compliance; parents can access/correct/delete child info via support processes.  
- **Filtered chat** is standard; filters stricter for younger users; under-13 personal info heavily blocked.  
- Voice / unfiltered chat is gated to age-checked / trusted contexts—not something to rely on for an 8–14 friend group.  
- Creators must follow **Community Standards** and content maturity ratings.

### Design rules for this kids game

| Do | Don’t |
| --- | --- |
| Prefer **private servers** or early testers for friend play | Push strangers into kids’ lobbies |
| Keep maturity **Mild/Minimal** (no gore, realistic guns, horror, gambling) | Use realistic firearms or blood; call weapons “paintball markers / blasters” |
| Use platform chat or disable chat | Build custom unfiltered chat / text boards for free typing |
| No collecting real names, school address, photos in-game | Ask for personal info or off-platform contact |
| Soft competition, clear rules, report-friendly | Grief tools, pay-to-win bullying, harassment mechanics |
| Parent-visible private server invites | Public Discord mandatory for kids |

### Private vs public

| Option | When to use |
| --- | --- |
| **Unpublished + Early testers (≤10)** | First playtests |
| **Public + free private servers** | Ongoing “friends only” after publish; creator enables private servers in Creator Hub |
| **Public matchmaking** | Only after safety pass, rating, and Cleber wants discovery |

Private servers: creator enables them; price can be **0 Robux**; owner invites friends / named users / link. Under-13 join rules depend on parental privacy settings—friends usually need to be Roblox friends first.

**Sources:** [Privacy Policy](https://en.help.roblox.com/hc/en-us/articles/115004630823-Roblox-Privacy-and-Cookie-Policy), [Safety & Civility](https://en.help.roblox.com/hc/en-us/articles/4407444339348-Safety-Civility-at-Roblox), [Private servers docs](https://create.roblox.com/docs/production/monetization/private-servers), [Private/VIP FAQ](https://en.help.roblox.com/hc/en-us/articles/205345050-Private-VIP-Servers-FAQ)

---

## 5. Monetization (optional, kid-friendly)

**Default recommendation for v1: no monetization.** Focus on play. If later:

| Method | Kid-friendly use | Avoid |
| --- | --- | --- |
| **Passes (Game Passes)** | Cosmetics (hat, trail), exclusive lobby color—**never** required for fair play | Power that wins matches |
| **Developer Products** | Optional emotes / one-off cosmetics | Ammo paywalls, revive spam |
| **Private servers** | Free for family; or tiny Robux if sustaining costs | Expensive gate to play with friends |
| **Creator Rewards** | Passive if public & engaging (engagement payouts replaced older Premium Payouts ~Jul 2025) | Designing only for payouts |
| **Subscriptions** | Skip for kids MVP | Recurring pressure |

Guidelines: transparent offers, no fake scarcity / countdown lies, soft language (“View item” not “BUY NOW”), use PolicyService where random Robux rewards are involved.

**DevEx** (cash out) needs eligibility thresholds—irrelevant until real earnings exist.

**Sources:** [Monetize games](https://create.roblox.com/docs/monetize-experiences), [Monetization guidelines](https://create.roblox.com/docs/production/monetization), Creator Rewards announcement (DevForum, Jun 2025)

---

## 6. Top / sticky Roblox genres (why kids stay)

Snapshot of **tracked live players** (third-party trackers, ~Dec 2026—directional, not official Roblox census):

| Genre cluster | Approx. share of tracked players | Sticky patterns |
| --- | --- | --- |
| **Simulation / Tycoon / Idle** | Largest (~35–40% in multi-tracker samples) | Progression, collection, “one more upgrade,” social flex |
| **Survival** | High teens % | Tension + rounds + mastery |
| **Roleplay / Avatar life** | Very high for **kids 7–12** favorites | Identity, hangout, imagination (Brookhaven, Adopt Me, dress-up) |
| **RPG / Action** | Strong | Goals, combat fantasy, grind loops |
| **Shooter** | Smaller % but dedicated | Skill expression, short matches |
| **Obby** | Classic, smaller share | Easy “try again,” creator-friendly |
| **Tower Defense / Party** | Niche but sticky when polished | Waves, co-op, parties |

**Kids research signal (Childwise / Kidscreen, 2025):** ages 7–12 favorites skewed to **chill roleplay / self-expression / sim** (e.g. Grow a Garden, Dress to Impress, Brookhaven, Blox Fruits, Adopt Me)—not pure high-octane shooters. Boys 10–14 often still love **action + friends** (Jailbreak-like, BedWars-like, paintball).

**Sticky gameplay ingredients (apply to any mode):**

1. **Clear 30–90s micro-goal** (capture, tag, deposit, survive wave)  
2. **Round structure** so losses reset fast  
3. **Social unit** (friends on a team / private server)  
4. **Readable identity** (map landmark + team colors)  
5. **Light progression** (wins, cosmetics, titles)—without homework grind for MVP  
6. **Update cadence** later (new map area / seasonal event)—optional after fun exists

**Sources:** StatRoblox / RoVitals / Rodex genre trackers (Dec 2026 samples); [Kidscreen kids favorites](https://kidscreen.com/2025/10/17/which-roblox-games-are-kids-favorites/); [Roblox 2025 Replay](https://about.roblox.com/newsroom/2025/12/roblox-replay-decoded-search-style)

---

## 7. Candidate modes for THIS project

Context: ages ~8–14, Maple Bear school as **centerpiece**, dad + son builders, fun > esports.

| Mode | Pros (age + map) | Cons | Build difficulty | Verdict |
| --- | --- | --- | --- | --- |
| **Team paintball** | Soft fantasy weapons; short matches; school yards/halls as cover; easy for mixed ages | Can become spawn-campy; needs good hit feedback | Medium | Strong secondary / shared core |
| **Capture the Flag (CTF)** | Perfect “two bases + school middle”; objectives teach teamwork; school is the prize path | Needs clear flag rules & anti-troll | Medium | **Best primary** |
| **Police vs bandits (Jailbreak-lite)** | Role fantasy kids love; school as “HQ / heist target” | Balancing chase, jail, grief; more systems (vehicles?, inventory) | High | Good **v1.5** expansion |
| **BedWars-lite** | Sticky progression (resources → base → fight) | Complex economy; kids argue over destroyed bases; school model less central than islands | High | Later / optional |
| **Roleplay school + battles** | Matches kids’ hangout tastes; school shines | Weak “game” without a loop; hard to moderate free RP | Low art, high design risk | Lobby / between-rounds layer only |
| **Obby around campus** | Easy first build | Low multiplayer stick for “play together” goal | Low | Side activity, not core |

### Mode recommendation (primary)

**Primary: Capture the Flag with paintball blasters** on a Maple Bear campus arena.

- **Teams:** Red Bears vs Blue Bears (or school house colors).  
- **Map role:** School building is the **neutral centerpiece**—flags at playground/field ends; halls and courtyards as mid-fight routes.  
- **Tone:** Bright, cartoon, no blood; hit = paint splash + tag meter or HP.  
- **Between rounds:** 60–90s lobby in school courtyard (light roleplay hangout without making RP the product).

**Why this over pure cops/robbers or BedWars for MVP:** fewer systems than Jailbreak/BedWars, stronger use of a single landmark school, clearer win condition for mixed skill ages, still “battlefield” fantasy Cleber asked for.

---

## 8. Recommended tech stack & team roles

### Tech stack (non-pro family)

| Layer | Choice |
| --- | --- |
| Editor | Roblox Studio + Team Create |
| Language | Luau (Studio scripts; learn with Creator Hub tutorials) |
| Versioning | Studio place Version History + occasional “Publish as” backups |
| Art | Studio parts → selective Blender meshes for façade |
| Audio | Creator Store / free SFX (respect licenses) |
| Collaboration | Roblox Group (optional but cleaner for ownership) |
| Playtests | Early Testers → free Private Servers |
| Advanced later | Rojo + Git, packages Asset place—only if needed |

### Roles (dad + son ± friends)

| Role | Who | Owns |
| --- | --- | --- |
| **Producer / account owner** | Cleber | Parent account, 2FA, ID verify, publishing, private servers, safety |
| **Creative lead / playtester-in-chief** | Son | “Is this fun?”, school likeness checklist, friend invites |
| **Level designer** | Dad + son | Greybox map, cover, spawn points, flag pads |
| **Scripter** | Cleber (primary) or older friend | Teams, tools, rounds, UI |
| **Prop artist** | Whoever enjoys modeling | Desks, playground, logo wall (non-infringing) |
| **QA friends** | 2–4 classmates | Join early tests; report bugs verbally |

Keep scope: one place, one mode, one school landmark.

---

## 9. MVP → v1 → polish roadmap (non-pro first game)

Effort assumes **part-time hobby** (evenings/weekends), learning as you go. Ranges are **uncertain**; first-timers usually land on the long end.

### MVP — “Friends can play CTF on a school-shaped map”

**Features**

- Greybox Maple Bear exterior + simple courtyard/fields  
- 2 teams, spawns, paintball tool (ray/projectile), paint hit feedback  
- Flag capture + return, score to N, rematch  
- Basic UI (score, timer)  
- Playable via Early Testers and/or published + **free private server**

**Effort:** ~15–40 focused build hours (often ~1–2 months of weekend hobby for first-timers)

### v1 — “Feels like our school + better game”

**Features**

- Recognizable façade + 2–3 signature landmarks  
- Tuned map flow (no spawn traps), sound, VFX polish  
- 1 alternate sub-mode (e.g. Team Deathmatch / paint percent)  
- Soft cosmetics earnable by wins (free)  
- Stable private-server workflow for friend nights

**Effort:** additional ~20–50 hours after MVP

### Polish — “Showable / maybe public”

**Features**

- All-ages publishing path if desired (fee/sub + evaluation)  
- Content rating Mild/Minimal; safety pass  
- Optional cops/robbers weekend event mode  
- Performance pass, onboarding tutorial, seasonal lobby  
- Optional cosmetic Game Passes (never pay-to-win)

**Effort:** additional ~30–80+ hours; evaluation wait is external

### Risk register

| Risk | Mitigation |
| --- | --- |
| Scope creep (full school CAD + 4 modes) | Lock one mode until 10 fun friend sessions |
| Under-13 can’t join | Parents link accounts; friend each other; early tester / private server settings |
| Publishing surprises | Re-read Creator Hub eligibility the week you publish |
| Son loses interest | Co-design weekly; ship tiny visible wins |
| Brand/IP issues if public | Rename / fictionalize school branding for public listing |

---

## 10. Recommended primary mode + map + MVP + open questions

### Recommended primary mode

**Capture the Flag with kid-safe paintball combat**, framed as **Bears Bootcamp** (house teams), Maple Bear campus as the arena heart.

### Map concept

- **Center:** Stylized Maple Bear main building (entrance, colors, playground silhouette kids recognize).  
- **Ends:** Two team bases on fields/parking sides with flag stands.  
- **Mid:** Courtyard + side halls as risk/reward routes.  
- **Vertical:** Rooftop/balcony peek spots (limited) for drama without sniper dominance.  
- **Lobby:** Courtyard fountain/bench area between rounds.

### MVP feature list

1. Join → auto-balance 2 teams  
2. Paintball blaster (fair, same stats)  
3. Flags + capture rules + scoreboard  
4. Round end → rematch  
5. Maple Bear greybox centerpiece that kids say “that’s our school!”  
6. Private / early-tester play for invited friends only  
7. No monetization, no custom chat, Mild tone

### Open questions for Cleber

1. Is the first audience **only son + known friends** (≤10), or do you also want **classmates discovering** it publicly?  
2. Which ages are in the core friend group (any under 9 / under 13)?  
3. OK to fictionalize the school name/logo for a public listing, or keep likeness private-only?  
4. Preferred session length: **10-minute CTF nights** or longer hangout + occasional battles?  
5. Who will own scripting time—Cleber solo, or a teen friend who already knows Studio?  
6. Devices: mostly PC, tablet, phone? (affects UI and aiming)  
7. Any hard “no” content (guns even paintball-styled, PvP competitiveness)?  
8. Should cops/robbers be a **future mode** or must it ship in v1?  
9. Country/region for accounts (affects chat, early testers, ratings)?  
10. Budget comfort: free-only vs Plus/Premium for publishing convenience (~2 months) vs 1,000 Robux fee if going All ages?

---

## Appendix — Key official links

- Studio setup: https://create.roblox.com/docs/studio/setup  
- Kids & Select publishing: https://create.roblox.com/docs/production/publishing/kids-and-select  
- Publish games (Support): https://en.help.roblox.com/hc/en-us/articles/203313890-How-to-Publish-Games-on-Roblox  
- Parental controls: https://about.roblox.com/parental-controls  
- Private servers: https://create.roblox.com/docs/production/monetization/private-servers  
- Packages: https://create.roblox.com/docs/projects/assets/packages  
- Blender pipeline: https://create.roblox.com/docs/art/blender  
- Monetization: https://create.roblox.com/docs/production/monetization  
