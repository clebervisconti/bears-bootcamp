# Campus reference — greybox notes

**Public build rule:** inspired branding only. Use **massing + colors + vibe**. Do **not** copy official Maple Bear logos, wordmarks, or trademarks into the Roblox experience or repo assets unless Cleber later confirms permission.

## Primary reference URL

[Ampliação do Campus Vila Leopoldina — Maple Bear Alto de Pinheiros](https://mbap-ampliacao.netlify.app)

Cleber shared this site as the likeness cue pack for **Alto de Pinheiros / Vila Leopoldina**. Open it (and its project perspective image) while greyboxing in Studio.

## Massing cues (recognize, don’t photoreal)

From the expansion project description and campus perspective:

| Cue | Greybox intent |
| --- | --- |
| **Main building** | Dominant multi-level school block in the **center** of the map (CTF mid-fight landmark) |
| **Courtyard façade** | White body + **black window grid/mullions** + ground **dark glass** band + **red** cornice / feature panel / entrance posts — readable from courtyard mid-fight |
| **Upper floor expansion** | Extra storey / roof mass + simple green roof pads so the silhouette reads “taller school,” not a flat box |
| **Accent tower** | Tall thin **red** vertical with black cap (stair/elevator cue) |
| **Sports court (quadra)** | Outdoor court volume beside/near the main building — covered in real life; keep a readable court footprint for play (cover optional for visibility, matching the site’s note that the ground court stays covered) |
| **Convívio / play areas** | Courtyard, hangout pads, and open play strips between building and fields — hub missions + between-round lobby |
| **Fields / ends** | Open ground on opposite sides of campus → **CTF bases + flag stands** |
| **Circulation** | Side routes and mid courtyard as risk/reward paths between bases; school lobby is a **simple hollow playable volume** (door on courtyard face) |

Kids should walk the greybox and say “that feels like our school” from **shape + color**, not from a CAD clone. Do **not** place maple-leaf marks or other trademark-like logos — use a **geometric red feature panel** instead.

## Color palette (locked product)

| Role | Color | Notes |
| --- | --- | --- |
| Primary school | **Red** | Façade accents, team A / Red Bears |
| Body / trim | **White** | Large wall planes, frames |
| Details | **Black** | Window grids, edges, railings, contrast |
| CTF Team B | Blue (readability) | Not a school trademark — competitive clarity only |

Config constants live in `src/shared/Config.luau` (`SchoolRed` / `SchoolWhite` / `SchoolBlack`).

## What not to pull from the site

- Official logo PNGs (e.g. site header marks) as in-game textures  
- Trademarked names as the public experience title beyond our working name **Bears Bootcamp**  
- Photos of students/staff as textures  

Private phone photos for builder reference stay **out of the public repo**.

## Named gameplay pads

Hub/CTF bind to `Workspace.Campus` names in [`GREYBOX.md`](GREYBOX.md) / [`GREYBOX_BINDINGS.md`](GREYBOX_BINDINGS.md). The runtime builder creates the campus; `BindToGreybox` fills only missing gameplay pads (e.g. queue/rematch).

## Workflow

1. Open the Netlify reference beside Studio.  
2. Run the **greybox builder** (`src/server/Greybox/GreyboxBuilder.luau`) via Rojo Play — see [`GREYBOX.md`](GREYBOX.md) for names and steps.  
3. Paint / tweak red / white / black early so likeness reads before detail.  
4. Keep pad names stable for Hub/CTF binds ([`GREYBOX_BINDINGS.md`](GREYBOX_BINDINGS.md)).  
5. Façade likeness is now in the greybox builder (courtyard-facing shell); further mesh polish is optional post-MVP.
