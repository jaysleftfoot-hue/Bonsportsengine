# The physics

Units are metres, seconds, kilograms and radians, whatever a game stores.

## Steps

Hockey moves in steps of 0.05 s with the puck in 6 parts of each. Basketball moves in steps of 1/30 s with finer parts for the ball near the rim. The picture is drawn between the last two steps, so it is one step behind.

## Shared

**Contact** (`physics/bse_contact.gd`). Two bodies meeting along a line lose or swap speed so that their momentum stays the same: each changes by the closing speed × (1 + bounce) × the other's share of the weight. Bounce is 0.08 in basketball and 0.12 in hockey. Checked with 200,000 made-up meetings.

**Solid things** (`physics/bse_solid.gd`). Bodies, limbs, sticks and posts are lines with a thickness. How near two are, how deep in each other, how thick a part is at a place, and when something on its way first meets one. `meets` looks at the whole way of a step while both move, so speed doesn't get anything through: 0 of 2,400 test shots at 12 to 52 m/s, where looking only at the ends of a step misses up to all of them. It costs more than a look at the end, so use it for what is fast and thin.

**Flight** (`physics/bse_flight.gd`). Falling, drag, sliding, a bounce with rubbing and a bounce with spin, coming off the ground at the moment it touched, and the same worked backwards: a throw at an angle, in a time or against the air, a slide that arrives on time. Hockey's puck and basketball's ball both run on it. Weights, air and surfaces stay numbers of the game.

**A ball in the air** (`physics/bse_ball.gd`). For balls the air bends: drag, lift from spin, meeting something that moves and gives way. The baseball prototype runs on it; no finished game does yet.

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

Skating (`sim/skating.gd`): a push of 6.4, a stop of 8.0 and a turn of 8.6 m/s² for an average skater. Pushing and turning share the grip of the same two skates. Acceleration changes the push by up to 22% either way, and a change of effort builds up at 75 m/s³. The puck (`sim/puck_motion.gd`) has the shared flight; its boards, glass, posts and net are its own. A pass or shot needs the blade on the puck.

## Basketball only

`live/live_man.gd` for running, stopping, jumping and hands that have to get to the ball. `live/ball_flight.gd` for the rim, the glass and the net, on the shared flight. Its spin takes a ball with 0.6 of its weight at the rim but lets it grip after 1/2.5 of the slide, which belongs to 2/3; kept as it was, because games would go differently. A shot is a direction and a speed with an error; whether it falls is up to the flight.

## Limits that are watched

`BseReader.limits()` of each sport has the widest place and the highest speeds that make sense. `BseGuard` looks at every step and the overlay turns red with the first thing that is off.

## Not in it yet

Edge work, balance and pass power as forces of their own in hockey. Those ratings are listed in RATINGS_ENGINE_MAPPING.md. What a sport does with solid things once they touch (hockey's `solid_bodies.gd` and `true_joints.gd`, basketball's `live_solid.gd`) is still its own, and so are joints, skating and running. The oval ball and whole bodies of the ball sports prototype are not shared either.
