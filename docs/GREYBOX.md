# Greybox campus — naming & Studio

Playable **greybox** for Bears Bootcamp. Massing and colors are **inspired by** the Leopoldina / Alto de Pinheiros campus ([reference site](https://mbap-ampliacao.netlify.app)); no official logos or trademarks in-game. See also [`REFERENCE.md`](REFERENCE.md).

## How Cleber opens it (Rojo + Studio)

1. Clone / pull this repo and install the toolchain (`rokit install` or `aftman install`).
2. From the repo root:

   ```bash
   rojo serve default.project.json
   ```

3. Open Roblox Studio → your **Bears Bootcamp** place → install/connect the **Rojo** plugin to `localhost:34872`.
4. Press **Play** (or Play Solo). On server start, `GreyboxBuilder` creates `Workspace.Campus` automatically.
5. Walk the map: school mid → courtyard → court/bases north & south. Spawns are live `SpawnLocation`s.

Scripts stay under `src/` (synced by Rojo). Geometry is **runtime-built** under `Workspace.Campus` so Rojo does not wipe the map. Rebuild after deleting `Campus`, or call `GreyboxBuilder.build(true)` from the command bar in a running session.

| Disk | DataModel |
| --- | --- |
| `src/shared/Greybox` | `ReplicatedStorage.Shared.Greybox` |
| `src/server/Greybox` | `ServerScriptService.Server.Greybox` |

## Layout (top-down)

```text
        −Z  Team B (Blue)  Court_B + FlagStand_B + Spawn_B_*
                    ↑ mid cover / approach
              School centerpiece + MissionHub (courtyard side)
                    ↓ mid cover / approach
        +Z  Team A (Red)   Court_A + FlagStand_A + Spawn_A_*
```

- **School:** white main + upper storey, east/west wings, red accent tower, black window strips.
- **Courtyard / mid fight:** pads between school and fields; black cover blocks for CTF fights.
- **Courts:** blue play surfaces under translucent white covers with red posts (covered-quadra cue).
- **Mission hub:** named volumes + `HubBind` attachments for the Hub worker to wire remotes later.

## Stable Instance names

**Do not rename** these without updating Hub/CTF. Constants also live in `src/shared/Greybox/Names.luau`.

### Root

| Path | Role |
| --- | --- |
| `Workspace.Campus` | Root folder; attribute `GreyboxBuilt = true` |

### School (`Campus.School`)

| Name | Role |
| --- | --- |
| `School_MainBlock` | Primary Leopoldina mass |
| `School_UpperFloor` | Extra storey silhouette |
| `School_WingEast` / `School_WingWest` | Side wings |
| `School_AccentTower` | Red vertical accent |
| `School_WindowStrip_1..3` | Black façade grids |
| `School_Entrance` | Canopy / entry cue |

### Courtyard (`Campus.Courtyard`)

| Name | Role |
| --- | --- |
| `Courtyard_Pad` | Hangout / mission play pad |
| `Courtyard_MidFight` | Center fight strip |
| `Courtyard_PlayStrip` | Side play strip |

### Mission hub (`Campus.MissionHub`) — Hub binds here

| Name | Role | Notes |
| --- | --- | --- |
| `Hub_WelcomeBoard` | Lobby / welcome prompt | Attachment `HubBind` |
| `Hub_MissionSlot_1` | Mission volume | Attr `MissionId = welcome_tour` + `HubBind` |
| `Hub_MissionSlot_2` | Mission volume | Attr `MissionId = courtyard_delivery` + `HubBind` |
| `Hub_ProgressionPad` | Progression / return pad | Attachment `HubBind` |

### CTF (`Campus.CTF`) — CTF binds here

| Name | Role |
| --- | --- |
| `Base_A` / `Base_B` | Team folders |
| `Court_A_Floor` / `Court_B_Floor` | Court footprints |
| `Court_A_Cover` / `Court_B_Cover` | Roof volumes |
| `Base_A_Floor` / `Base_B_Floor` | Colored base pads |
| `FlagStand_A` / `FlagStand_B` | Flag home placeholders |
| `FlagAnchor` | Attachment on each stand (flag weld/spawn point) |
| `Spawn_A_1..4` / `Spawn_B_1..4` | `SpawnLocation`s (teams 2–4) |
| `Cover_A_*` / `Cover_B_*` | Base cover |
| `Cover_Mid_*` | Mid-map cover |

### Attributes

| Attribute | Where | Values |
| --- | --- | --- |
| `GreyboxRole` | Parts / spawns | `FlagStand`, `MissionSlot`, `Cover`, `Spawn`, … |
| `TeamId` | Bases / stands / spawns | `"A"` \| `"B"` |
| `MissionId` | Mission slot parts | matches `MissionTypes` catalog ids |

## What this does **not** include

- CTF scoring, flag pickup, or round flow (CTF worker).
- Mission dialogue / completion logic (Hub worker).
- Façade polish / meshes (post-greybox likeness pass).

Coordinate only through the names and attributes above.
