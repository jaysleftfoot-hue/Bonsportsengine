# Animation

The engine doesn't own the figures yet. This says how each game draws people now, and what can be shared.

## Today

**Hockey** (`match/skater_figure.gd`): a body built by script with three bones a limb, clips for whole motions, and code on top. The hands are placed first and move the stick. The elbows, shoulders and wrists stay inside what a body can do, and a hand comes off the stick before a reach that isn't real.

**Basketball** (`live/live_figure.gd`, `live_body.gd`, `live_joints.gd`, `live_solid.gd`): code only. Feet are planted and step when the body leaves them, hands go to the ball at a limited speed, joints have limits and people are pushed out of each other.

In both, the picture never changes the game. What happened was decided by the steps.

## Rules that hold in both

1. Nothing goes through anything: sticks, bodies, puck, ball, boards, nets.
2. Nothing that would break a bone.
3. The body turns first, then the arms reach.
4. Feet that are down stay where they are.

## What can be shared next, in this order

1. **Joint limits**: `live_joints.gd` has them by joint and knows no sport.
2. **Solid parts**: capsules and how they push each other apart (`live_solid.gd`), once hockey's own work on it is finished, so that the better of the two is kept.
3. **Planting of feet**: running shoes only. A skate glides, so hockey keeps its own.

Each needs the figure tests of both games before and after. None was moved now, because three sessions are changing hockey's figure at this moment.
