# Greybox bindings (gameplay)

Gameplay binds to **`Workspace.Campus`** parts by the stable names in `src/shared/Greybox/Names.luau`.

The campus greybox worker owns massing/art (`GreyboxBuilder` + `docs/GREYBOX.md` on the map branch). **This gameplay branch only uses `BindToGreybox`** — it does not regenerate the campus.

If `Campus` / named parts are missing at server start, `BindToGreybox` creates **minimal test pads** with the **same names** so Studio playtests work. When a full campus is present (`GreyboxBuilt = true`), only missing gameplay-only pads (`CtfQueuePad`, `RematchPad`) are added.

## Names Hub / CTF use

| Name | Role |
| --- | --- |
| `Hub_WelcomeBoard` | Delivery pickup · hub cue |
| `Hub_MissionSlot_1` / `_2` | Mission volumes (`MissionId` attrs on map branch) |
| `Hub_ProgressionPad` | Hub return pad · touches join CTF **only if no active mission** |
| `School_Entrance` | Welcome-tour objective 1 |
| `Court_A_Floor` | Welcome-tour objective 2 |
| `Courtyard_Pad` | Welcome-tour objective 3 · delivery dropoff |
| `Base_A_Floor` / `Base_B_Floor` | Capture zones |
| `FlagStand_A` / `FlagStand_B` (+ `FlagAnchor`) | Flag homes |
| `Spawn_A_1..4` / `Spawn_B_1..4` | Team respawns (behind flag / map edge; CTF picks a random pad) |
| `Flag_A` / `Flag_B` | Optional; server spawns flags if missing |
| `CtfQueuePad` / `RematchPad` | Gameplay-only (created if absent) |

Playtest order for Cleber + son: [`FIRST_PLAYTEST.md`](FIRST_PLAYTEST.md).

## Parallel-map rule

- Do **not** ship a second campus builder from the gameplay PR.
- Map worker: keep names/attributes in `Names.luau` / `docs/GREYBOX.md`.
- Gameplay worker: `BindToGreybox` + services only.
