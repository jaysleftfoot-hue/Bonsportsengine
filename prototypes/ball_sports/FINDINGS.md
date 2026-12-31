# What the engine lacks for football and baseball

Written 2026-12-31 from this prototype. It uses the shared engine wherever that could do the job and builds the rest itself, so everything under "built here" is something the engine does not have.

**Used from the engine:** `BseClock` (fixed steps, slow motion), `BseStreams` (chance from a seed), `BseRecorder` with `BseReader` (fingerprint of a play). These three worked for both sports without a change.
**Not usable:** `BseContact`, the engine's only physics: 15 lines that turn two flat (2D) velocities into two others.

How sure each number is: **[W]** seen in a window or film, **[H]** only run without a window, **[E]** an estimate of mine, **[S]** a sourced fact (list at the end).

## The ranked list

### For both sports

| # | What is missing | Measured | Rough fix |
|---|---|---|---|
| 1 | **Bodies.** No limbs, joints, muscles, balance, falling, holding on or piles. A block, a tackle, a swing and a catch can't even be asked for. | Built here (`body/`): 15 weights and 12 solid parts a man. 40 yards: WR 4.50 s, HB 4.52, DT 5.00, LT 5.03, against combine averages of 4.49, 4.51, 5.05, 5.14 [H][S]. Worst bone load in 30 plays 24 % of breaking, knee 13 degrees sideways, neck 51 degrees [H]. | Move `body/` into the engine as its body layer, behind a small interface, after 2 and 3. The biggest piece of work. |
| 2 | **Speed of the code.** Everything is GDScript. | 22 men: 9 to 14 ms a step on average over 30 plays, worst step 47 ms, with four tests at once [H]; alone in a window 6.9 to 8.1 ms, worst 27 [W]. 13 men: 3.3 ms, worst 5.2 [W]. A step has 16.7 ms, and this was a Ryzen 7 8700F with an RTX 5070, which is above mid-grade. Contacts cost most (3 to 6 ms), then muscles and bones (1.8 each). | Baseball fits today. Football does not on a mid-grade PC: contacts, muscles and bones have to go into native code (C++ extension) or be spread over threads, and men who lie still should sleep. |
| 3 | **Swept collisions.** A fast ball jumps over thin things between two steps. | Of 200 shots at a bat barrel, checked only at the end of each 1/60 s step: 126 went through at 60 mph, 163 at 95, 162 at 115. At a forearm 114, 157, 158. With 1/240 s steps still 0, 40, 73 at the bat. Swept: 0 every time, at every speed [H]. | A swept check (ball against capsule along the whole step) in the engine. Small; hockey and basketball gain too. |
| 4 | **Balls in the air and on the ground.** No drag, no spin, no surfaces, no oval shape. | See each sport. | A ball layer: weight, size, drag, lift, spin, a table of surfaces. `balls/` is the first version. |
| 5 | **Hands that go to a place while the body turns.** | My own first version aimed the arm from where the trunk should be, not where it was. In 32 pitches almost nobody caught anything, and balls came 15 to 40 cm away from the glove. After the fix: flies, grounders and an out at first [H], two of them watched [W]. | Part of the body layer. Worth checking in hockey and basketball, where hands reach for things as well. I did not look there. |
| 6 | **Getting up, and falling safely.** | Whoever is down stays down: 3 to 18 of 22 at the end of a football play. In the filmed pass 11 a defender goes over head first after a sharp turn [W]. Fielders who turn while bent over fall. A 90 degree cut at full speed ends in a fall. | Getting up as a motion of its own, arms out in a fall, and steps that brake before a cut. |
| 7 | **Judging where a ball will be.** | Built here for receivers and fielders, tied to Fielding IQ. | A shared "where will it be and who gets there" service. |
| 8 | **Replays from any moment.** The recorder keeps fingerprints, not places. | Slow motion here is the same play worked out again more slowly. | Keep the last 20 s of positions. |

### Football

| # | What is missing | Measured | Rough fix |
|---|---|---|---|
| F1 | **Blocks with leverage and hands that hold.** | Built here. 310 lb against 310 lb for 2.5 s: equal men move 1 cm. Low against high gains 0.71 m, high against low loses 1.14 m. Strength 95 against 60 gains 2.55 m, 60 against 95 loses 2.62 m [H]. The holding strength is [E]. | Goes with the body layer. |
| F2 | **Tackles by momentum.** | Built here. Head on at 9 and 8 m/s: 416 to 465 Ns in the hardest step, the runner is down after 0.2 to 1.5 s depending on size and how low the tackler is; a 312 lb lineman who only gets his hands on him does not bring him down [H]. | Same, plus better tackling technique. |
| F3 | **Many bodies in one place.** | Parts go into each other by 4 to 18 mm in most plays; worst 28 mm (quarterback's forearm and an end's shoulder) [H]. **That breaks the rule that solids never go through solids**, by a little. Baseball stays at 3 mm or less. | More rounds for crowded contacts only, which needs 2 first. |
| F4 | **An oval ball.** | Built here: spiral at 49 to 52 mph, 34 to 40 yards in the air, and it bounces end over end [W]. Its drag when it flies sideways is not confirmed by a source. | Second ball type in the ball layer. |
| F5 | **Pursuit and coverage.** Not physics, but it decides what one sees. | 7 of 14 runs went out of bounds after 32 to 53 yards, and every pass a receiver caught went for 52. Real football is nothing like that. Of 16 long passes receivers caught 7 and defenders 2 [H]. | Angles of pursuit, zones and leverage, driven by the playbooks and by IQ. Not by softer contact. |
| F6 | **Speed for linemen.** | The franchise has no Speed rating for some positions; I derived it from their other ratings [E]. | Your decision; no stored rating was touched. |

