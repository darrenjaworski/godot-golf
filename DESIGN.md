# Godot Golf — Design Spec

Ultra-simplistic 2D grid golf game. No physics — dice-based movement on a
tile grid, procedurally generated holes.

## Core Loop (per shot)

1. **Pick a club** — the club's multiplier applies to the die roll.
2. **Aim** — free-angle at any tile on the grid. The line from ball to
   target is rasterized straight (Bresenham-style).
3. **Roll** — 1d6 × club multiplier = max distance for this shot.
4. **Choose distance** — travel the full rolled distance, or any shorter
   distance along the aimed line.
5. **Resolve the path**, tile by tile, applying terrain rules (below).
6. Repeat until the ball is in the hole. Count strokes.

### Green exception

While on the green, the player may skip rolling entirely and take a
guaranteed, zero-variance nudge of 1 or 2 tiles — or still choose to roll
for a longer putt.

## Clubs

| Club   | Multiplier | Notes                                              |
| ------ | ---------- | -------------------------------------------------- |
| Driver | ×3         | Flies over woods (ignores the woods-blocking rule) |
| Iron   | ×2         | Standard ground club                               |
| Wedge  | ×1         | Escapes bunkers cleanly — no next-shot die penalty |
| Putter | green-only | Uses the nudge/short-roll mechanic on the green    |

## Terrain Types

| Terrain | Effect                                                                                              |
| ------- | --------------------------------------------------------------------------------------------------- |
| Tee     | No effect                                                                                           |
| Fairway | No effect                                                                                           |
| Green   | No effect; enables the putting nudge mechanic                                                       |
| Rough   | Landing here shrinks the die for your _next_ shot (mild)                                            |
| Bunker  | Landing here shrinks the die for your _next_ shot (worse than rough); Wedge escapes with no penalty |
| Woods   | Blocks ground clubs — ball stops at the tree tile's edge. Driver flies over.                        |
| Water   | Ball cannot stop here — shot resets to the last valid tile, +1 stroke penalty                       |

Rough and Bunker never block movement — only Woods (for non-Driver clubs)
and Water (always) interrupt a shot.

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
2. Scatter hazards (water, rough, bunker, woods) around/off that
   guaranteed path.
3. Derive **par** from the guaranteed path's length divided by an
   expected average distance-per-shot, plus a small buffer.

## Explicitly Out of Scope (v1)

- Physics/trajectory simulation
- Multiplayer / hotseat
- 18-hole rounds
- A 5th club
