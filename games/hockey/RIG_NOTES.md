# The player rigs: what was hard, what changed, what was left

The skater, goalie and official are built by script (`tools/players/`). This is about how easy they are to animate from
code and from the live physics engine, not about how they look.

## What was already good and stays

- A pose is a short description (hips, lean, bend, twist, where the feet are, where the stick's heel is and which way the
  shaft points, where the hands hold it) and `rig.py` works out legs and arms. Nothing about that changed.
- One skeleton for all three models, with plain names: hips, spine, chest, neck, head, and three bones for each arm and leg.
- The stick is already a child of the top hand. Measured in every mix I tried, the top hand never leaves the shaft.

## What made animating from code or physics hard

1. **Limbs rolled over between keys.** Each bone of an arm or leg took its roll from the direction the limb bends. As soon as
   a forearm or shin pointed more than a right angle away from the line through the limb (a tightly folded arm, as the top arm
   in "draw"), that flipped by half a turn, and the hand flipped back. Every key looked right, but between keys, and in any mix
   with another clip, the stick swung up into the air. Nothing checked for it.
2. **Other jumps nobody had noticed**, found by the new check:
   - A free hand that ends up facing another way (the falls) was blended thumb to thumb and fingers to fingers, which passes
     through nothing and flips it in one key.
   - In "shoot" the top elbow pointed straight down at the top of the wind-up and had to come right round in two keys.
   - A number given by only one of two poses (a skate's pitch, the chest's roll, where the head looks) stayed as it was all the
     way to the next key and jumped there. "shoot", "wrist" and "check" ended with the front skate pitched up to 58 degrees
     although they return to the ready stance.
3. **Mixes moved the blade.** Clips are mixed joint by joint, so a blade that is on the ice in both clips ends up above or
   below it in between, and the lower hand comes off the shaft. The game only corrected a blade that had sunk.
4. **Code had to guess.** The corners of the blade and of the skates' steel were numbers typed into `SkaterFigure.Footing`.
   The arm bones' own axes pointed nowhere in particular, so nothing could be said about a joint in its own terms.
5. **Nothing for physics.** No sizes, no weights, no joint limits, and no way to show a force on a body: only whole clips, and
   a sway of the upper body.

## What changed

**Step 1: no more rolled limbs, and a build that refuses them** (`rig.py`, `check_rig.py`)
- Both bones of a limb now keep the axis their joint folds round, like a real hinge (`hinged()`), instead of each working out
  its own roll. Poses that were fine come out exactly as before.
- Where a limb points almost straight at the place its knee or elbow should bend towards, a spare direction takes over
  smoothly (`solve()`), so a small change in a pose can no longer swing a joint right round. No clip is that close today.
- Free hands turn as a whole from pose to pose. Numbers a pose leaves out are filled in before blending.
- The wind-up of "shoot" has its top elbow out to the side. That is the only pose changed by hand.
- `rig.check()` runs in every build before anything is written and stops it if a joint turns more than 1.5 rad between two
  keys, or a clip that should end as it began does not. It also prints which joints get furthest from the ready stance.
  `check_rig.py` does the same on a bare skeleton in about ten seconds, for trying poses.
- `tests/rig_scan.gd` checks the same things on the models as the game loads them.

**Step 2: the models describe themselves** (`rig_data.py`, `assets/hockey/pro/players/rig.json`, `match/rig_data.gd`)
- Named places, for each model: the stick's butt, the usual grips, the blade's heel, middle, toe and tip; the four corners of
  the steel under each skate; shoulders, elbows, wrists, fists, hips, knees, ankles; the top of the head, the face, the front
  of the chest and the middle of the body. `RigData.of("skater").at(skeleton, "blade_heel")` gives one where it is now.
  `Footing` reads the blade and the steel from there instead of from typed numbers.
- Every part of the body with its size (how far along its bone it runs, the usual distance of its surface from the bone for a
  capsule, and a box round nearly all of it), measured from the model itself, and its share of the player's weight.
  The shaft and blade of the stick are there too, in kilograms.
- Every joint: hinge or ball, how far it goes about each of its own axes, how stiffly it is held, and how it sits in the ready
  stance.
