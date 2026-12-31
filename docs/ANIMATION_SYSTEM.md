# Animation

The engine owns how a body moves: limbs, joints, solid parts and planted feet are in `engine/bse/body` since 2026-12-31. A game owns what its sport does with them. The models are still each game's own.

## Today

**Hockey** (`match/skater_figure.gd`): a body built by script with three bones a limb, clips for whole motions, and code on top. The hands are placed first and move the stick. The elbows, shoulders and wrists stay inside what a body can do, and a hand comes off the stick before a reach that isn't real.

**Basketball** (`live/live_figure.gd`, `live_body.gd`, on `BseArm`, `BseLimb`, `BseParts`, `BseFeet`): code only. Feet are planted and step when the body leaves them, hands go to the ball at a limited speed, joints have limits and people are pushed out of each other.

In both, the picture never changes the game. What happened was decided by the steps.

## Rules that hold in both

1. Nothing goes through anything: sticks, bodies, puck, ball, boards, nets.
2. Nothing that would break a bone.
3. The body turns first, then the arms reach.
4. Feet that are down stay where they are.

## The shared body (`engine/bse/body`)

| File | What it does | Hockey | Basketball |
|---|---|---|---|
| `bse_limb.gd` | An arm or leg to a place: `solve`, `joint`, `nearest`, `frame`, `turned`, and on a skeleton `move_end` and `turn_joint` | yes | yes |
| `bse_joints.gd` | `held` and `wrist_past` keep a joint in while posing; `measure` judges a finished figure in degrees | `held`, `wrist_past`; `measure` in `tests/measure_joints.gd` | `measure`, in its tests |
| `bse_arm.gd` | What a shoulder, forearm and wrist can do, with limits every sport can set | no, `TrueJoints` has its own | yes |
| `bse_parts.gd` | The body as solid capsules, how deep two are in each other, and how both give way | no, `SolidBodies` has its own, with pads and stick | yes |
| `bse_feet.gd` | Shoes that stay where they are, steps, walking and running | no, skates glide | yes |
| `bse_ease.gd`, `bse_smooth.gd` | Hands that ease instead of jump, and how rough a movement is | no | yes |

A new sport starts with these and adds its own moves and gear.

## What is left, in this order

1. **One judge.** `BseJoints.measure` and hockey's `TrueJoints.broken` don't agree about hockey's arms. By the shared one an upper arm is rolled past its limit in 28% of all poses (most of them by 10 to 25 degrees), and past 90 degrees at the ankle in 14%. A skate boot, and where each of them counts from, explain some of it; how much is not known. Look at pictures before anything is changed.
2. **Hockey's shoulders on `BseArm` and its solid parts on `BseParts`**, with pads and stick as its own parts. This changes how players look, so it needs films before and after.
3. **The last moment of a sprint step.** A foot drags 1 to 6 cm in the last sixtieth of a second before it comes up. It did before the move too. Lifting it earlier would change basketball games.
4. **One model** for all sports.
