# First Studio playtest — school night in Pinheiral

Cleber and Lorenzo, ages 9–14. Night school in the city Pinheiral, no gore, friendly fire off. Portuguese and English.

Do not publish the Experience. Save the place in Studio (File → Save) so the two of you can open it again. Stay signed in as **Lbviscontigamer**.

## Boot

From the repo:

```bash
rojo serve default.project.json
```

Studio → Rojo plugin → Connect → **Play**.

On Play the server builds `Workspace.School` and `Workspace.City` (Pinheiral: houses, mansions, hospital, police, mall, ring-road zombie spawns). You spawn in the school hall with a knife, 100 health, and 0 Coins. Materials come from house chests.

The HUD uses the safe area. The locale pill reads **PT · en** or **pt · EN**.

## What to try (one player)

| Step | What to do | What “good” looks like |
| --- | --- | --- |
| 1 | Look around the lobby | Red, white, and black school. Night. Rooms readable. You cannot walk out through the fence. |
| 2 | Open **Loja / Shop** at the secretariat desk | Hammer is 80 Coins and looks unaffordable. The line “Coins são as moedas do jogo.” / “Coins are the game’s money.” shows once. |
| 3 | Hold the crate prompt | **+4** pieces. The crate goes gray. |
| 4 | Tap **Construir / Build**, pick **Muro / Wall**, click the ground inside the fence | A wall snaps to the 4-stud grid and costs 3 pieces. |
| 5 | Tap **Pronto / Ready** | The 60 second build ends early and wave 1 starts. Five shamblers if you are alone. The count shows the full wave, including any still in line. |
| 6 | Knife a shambler | It falls and turns into gray cubes that disappear. You gain Coins. |
| 7 | Clear the wave | **+40 Coins**. After one solo wave that is 5 kills × 8 plus 40, which is exactly one hammer (80). Buy it at the desk. |

A solo player who reaches 0 health loses the place. **Downed + revive needs two players** (Test → Start Server → 2 Players). The downed player holds still. The friend holds the prompt for 2.5 seconds within 10 studs. They get up at 50 health. Another 30 damage finishes them. There is no bleed-out timer.

## Two players

Same school. Wave size is the multiplier times the squad (5, 10, 30) capped at five players. Both of you tap Ready to start early. Breaks last 45 seconds, health returns to 100, and cover stays.

Zombies win only if every player is dead. There is no lose-by-timer. After the clock hits 0 the banner says to finish the ones still here, including any that were waiting in line.

## If something is missing

Output should contain `[Bears Bootcamp] Server ready — school defense` and `opening build`. If the map is empty, Play again so the server script runs. Do not publish to fix it.