### Baseball

| # | What is missing | Measured | Rough fix |
|---|---|---|---|
| B1 | **Time finer than a step.** | A fastball moves 0.6 m in 1/60 s, so a swing that can only start on a step is up to 0.6 m wrong. The swing here starts inside a step. | Events with a time inside the step, in the clock. |
| B2 | **Heavy things in the hands.** No bat or glove; hands are points without wrists. | Built here: a bat with the weight and turning resistance of a real one, pulled by the hands. Barrel 29 to 32 m/s (64 to 73 mph) [H], against 75 mph for a "fast swing" [S]. Bat into bodies: 3 mm at most. Wrist strength and arm pull are [E]. | Held things with weight, and a wrist joint. Hockey sticks would use the same. |
| B3 | **Throwing with the arm.** | **The weakest point.** The pitcher's hand moves at 7 m/s when the ball leaves at 42; fielders' hands at 8 to 10. The ball is given its speed, the arm does not make it. | A throwing chain from legs to fingers with fast forearm turning, or an honest assigned speed under a better motion. |
| B4 | **Spin and drag.** | Built here. A 94 mph four-seamer reaches the plate at 85.4 mph after 0.412 s and spin lifts it 19.5 in; the league average is 16, but mine has perfect backspin. A 78 mph curve drops 23.6 in more. Hit at 103 mph and 27.5 degrees it carries 422 ft, about 5 % more than the real average of 401 [H][S]. | In the ball layer. Give pitches their real spin axis; weather and park height later. |
| B5 | **Bat on ball.** | Built here from a published bounce formula: 19 balls hit in 32 pitches, 52 to 97 mph, average 87 [H]. **13 of the 19 went downward**: he hits the top of the ball too often. | Tune the aim point of the swing. |
| B6 | **Grass, dirt and fence.** | Built here: an 81 mph grounder is 38 m away after 1.42 s on grass and 1.44 on dirt. Bounce from published ranges, rolling resistance [E]. | Table of surfaces in the ball layer. |
| B7 | **Fielding as a skill.** | 3 flies caught, 1 grounder turned into an out, 3 singles held at first, 3 safe at first, 5 balls nobody finished with. Balls still hit a fielder's shin in 6 of the 19 plays. Batter to first in 4.42 to 4.73 s [H]. | Charging, backhand, choosing the hop, cut-off men. |
| B8 | **A batter who doesn't have to practise first.** | He tries his swing on 12 places before the game: 1.3 to 1.8 s. | Store it for each body type. |

## Checks

- **Same seed, same play:** the film and a run without a window give the same fingerprint at the same step. Baseball 11 `020adad7` (361 steps), pass 7 `ac11f190` (421), run 5 `66b09e35` (301), pass 11 `262bd8c6` (397). Only on this one computer.
- **Baseball, 32 pitches:** bodies into bodies 3 mm at most, ball into anything 0, bat 3 mm, bones 9 % of breaking, knee 6 degrees, neck 48.
- **Football, 14 runs and 16 passes:** see F3 and row 1.
- **Whole picture:** 1.1 ms (baseball) to 2.2 ms (football) a frame on average with plain drawn bodies, worst 29 ms. Real players and stadiums will cost more.

**Watched as film, frame sheets looked through:** run 5, passes 7 and 11, pitches 11 and 13. Everything else ran only without a window.

## Not verified

- A mid-grade PC, another computer, or a long game.
- Godot's own physics (Jolt) as the base instead of this code. From its documentation: a script can't step it by hand, so the engine clock can't drive it; it stops spin at 47 rad/s unless raised (a pitch has about 240, a spiral 63), and it allows 2 cm of overlap. I did not run it.
- The glove is no solid thing for bodies, only for the ball.
- The push back of a hit is taken up by the feet in a simplified way.
- A runner's braking takes 9 to 13 m from top speed, which looks long; no source found.

## My advice

Swept collisions and the ball layer first (3, 4): small, and all sports gain. Then the speed (2), then the body layer (1). Baseball could be watched before football: 13 men who seldom touch cost less than half of 22 who always do.

## Sources

- 40 yards: NFL combine 2023 averages, nfl.com. The ball's weight, size and spin: Brody; arXiv 0706.0366.
- Bat on ball: 0.54 - (speed in mph - 60) / 895 and friction 0.55; spin decay: arXiv 0803.4357. Weight and balance of a bat: acs.psu.edu.
- Average carry of 401 ft at 101 to 105 mph: Alan Nathan, tht.fangraphs.com. Pitch movement, spin and swing speed: mlb.com glossary.
- Bounce on grass and dirt: Penn State, brosnannonturf.pdf. Infielders' throws: Baseball Savant.
- From memory, not looked up again: the drag and lift formulas of the baseball (Nathan's calculator).