- The arm bones are rolled to the same rule the legs and back already followed: Y runs along the bone, X is the axis the joint
  folds round, and a positive turn about X folds an elbow or a knee and bends the back forwards. In every key of every clip
  elbows and knees now turn about X alone (a goalie's knees also turn out, to lay his pads flat).
- The clips with their lengths and whether they loop.

**Step 3: the stick and the hands** (`rig.py`, `Footing` in `match/skater_figure.gd`)
- I kept the stick on the top hand. Parenting it there is what already makes it survive any mix, and the game's own code
  (`Footing`, `BodyMotion`, replays, the faceoff work) is built on it.
- New bone `stick_target`: where each clip wants the blade, in the model's own space. That is mixed in a straight line, so if
  the blade is on the ice in both clips it is on the ice in the mix. `Footing` lays the stick to that height whenever the clips
  mean the blade to be low (under 12 cm), and leaves a stick that is meant to be in the air alone. In a clip played on its own
  the height is the one the blade has anyway, so nothing changes there. `Footing.hold = 0` turns it off.
- The lower hand slides up the shaft when the place it was holding is out of that arm's reach, instead of hanging in the air.

**For body contact: one player's build** (`RigData.body()`, `RigData.build(player, stance)`)
- The model says how wide and deep its padded body is at the shoulders and hips, how high shoulders, hips, knees and the top
  of the head are (standing straight, and in the skating stance), where its weight sits and how it is shared between trunk,
  arms and legs, how far trunk, hips and knees bend and twist, and how far the blade is from the hips.
- `build(player)` fits that to one player from his height, weight, shoulders and legs, with the same sums `BodyShape` uses to
  draw him: a taller player is higher everywhere and reaches further, a heavier one of the same height is thicker, long legs
  raise the hips without raising the head. Checked against the figures the game draws: shoulders, hips and knees within 3 mm
  for five builds from 170 cm and 72 kg to 203 cm and 112 kg, the blade within 3 cm.
- The shares of trunk, arms and legs are the same for everyone, and so are the bends. His weight is `Contact.weight()`.

**For hits** (`match/body_impact.gd`, class `BodyImpact`, added to every skater and goalie as `figure.impact`)
- `strike(part, push, spot)`: a blow on a part of the body, as an impulse in newton seconds and a place. Each joint between
  the ice and the part that was hit turns by the blow's moment about it divided by how hard everything beyond it is to turn
  (from the weights and places in `rig.json`), shared out by how loosely each is held. Head and arms are left behind by what
  carries them and whip after it. Everything swings back on springs and stops at the joints' limits. Heavier players move less.
- `knock(change, height)`: the same from a change of speed and a height, which is what the game knows about a collision
  (`Skater.knock`).
- **His skates are left behind.** The game moves a player on at his new speed from the moment he is hit. On him, that means
  his body is driven on and his skates trail, by up to 42 cm. A little behind, they glide back under him. Further, he takes
  steps to catch himself, one skate at a time, the first landing past where he stands. `steps()` counts them.
- **It is shown bigger than plain springs give** (`OOMPH`, 1.6 times), and the harder he was hit the longer he takes to come
  back (`DAZED`). A change of 3 m/s or more knocks his lower hand off the stick for a moment (`lets_go()`, which
  `Footing.loose` follows).
- What real collisions in the game give (three simulated games, knocks less than 0.3 s apart counted as one): a quarter are
  under 1.6 m/s, half under 2.2, a quarter over 3.1, one in ten over 4.2, one in a hundred over 6.3. Tuned to that: 1.3 m/s is
  a bump (shoulder 20 cm, no step), 2.6 a check that rocks him (47 cm, two steps), 4.2 a hit he only just rides out (79 cm,
  leaning 55 degrees).
- `go_down(way)` and `get_up()`: he loses his feet in that direction from however he was standing. His arms go out to where
  he will land and fold under him, his back straightens, and he ends lying on the ice: on his back with his knees up, on his
  side, or flat on his front with his legs out behind him and his hands by his head. Nothing goes under the ice.
- `reeling()`: how near he is to losing his feet, for the game to read if it wants to.
- It works out nothing for a player nobody has touched. It is not called from the game yet: `sim/live_game.gd` was left alone.
  `tests/rig_hits_film.gd` shows it with a player who is moved the way the game would move him.

## What was left

- **The upright model still has straight arms and nearly straight legs.** The clothes are modelled that way, and bending the
  model would change every seam. The game already rests the skeleton in the ready stance (`_rest_ready`), which has bent
  elbows and knees, and `rig.json` gives that stance for every joint.
- **No twist bones.** A hand turned far round still twists the glove's cuff at the wrist, as before.
- **The game still rests four joints between clips instead of in the ready stance** (`_middle_turns`; it was seven). They are
  the free arm in "sprint", the hands in "tired" and "shoot", and the stick in "wrist", which really do turn that far.
- **A few clips fold a joint further than a real one goes**: the top elbow in "draw" (159 degrees), the knees in the two falls
  (155 and 164), an official's elbows when he sprints (153). `rig.json` says 150. Those poses were not changed.
- **The puck's place on the blade** (`ON_BLADE`, `ON_BACK` in `Footing`) is still a typed number: it was tuned by eye against
  the puck's size.
- **The sizes of single parts are those of the model everyone starts from** (`RigData.parts()`). `RigData.build(player)` gives
  the measures of the whole body for one player.
- **`heads.glb` was not rebuilt.** It does not hold the skeleton.
- **The game knocks players about very often.** About 2,300 times a game a collision changes a skater's speed
  (half of them by over 2.2 m/s), next to some 55 checks. Shown as they are, players would rock at every touch. Whoever calls
  `impact.knock()` should decide which of those are hits: that is the game's choice, not the rig's.
- **Getting up is the fall run backwards**, not a clip of a man getting to his feet. The two fall clips still do that better.
- **No second player in the demo.** What hits him is not shown, so a hit reads as a force from nowhere.
- **Officials take no blows.** `OfficialFigure` builds its own skeleton and has no `impact`. Goalies have one, with the
  goalie's own sizes, but it was not tried out.

## The faceoff work

`FaceoffMotion.mend()` repairs keys of "draw" whose forearm was rolled over. With the old model it changes 40 keys; with this
one it finds nothing to repair (0 keys changed). The call is still there and does no harm.

## One thing to know when moving code over

Rolling the arm bones changed what "the hand's own space" means. The only place in the game that used it was the puck in the
linesman's hand (`IN_HAND` in `match/official_figure.gd`), which is now `(0.021, 0.150, -0.0214)`: the same place as before.
Any new code written against the old models that places something by a number in an arm bone's own space needs the same care;
`RigData` points are the way round it.
