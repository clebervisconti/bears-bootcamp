# Bears Bootcamp

**PT/EN** · Open-source Roblox experience · MIT License

Night **school defense** in the original city **Pinheiral**. The school sits in the middle of a 9×9 block grid (houses, mansions, a hospital, police, a mall). Kid-safe action for ages **9–14** — 1 to 5 friends hold the school trophy for three waves. Zombies walk in from the ring road. The place stays private until Cleber and Lorenzo have played it.

> **Idioma / Language:** UI and docs target **Portuguese + English**. Default in-game copy leans PT; English strings ship in the same i18n tables.

This is **inspired by** a real campus look (colors, massing, vibe) — **not** an official Maple Bear product. Trademarks/logos stay out unless permission is confirmed.

**Greybox reference:** [Campus Vila Leopoldina expansion](https://mbap-ampliacao.netlify.app) (Alto de Pinheiros) — massing/colors in [`docs/REFERENCE.md`](docs/REFERENCE.md); part names + Rojo play steps in [`docs/GREYBOX.md`](docs/GREYBOX.md).

## Who builds this

| Role | Who |
| --- | --- |
| Producers / builders | **Cleber** + **son** (Team Create in Studio) |
| Feedback | Friends / classmates |
| End-to-end delivery | Cursor agents (scaffold → publish path) |

Workflow: edit Luau in this repo with **Rojo**, build the map in **Roblox Studio** (Team Create), sync scripts, playtest, iterate.

## Stack

- **Rojo** — file ↔ Studio sync (`default.project.json`)
- **Luau** — `src/client`, `src/server`, `src/shared`
- **Aftman** or **Rokit** — pin `rojo`, `selene`, `stylua`
- **Roblox Studio** — play the school, save the place locally. Do not publish until Cleber says so.
- **Roblox skills** — `.cursor/skills/` and `AGENTS.md`. Load the matching `roblox-*` skill before changing this project.

## Quick start

### 1. Toolchain

```bash
# Rokit (preferred)
curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash
rokit install

# or Aftman
# aftman install
```

### 2. Serve + Studio

```bash
rojo serve default.project.json
```

In Roblox Studio: install the [Rojo plugin](https://rojo.space/docs/v7/getting-started/installation/), connect to the serve session, then follow [`docs/STUDIO_SETUP.md`](docs/STUDIO_SETUP.md).

### 3. Layout

```text
src/
  client/          StarterPlayerScripts
  server/          ServerScriptService
  shared/          ReplicatedStorage (i18n, Config, Defense)
docs/
  PRODUCT_ROADMAP.md
  STUDIO_SETUP.md
  FIRST_PLAYTEST.md  Cleber + son first Studio session
  ROBLOX_PUBLISH.md  Publish Experience (not a mod store)
  REFERENCE.md       Campus massing / colors (inspired only)
  GREYBOX.md         Runtime greybox names + how to Play in Studio
default.project.json
aftman.toml / rokit.toml
```

Playable loop: **night school defense in Pinheiral**. On Play the server builds `Workspace.School` and `Workspace.City` (`src/server/City/CityBuilder.luau`). Players start with a knife, spend **Coins**, open house chests for wood, stone and metal, and place cover. Three waves (solo quotas 3, 10, 18). PT/EN HUD. How to Play is in [`docs/FIRST_PLAYTEST.md`](docs/FIRST_PLAYTEST.md). The older CTF greybox notes in [`docs/GREYBOX.md`](docs/GREYBOX.md) are retired.

## Product docs

- MVP + post-MVP roadmap → [`docs/PRODUCT_ROADMAP.md`](docs/PRODUCT_ROADMAP.md)
- Studio / Team Create / Rojo / playtest → [`docs/STUDIO_SETUP.md`](docs/STUDIO_SETUP.md)
- **First dad + son playtest** → [`docs/FIRST_PLAYTEST.md`](docs/FIRST_PLAYTEST.md)
- **Publish on Roblox** (Experience / Early Testers / private servers / Kids+Select) → [`docs/ROBLOX_PUBLISH.md`](docs/ROBLOX_PUBLISH.md)
- Campus greybox reference → [`docs/REFERENCE.md`](docs/REFERENCE.md)
- Greybox naming + Play steps → [`docs/GREYBOX.md`](docs/GREYBOX.md)
- Named pad bindings → [`docs/GREYBOX_BINDINGS.md`](docs/GREYBOX_BINDINGS.md)

## License

[MIT](LICENSE) — Copyright (c) 2026 Cleber Visconti and contributors.
