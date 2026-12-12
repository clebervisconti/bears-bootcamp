# Roblox Studio setup — Bears Bootcamp

For **Cleber** (adult creator account) + **son** (Team Create collaborator). Scripts live in Git (this repo) and sync with **Rojo**; the map is built in Studio.

## Accounts

1. Cleber: adult Roblox account, **2FA** on, age check when you need Early Testers / All-ages.  
2. Link parent ↔ child accounts (Parent Linked Accounts) before kid playtests.  
3. Son signs into Studio with his account after Cleber invites him to Team Create.

Official: [Studio setup](https://create.roblox.com/docs/studio/setup) · [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select)

## Install Studio

1. Creator Hub → Download Studio (Windows 10+ / macOS 10.14+; 8 GB RAM recommended).  
2. Sign in as the **experience owner** (Cleber).  
3. Create a new experience/place named **Bears Bootcamp** (or connect an existing place).

## Rojo sync

1. On the machine with this repo:

   ```bash
   rokit install   # or: aftman install
   rojo serve default.project.json
   ```

2. In Studio, install the **Rojo** plugin (see [Rojo docs](https://rojo.space/docs/v7/getting-started/installation/)).  
3. Click **Connect** → default `localhost:34872`.  
4. Confirm tree mapping:

   | Disk | DataModel |
   | --- | --- |
   | `src/shared` | `ReplicatedStorage.Shared` |
   | `src/server` | `ServerScriptService.Server` |
   | `src/client` | `StarterPlayer.StarterPlayerScripts.Client` |

5. Keep scripts in `src/`. The **greybox campus** is generated at runtime into `Workspace.Campus` (see [`GREYBOX.md`](GREYBOX.md)) — Rojo does not own that folder, so Studio map edits under `Campus` are safe unless you delete it and let the builder recreate it.

## Team Create (dad + son)

1. Studio → **Collaborate** / Team Create → enable.  
2. Invite son with **Edit** permission.  
3. Agree on a simple rule: son owns map/props passes; Cleber (or agents) own Luau in Git — sync often so Studio scripts match `main`.  
4. Publish place versions frequently (Studio version history = undo/backup for the map).

## Playtesting

| Stage | How |
| --- | --- |
| Local | Play Solo in Studio after Rojo connect |
| Friends ≤10 | Early Testers (age-check path) |
| Ongoing friends | Publish + **free private servers** |
| Public under-16 discovery | All-ages / Kids+Select when ready |

Full Cleber-facing publish guide (accounts, fees uncertainty, parent controls, checklist before Lorenzo + friends online): **[`ROBLOX_PUBLISH.md`](ROBLOX_PUBLISH.md)**.

Keep maturity **Mild/Minimal**, use Roblox filtered chat, no in-game collection of real names/addresses.

## Campus reference & greybox

Likeness cues (massing + red/white/black): see [`REFERENCE.md`](REFERENCE.md).

- Primary site: [mbap-ampliacao.netlify.app](https://mbap-ampliacao.netlify.app) (Alto de Pinheiros / Vila Leopoldina expansion)  
- **Inspired branding only** for public release — no official logos/trademarks  
- Team A ≈ red bears · Team B ≈ blue bears (CTF readability)

## First dad + son session

Use the dedicated checklist: **[`FIRST_PLAYTEST.md`](FIRST_PLAYTEST.md)** (hub tour → delivery → 2-player CTF, what to note).

## Playtest gameplay MVP (Hub + CTF)

1. `rojo serve` + Connect in Studio.  
2. **Play Solo** — `GreyboxBuilder` creates `Workspace.Campus`; if named parts are missing, `BindToGreybox` adds matching test pads.  
3. **Hub:** left panel → start **Welcome tour** or **Courtyard delivery**; you teleport near the first objective; watch step `1/N` + Missions/Tier on the leaderboard.  
4. **CTF:** click **Join CTF** (or touch `CtfQueuePad`) → roster shows Red/Blue `n/4` → countdown → paintball blaster; steal the enemy flag, return to your base while your flag is home. Spawns are behind the base with short spawn protection.  
5. Toggle **Idioma / Language** (top-right).  
6. After round end, **Rematch** button or `RematchPad`.  

Named pad list: [`GREYBOX_BINDINGS.md`](GREYBOX_BINDINGS.md).

**Tip:** `Hub_ProgressionPad` only auto-queues CTF when you are **not** on a mission (avoids yanking you out of the tour). Prefer the Join button or `CtfQueuePad` for CTF.

## Next after sync works

1. **Play** once with Rojo connected — greybox builds from [`GREYBOX.md`](GREYBOX.md) / [`REFERENCE.md`](REFERENCE.md).  
2. Run [`FIRST_PLAYTEST.md`](FIRST_PLAYTEST.md) with Cleber + son.  
3. Follow [`PRODUCT_ROADMAP.md`](PRODUCT_ROADMAP.md) for remaining MVP / post-MVP scope.
