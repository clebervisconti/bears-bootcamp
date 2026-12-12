# First Studio playtest — Cleber + Lorenzo (~11)

Short checklist for the **dad + son Lorenzo-ready** session after the gameplay pass. Keep it fun; fix only what blocks play.

Languages: **PT + EN** (top-right toggle). Tone: kid-safe paintball action.

**Honest solo note:** Hub missions work alone. CTF has **no bots** in MVP — Join alone is fine for pad/blaster practice, but a real capture fight needs **dad or a friend** (ideal **2–4 per team**).

---

## Before you open Studio (5 minutes)

1. Pull latest `main` on the machine with the repo.
2. Install tools once: `rokit install` (or `aftman install`).
3. Cleber signed into Studio as experience owner; Lorenzo invited to **Team Create** with Edit (see [`STUDIO_SETUP.md`](STUDIO_SETUP.md)).
4. Agree roles for the hour: **Lorenzo drives camera / walking missions**; Cleber watches Output + toggles language once.

## Boot the place

```bash
rojo serve default.project.json
```

Studio → Rojo plugin **Connect** → **Play** (or Play Solo first, then Start Server + 2 Players for CTF).

On Play, the server builds `Workspace.Campus` (greybox). Named pads are listed in [`GREYBOX_BINDINGS.md`](GREYBOX_BINDINGS.md).

## Session A — Hub missions (solo-friendly, ~10–12 min)

Goal: both of you understand the **left Campus panel** + red neon waypoint ball.

| Step | What to do | What “good” looks like |
| --- | --- | --- |
| 1 | Read welcome + hint on the left | PT/EN copy readable; hint mentions missions + CTF with a friend |
| 2 | Start **Welcome tour** | Teleport near school door; objective shows `1/3`; **red waypoint** floats on the next pad |
| 3 | Touch door → court → courtyard | Objective advances with “Objective done!” flash; Missions/Tier bump at end with **Missão concluída!** |
| 4 | Start **Courtyard delivery** | Pickup at welcome board → **red PKG box** welded on character → walk **out** of courtyard → walk **back in** to deliver (must leave pad; no instant finish) |
| 5 | Toggle **Idioma / Language** | All HUD strings switch; no raw keys like `ObjVisitDoor` |

If a pad is missing, check Output for `[BindToGreybox]` and the name table in `GREYBOX_BINDINGS.md`.

## Session B — Capture the Flag (2 players ideal, ~15 min)

Use **Start Server** + two clients (Cleber + Lorenzo), or Team Create friends.

| Step | What to do | What “good” looks like |
| --- | --- | --- |
| 1 | Both click **Join CTF** (or touch red `CtfQueuePad`) | Solo Join shows **need a friend** toast; with 2+, roster shows Red/Blue `n/4`; thin lobby still starts in Studio |
| 2 | Countdown → blaster in backpack | Spawn faces midfield; **~4.5s spawn protection** (can’t shoot / can’t be painted); flag stands show **FLAG A / FLAG B** labels |
| 3 | Steal enemy flag → return while your flag is home | Toast + **capture fanfare** burst; score updates; first to **3** wins |
| 4 | Get painted | Hit marker `+` for shooter; respawn on a **random back-base spawn**; brief protect again |
| 5 | Mid-match **Leave** | Teleport **back to campus hub** (not stranded midfield); blaster stripped |
| 6 | Join while a match is Active | Toast: match in progress (not a silent no-op) |
| 7 | Round end → **Rematch** | Queue kept; next countdown |

Ideal party size later: **2–4 per team**. Studio allows fewer so dad can smoke-test alone.

**Do not** stand on `Hub_ProgressionPad` during a mission expecting CTF — that pad only queues if you are **not** on a mission. Use the Join button or `CtfQueuePad`.

## What to write down after the session

- Fun? Frustrating? (one sentence each from Lorenzo)
- Any HUD string still showing a raw key?
- Delivery still feel too fast / unclear?
- Spawn camping still feel unfair?
- CTF more fun with two than solo practice?

Then compare with [`PRODUCT_ROADMAP.md`](PRODUCT_ROADMAP.md). Façade / HUD chrome polish may land from a parallel designer pass — skip big art changes in this playtest.

## Quick map of HUD

| UI | Where |
| --- | --- |
| Campus missions | Left panel |
| Mission waypoint | Red neon ball + label above next pad |
| Package while carrying | Red `PKG` box on character |
| CTF score / roster / timer | Top center |
| Join / Leave / Rematch | Bottom right |
| Paint HP (+ spawn protect) | Bottom left |
| Hit marker | Center briefly on paint hit |
| Language | Top right |

## Related docs

- [`STUDIO_SETUP.md`](STUDIO_SETUP.md) — accounts, Rojo, Team Create, publish path  
- [`GREYBOX_BINDINGS.md`](GREYBOX_BINDINGS.md) — pad names Hub/CTF bind to  
- [`GREYBOX.md`](GREYBOX.md) — campus layout / rebuild notes  
- [`PRODUCT_ROADMAP.md`](PRODUCT_ROADMAP.md) — MVP vs post-MVP  
