# Visual design notes — Bears Bootcamp

Updated: 2026-12-12 (America/Sao_Paulo) · Rockbot Designer

## Goal

Dad + Lorenzo (~11) get a **readable, fun school battlefield**: Leopoldina-inspired red / white / black campus cues, clear CTF silhouettes, and a clean PT/EN HUD — inspired branding only (no trademarks).

## Campus greybox

- **Façade** (prior pass): white shell, glass band, black grid/mullions, red feature panel / parapet / tower.
- **This pass:** court lines + orange borders; base rings/chevrons; flag poles + cloth on stands; cover white caps + team/red stripes; mid stepping cylinders; mission yellow beacons + world labels; `Campus.Props` climbing frames / planters / awnings / benches.
- **Stable binds unchanged:** `School_Entrance`, hub volumes + `HubBind`, `FlagStand_*` + `FlagAnchor`, `Spawn_*`, courts/bases, `Courtyard_Pad`, etc. (`Names.luau` / `docs/GREYBOX.md`).

## HUD / UI

- Split CTF score (red box | blue box), how-to tip while waiting, bigger join/HP chrome.
- Hub: accent bar, larger mission buttons, objective card with step `N/M`.
- Locale pill: `PT · en` / `pt · EN`.
- Copy shortened for kids; gameplay keys from Lorenzo pass kept (`ObjectiveComplete`, `CtfNeedFriend`, …).

## Reference

https://mbap-ampliacao.netlify.app · repo `docs/REFERENCE.md` · `docs/GREYBOX.md`

## Coordinate

Complementary to Lorenzo gameplay on `main` (`3ba05c1`). Design owns massing/UI chrome; gameplay owns softlocks / mission flow / CTF rules.

## Landed

- Branch `cursor/visual-design-pass-64b6` · PR [#7](https://cursor.com/codebase/clebervisconti/bears-bootcamp/pull/7)
- Rebased on `3ba05c1`, merged `--no-ff` + push
- **Merge SHA:** `d2e1cd404add9800918cafa7fec294b6329fbcf1`
