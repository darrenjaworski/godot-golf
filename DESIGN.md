# Godot Golf — Design Spec

Ultra-simplistic 2D grid golf game. No physics — dice-based movement on a
tile grid, procedurally generated holes. Visual language: hand-drawn
"roll-and-write" notebook golf (in the spirit of Paper Apps™ GOLF) — ink
outlines and textured fills on graph paper, square grid.

## Core Loop (per shot)

1. **Aim** — free-angle at any tile on the grid. The line from ball to
   target is rasterized straight (Bresenham-style).
2. **Roll** — 1d6 = max distance for this shot (no clubs — every shot uses
   the same universal die).
3. **Choose distance** — travel the full rolled distance, or any shorter
   distance along the aimed line.
4. **Resolve the path**, tile by tile, applying terrain rules (below).
5. Repeat until the ball is in the hole. Count strokes.

### Green exception

While on the green, the player may skip rolling entirely and take a
guaranteed, zero-variance nudge of 1 or 2 tiles — or still choose to roll
for a longer putt.

## Terrain Types

| Terrain | Effect                                                                                                                                                                |
| ------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Tee     | Every lie applies a flat modifier to the next shot's base 1d6 roll. Tee: **+2**                                                                                       |
| Fairway | Flat roll modifier. Fairway: **+1**                                                                                                                                   |
| Green   | Flat roll modifier: none (0). Also enables the putting nudge mechanic                                                                                                 |
| Rough   | Flat roll modifier: none (0)                                                                                                                                          |
| Bunker  | The ball can fly clean over it. Flat roll modifier: **-1**                                                                                                            |
| Woods   | Always blocks — ball stops at the tree tile's edge                                                                                                                    |
| Water   | The ball can fly clean over it; landing here drops the ball at the last dry tile along the _same shot's path_ (not back to where the shot started), +1 stroke penalty |

Only Woods physically blocks a shot's flight. Water and Bunker never
interrupt the ball mid-flight — they only matter if the ball's final
resting point actually lands on them. Woods can always be blocked safely
because hole generation guarantees a fairway path that never crosses them.

## Wind

Each round gets one random wind, generated once (in `GameState`) and fixed
across all 9 holes of that round — it doesn't change hole to hole:

- **Axis**: 70% horizontal (crosswind), 30% vertical. Because the course
  always runs tee-at-bottom to hole-at-top, vertical wind reads as a
  tail/headwind — it effectively adds or removes distance toward the hole.
  Horizontal wind pushes a shot sideways, off its aimed line.
- **Severity**: 1 (light) to 3 (heavy), chosen at random.
- Shown on the hole flag, which leans and wiggles in the wind's
  axis/direction — lean and wobble amount both scale with severity.

**Effect on a shot**: any shot requesting _more than 2 tiles_ of distance
has a chance to be pushed by the wind after it resolves normally. Chance =
`15% × severity` (15/30/45%). If it triggers, the ball's final resting tile
shifts by the wind vector (clamped to the board). If that shift lands the
ball in water, it's treated as a water hazard (ball drops back to the dry
tile it was on right before the gust, +1 stroke penalty) instead of
resting in the water. Putts, nudges, and the gimme "Putt In" are all short
enough to be immune.

## Round Structure

- 9 holes per round.
- Single-player only.
- Classic stroke play: count strokes per hole, compare to par, sum across
  the round.

## Procedural Generation

Per hole:

1. Carve a **guaranteed connected path** (fairway + green) from tee to
   hole first. This guarantees every generated hole is beatable via a
   "safe" route, even if hazards otherwise surround it.
2. Scatter hazards (water, bunker, woods) around/off that guaranteed
   path. Hazards are kept at least 1 tile clear of the green (which
   itself is a 1-tile radius around the hole), so the pin always has a
   real buffer and never has a hazard sitting flush against the green.
3. Derive **par** from the guaranteed path's length divided by an
   expected average distance-per-shot, plus a small buffer.

## Explicitly Out of Scope (v1)

- Physics/trajectory simulation
- Multiplayer / hotseat
- 18-hole rounds
- Clubs of any kind — one universal die for every shot
