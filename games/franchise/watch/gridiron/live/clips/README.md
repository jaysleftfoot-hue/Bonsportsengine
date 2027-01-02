# Football clips

`throw` and `spin` were here before. General movement (running backwards and breaking, cuts, low start, heavy push, falls) is in
`engine/bse/physics/clips`. Credits: `docs/MOTION_CREDITS.md`.

Checked by numbers (length of the bones, feet that slide while they stand, jumps between frames, knees the wrong way, left against right) and
by eye on drawn figures, not yet on a body in the engine. Nothing in the games uses these clips yet. Time 0 is when the kicking foot is fastest, about when it
meets the ball. All three kick with the right foot; for a left-footed kicker put "mirror": true in the recipe.
The kicks are of a ball in another sport or of none, so the approach and the drop of the ball must be adapted.

| Clip | What he does | Meant for | Source take | License | Length | How good |
|---|---|---|---|---|---|---|
| kick_ground | runs up and kicks a ball from the ground | kick-off, field goal | 11_01, 1.8 to 4.2 s | CMU | 2.4 s | good; fairly short run-up |
| kick_ground_2 | runs up longer and kicks a ball from the ground | kick-off | 10_03, 0.03 to 1.8 s | CMU | 1.8 s | fair; lower follow-through |
| kick_high | two steps and a high swing of the leg | punt | 74_04, 0.6 to 2.1 s | CMU | 1.5 s | fair; a high leg swing without a ball or a drop, a stand-in for a punt |

No free recording was found of a tackle, a block between two men, a snap or a three-point stance.
