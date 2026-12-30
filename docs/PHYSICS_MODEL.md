# The physics

Units are metres, seconds, kilograms and radians, whatever a game stores.

## Steps

Hockey moves in steps of 0.05 s with the puck in 6 parts of each. Basketball moves in steps of 1/30 s with finer parts for the ball near the rim. The picture is drawn between the last two steps, so it is one step behind.

## Shared

**Contact** (`physics/bse_contact.gd`). Two bodies meeting along a line lose or swap speed so that their momentum stays the same: each changes by the closing speed × (1 + bounce) × the other's share of the weight. Bounce is 0.08 in basketball; hockey keeps its own number. Checked with 200,000 made-up meetings.

**Curves** (`attributes/bse_curve.gd`). Knots of rating and worth, joined by straight lines, with a unit and a sentence on what it is.

| Curve | Rating | Unit |
|---|---|---|
| hockey `top_speed` | skating | m/s |
| basketball `top_speed` | speed | m/s |
| basketball `push` | agility | m/s² |
| basketball `turn` | agility | how quickly he turns |
| basketball `leap` | vertical | m |
| basketball `strength` | strength | share of a push |
| basketball `reads` | defensive IQ | how soon he reacts |

The first curves give exactly the numbers the games had in their code, so no player got better or worse.

## Hockey only

Skating (`sim/skating.gd`): a push of 6.4, a stop of 8.0 and a turn of 8.6 m/s² for an average skater. Pushing and turning share the grip of the same two skates. Acceleration changes the push by up to 22% either way, and a change of effort builds up at 75 m/s³. The puck (`sim/puck_motion.gd`) slides, flies, stands up and meets boards and posts. A pass or shot needs the blade on the puck.

## Basketball only

`live/live_man.gd` for running, stopping, jumping and hands that have to get to the ball. `live/ball_flight.gd` for flight, spin, rim and board. A shot is a direction and a speed with an error; whether it falls is up to the flight.

## Limits that are watched

`BseReader.limits()` of each sport has the widest place and the highest speeds that make sense. `BseGuard` looks at every step and the overlay turns red with the first thing that is off.

## Not in it yet

Edge work, balance and pass power as forces of their own in hockey. Those ratings are listed in RATINGS_ENGINE_MAPPING.md. Sticks, limbs and bodies as solid things are being worked on in the hockey game itself and will come over once finished.
