# Bears Bootcamp — Product roadmap

Working title: **Bears Bootcamp**  
Languages: **Portuguese + English**  
The playable loop is **night school defense** (three waves, shop, cover). The CTF and mission rows below are the retired first scaffold.

Visual identity: campus inspired by Maple Bear **Alto de Pinheiros (Leopoldina)** — **red / white / black** details; recognizable, not photoreal. Public branding stays “inspired by” unless trademark permission exists.

Greybox massing cues: [mbap-ampliacao.netlify.app](https://mbap-ampliacao.netlify.app) · builder notes in [`REFERENCE.md`](REFERENCE.md) · named pads in [`GREYBOX_BINDINGS.md`](GREYBOX_BINDINGS.md).

---

## MVP (ship first)

| Slice | Goal | Status |
| --- | --- | --- |
| Open-source scaffold | Rojo/Luau repo, MIT, bilingual stubs, Studio setup docs | [x] Shipped |
| Greybox campus | School centerpiece + CTF bases + mission hubs + cover | [x] Shipped — `GreyboxBuilder` + `docs/GREYBOX.md` (merged #1); gameplay binds via `BindToGreybox` |
| Hub missions | **1–2** short solo/co-op school roleplay missions + progression hook | [x] Shipped — `welcome_tour` + `courtyard_delivery`; waypoints + package prop; delivery leave-pad softlock fixed |
| CTF loop | Teams 2–4, paintball tools, flags, score, longer rounds; **server-authoritative**; rematch/queue | [x] Shipped — flag labels, capture fanfare, leave→hub, honest “need a friend” (no bots), join-in-progress toast |
| Paintball | Kid-safe blaster, server hit detect, respawn | [x] Shipped — ~4.5s spawn protect, hit marker + hit toast, snappier fire |
| PT/EN HUD | i18n hub + CTF chrome + locale toggle | [x] Shipped — Lorenzo strings + kid-readable split score, mission beacons, locale PT·EN pill |
| Dad+son playtest doc | First Studio session checklist | [x] [`FIRST_PLAYTEST.md`](FIRST_PLAYTEST.md) — Cleber + Lorenzo checklist |
| Safety | Mild/Minimal content, platform chat, no personal-data prompts; Early Testers → All-ages path documented | [x] Mild paint-tag combat; Roblox chat as-is; docs note All-ages path |

**MVP success:** 11-year-olds feel the school vibe; fun alone (missions) and with 2–4 friends in CTF; PT/EN UI works.

---

## Post-MVP (iterate)

1. **More missions** + longer progression / unlocks  
2. **Matchmaking & party** size tuning (fill 2–4, strangers OK)  
3. **Façade likeness** — greybox courtyard shell shipped; optional mesh / detail polish next (photos stay private reference)  
4. **Free cosmetics / seasons** — no pay-to-win in early roadmap  
5. Optional **second competitive modes** only after CTF is sticky  

---

## Mode priority (locked)

1. School **roleplay missions** (hub / progression, solo-friendly)  
2. **Capture the Flag** (competitive loop)

Shared combat fantasy: **paintball markers / blasters** (bright paint, no gore, no realistic guns).

---

## Publishing path (reminder)

- Family playtests: Team Create + **Early Testers** (≤10) and/or free **private servers**  
- Public discovery for under-16: Creator Hub **All-ages / Kids+Select** (age check, 2FA, maturity, fee or Plus/Premium path — re-check Hub before paying)

---

## Out of scope for MVP

- Full CAD of the real school  
- Monetization / Game Passes  
- Custom unfiltered chat  
- Cops/robbers or BedWars-like economies  
- Official Maple Bear logos/trademarks without permission  
