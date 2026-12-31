# Shooting motion and gear

From the owner's brief of 2026-12-30: compare every shot with a clip of how it was, test the skeleton before changing it, and rebuild only what a test shows can't be solved by animation or control.

## How to see and measure it

- Shooting range, one skater and a goalie: `-s res://bse_sport/shots/shot_test.gd -- <kind> <tries>` with wrist, snap, slap, backhand, once or turning. With `film` it shows each shot at normal speed and at a quarter.
- Which way the backs of the gloves face in a live game: `-s res://bse_sport/shots/palms.gd -- <seconds> [over_costs]`.
- Pictures of how skaters hold the stick: `-s res://bse_sport/shots/hold.gd -- <out.png>`.

## What the skeleton could not do

| Limit | Found by | Now |
|---|---|---|
| A glove was one stiff piece that could not close round a shaft or open | Grip tests, pictures | Three finger bones and two thumb bones a hand. They close on the shaft and open when the hand leaves it |
| The top hand held the stick from underneath, more than nine tenths of the time | The owner, then palms.gd | The arm solver prefers the back of that hand outside, with the elbow up and out |
| The cuff was fixed to hand and forearm and collapsed when the wrist bent | The owner's picture | The hand turns inside the cuff, which stays on the forearm |
| Distances to keep from the body were typed in and larger than the gear | Comparing the model with the code | Hips, ribs, thighs and shins are measured when the model is built, and the game reads them |

Still open:

- **Everyone shoots left-handed in the picture**, although about 38 % are stored as right-handed. A right-handed shot needs a mirrored model and mirrored clips. The stored side is not changed.
- Shots play on the whole body, not on the arms and trunk over the skating.
- A snap shot is the wrist shot entered later, and a one-timer the slap shot. Neither has a clip of its own.

## Motion from elsewhere

Nothing was taken in. No free recording of a hockey shot was found.

| Source | Hockey | Use |
|---|---|---|
| CMU motion capture | No | Free, commercial use included, the recordings themselves may not be sold, credit asked for. From a copy of the terms: the page itself didn't open on 2026-12-31 (PHYSICS_FOUNDATION.md). Read the page before the release |
| Mixamo | No | Free in games according to quotes of its FAQ. Needs an Adobe account, and the raw files may not be passed on |
| University studies of hockey shots | Yes | Papers only, no files to use |

The official page of neither could be opened, so check them again before using anything. All motion in the game is our own.
