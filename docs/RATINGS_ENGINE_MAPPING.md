# How ratings reach the engine

**Newer than the table below:** since 2026-12-30 balance, butterfly, stand-up, posts, judgment, nerve and toughness count in watched hockey games too (`sim/body_play.gd`, `sim/live_game.gd`, `GoalieMind`; `live_ratings_tests` checks each). The table was measured before that.

Engine code never writes a rating. `HockeyAttributes` and `BasketballAttributes` hand it read-only copies under the original names and scales.

**Reaches the 3D game** was measured, not read from the code: the same watched game was played again for up to eight minutes with that one field changed and the same lines. What showed nothing was tried again in hockey for two whole games, changed for one side only. "Yes" is the moment the first thing differed. "No" means nothing differed at all, so the rating does nothing in a watched game there, or only in a rare situation that didn't come up. Those are flagged, kept, and waiting for a decision.

## Pro Hockey Manager

| Field | Reaches the 3D game | What it does there now | What it could drive |
|---|---|---|---|
| age | yes, after 2.0 s |  | Kept with development |
| form | yes, after 2.0 s | Added to his night in the watched game | Already used |
| looks_height | **no**, in two whole games | Only the drawn body | Reach with the stick, and how high he can block |
| looks_weight | yes, after 3.3 s | Mass in a collision, with 10 kg of gear | Already physical |
| others | not measured | What being out of place costs | Already used |
| personality.ambition | **no** |  | None. It isn't physical |
| personality.cool | **no** |  | None. It isn't physical |
| personality.drive | **no** |  | None. It isn't physical |
| personality.leadership | **no** |  | None. It isn't physical |
| personality.loyalty | **no** |  | None. It isn't physical |
| personality.money | **no** |  | None. It isn't physical |
| personality.spotlight | **no** |  | None. It isn't physical |
| position | not measured | Role on the floor or the ice | Already used |
| potential | **no** |  | Must never be used or shown by the engine |
| ratings.acceleration | yes, after 2.0 s | Push from standing (sim/skating.gd limits_at); half of how fast he turns | Already physical |
| ratings.balance | **no**, in two whole games | Unwatched games only | Velocity change he can take before he falls |
| ratings.butterfly | **no**, in two whole games | Nothing: the code for it is behind a switch that is off (`craft`, sim/live_game.gd:3124). It counts in unwatched games (sim/goaltending.gd) | Time to get down, and cover along the ice |
| ratings.checking_accuracy | yes, after 2.0 s | A third of the checking average | How well he lines a hit up, and fouls |
| ratings.checking_power | yes, after 2.0 s | A third of the checking average | Leg drive into a hit, on top of weight and speed |
| ratings.defensive_pass_vision | yes, after 2.0 s | Half of the sense 'anticipation' | How far ahead he reads the passer |
| ratings.defensive_positioning | yes, after 2.0 s | A fifth of the defensive IQ average, a defenseman's sense of place and how well anybody keeps clear of his goalie | Error in the spot he picks on the line from man to net |
| ratings.defensive_stick | yes, after 2.0 s | One fifth of the defensive IQ average (how well he keeps clear of his goalie) | Where the blade is held against the nearest passing lane |
| ratings.deking | yes, after 2.0 s | A third of the puck handling average | How fast the blade can move the puck across |
| ratings.durability | **no**, in two whole games | Injuries, after a game | Leave with injuries. It is not in the overall, on purpose |
| ratings.edge_work | yes, since 2026-12-30 | Turning grip and braking, `curves/edge_turn.tres` and `edge_stop.tres` | See "Edge work in whole games" below |
| ratings.faceoffs | yes, after 1267.4 s | The draw (sim/live_game.gd _drop) | Timing and speed of the blade at the drop |
| ratings.gap_control | yes, after 2.0 s | One fifth of the defensive IQ average | The gap he keeps, and when he steps up |
| ratings.goalie_iq | yes, after 1693.2 s | Through the goalie's senses | When he comes out, and which threat he covers |
| ratings.offensive_positioning | yes, after 2.0 s | A fifth of the offensive IQ average, a forward's sense of place (Sense.places) | How early he moves to the open ice, and how well he times it |
| ratings.offensive_stick | yes, after 2.0 s | A fifth of the offensive IQ average, a forward's sense of place | Blade ready for a one-timer or a rebound; reach of a tip |
| ratings.pass_accuracy | yes, after 2.0 s | Half of the passing average (angle error) | Angle error alone |
| ratings.pass_power | yes, after 2.0 s | Half of the passing average | Most speed he can give a pass |
| ratings.pass_vision | yes, after 2.0 s | Half of the sense 'decisions' (core/sense.gd FROM_IQ), which steers the carrier's choices, and a fifth of the offensive IQ average, a forward's sense of place | How many passing lanes he weighs, and how soon after a lane opens |
| ratings.positioning | yes, after 22.3 s | How well he covers the angle | Already used |
| ratings.puck_control | yes, after 2.0 s | A third of the puck handling average | How much speed the blade can take out of a puck |
| ratings.puck_protection | yes, after 2.0 s | A third of the puck handling average | Which side he turns to a checker |
| ratings.quick_release | yes, after 2.0 s | One fifth of the shooting average | Time from the puck on the blade to the release |
| ratings.rebounds | yes, after 150.4 s | How often he holds the puck | How much speed his pads take out of it |
| ratings.reflexes | yes, after 1244.8 s | Reach for a save after the shot is off | Already physical in part: reaction time and limb speed |
| ratings.shot_blocking | yes, after 2.0 s | Half of the defense average (ShotStyle.blocks) | Already used for who steps into a lane |
| ratings.shot_decisions | yes, after 2.0 s | Half of the sense 'decisions', and a fifth of the offensive IQ average | The worth he gives a shot through traffic |
| ratings.shot_vision | yes, after 2.0 s | Only as a fifth of the offensive IQ average, a forward's sense of place. What it says it does, it does in unwatched games (sim/skill_effects.gd SHOT) | Which part of the net the shot is aimed at, from where the goalie really is |
| ratings.skating | yes, after 2.0 s | Top speed, by the shared curve top_speed.tres | Already physical |
| ratings.slap_accuracy | yes, after 2.0 s | One fifth of the shooting average (aim error) | Aim error of slap shots alone |
| ratings.slap_power | yes, after 2.0 s | Speed of a slap shot: 35 m/s at 70, 0.3 m/s for a point | Already physical |
| ratings.stand_up | **no**, in two whole games | Nothing: the code for it is behind a switch that is off (`craft`, sim/live_game.gd:3124). It counts in unwatched games (sim/goaltending.gd) | Cover up high while he is on his feet |
| ratings.stick_checking | yes, after 2.0 s | Half of the defense average, and the stick skill (core/stick_skill.gd) | Speed and precision of the blade at the puck |
| ratings.strength | yes, after 2.0 s | A third of the checking average; power with one hand on the stick | Force against another body, and holding his place in front of the net |
| ratings.takeaways | yes, after 2.0 s | Half of the sense 'anticipation' | Reaction time to a pass or a loose puck |
| ratings.toughness | **no**, in two whole games | Only when somebody is hurt (sim/skill_effects.gd:167). It counts in unwatched games | How long a hit slows him |
| ratings.wrist_accuracy | yes, after 2.0 s | One fifth of the shooting average (aim error) | Aim error of wrist shots alone |
| ratings.wrist_power | yes, after 2.0 s | Speed of a wrist shot: 25.5 m/s at 70, 0.22 m/s for a point | Already physical |
| scout_error | not measured |  |  |
| scout_range | not measured |  |  |
| scouted | not measured |  |  |
| sense.anticipation | **no**, in two whole games | For a skater it is worked out from his IQ ratings, so this stored number has no say (core/sense.gd, HABITS) | Decisions, never strength |
| sense.composure | yes, after 57.1 s | Used as stored | Decisions, never strength |
| sense.decisions | **no**, in two whole games | For a skater it is worked out from his IQ ratings, so this stored number has no say (core/sense.gd, HABITS) | Decisions, never strength |
| sense.judgment | **no**, in two whole games | Nothing. It counts in unwatched games (sim/hockey_sense.gd) | Decisions, never strength |
| sense.nerve | **no**, in two whole games | Nothing. It counts in unwatched games (sim/hockey_sense.gd) | Decisions, never strength |
| sense.posts | **no**, in two whole games | Nothing. It counts in unwatched games (sim/hockey_sense.gd) | Decisions, never strength |
| sense.reads | yes, after 1693.2 s | Half of it counts next to his goalie IQ, and it only moves a chance | Decisions, never strength |
| shoots | not measured |  |  |
| side | not measured |  |  |
| skills.net_front_hands | **no** |  | Keep as a choice, never as strength |
| sure | not measured |  |  |
| tendencies.block | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.challenge | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.discipline | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.fight | **no**, in two whole games |  | Keep as a choice, never as strength |
| tendencies.forecheck | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.join | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.net | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.physical | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.play_puck | **no**, in two whole games |  | Keep as a choice, never as strength |
| tendencies.power | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.risk | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.shoot | yes, after 2.0 s |  | Keep as a choice, never as strength |
| tendencies.smother | **no**, in two whole games |  | Keep as a choice, never as strength |
| tendencies.streaky | **no**, in two whole games |  | Keep as a choice, never as strength |
| worked_out.agility | not measured |  |  |
| worked_out.checking | not measured |  |  |
| worked_out.defending | not measured |  |  |
| worked_out.defense | not measured |  |  |
| worked_out.defensive_iq | not measured |  |  |
| worked_out.offensive_iq | not measured |  |  |
| worked_out.overall | not measured |  |  |
| worked_out.passing | not measured |  |  |
| worked_out.physical | not measured |  |  |
| worked_out.playmaking | not measured |  |  |
| worked_out.puck_handling | not measured |  |  |
| worked_out.sense_anticipation | not measured |  |  |
| worked_out.sense_composure | not measured |  |  |
| worked_out.sense_decisions | not measured |  |  |
| worked_out.sense_judgment | not measured |  |  |
| worked_out.sense_nerve | not measured |  |  |
| worked_out.sense_posts | not measured |  |  |
| worked_out.sense_reads | not measured |  |  |
| worked_out.sense_total | not measured |  |  |
| worked_out.shooting | not measured |  |  |
| worked_out.stamina | not measured |  |  |

## College Basketball

| Field | Reaches the 3D game | What it does there now | What it could drive |
|---|---|---|---|
| age | **no** |  | Kept with development |
| freak | not measured | In how his body was made | Already in height, reach and vertical |
| hand | yes, after 16.6 s | Which hand dribbles, shoots and finishes | Already used |
| height | yes, after 0.0 s | Reach, shot height, stride | Already physical |
| personality.ambition | **no** |  | None. It isn't physical |
| personality.cool | **no** |  | None. It isn't physical |
| personality.drive | **no** |  | None. It isn't physical |
| personality.leadership | **no** |  | None. It isn't physical |
| personality.loyalty | **no** |  | None. It isn't physical |
| personality.money | **no** |  | None. It isn't physical |
| personality.spotlight | **no** |  | None. It isn't physical |
| position | not measured | Role on the floor or the ice | Already used |
| potential | **no** |  | Must never be used or shown by the engine |
| ratings.agility | yes, after 2.3 s | Push and turn, by the shared curves; hand speed | Already physical |
| ratings.ball_handle | yes, after 3.4 s | How far off the ball comes back, moves, loose balls | Already physical |
| ratings.block | yes, after 17.0 s | Timing of the jump at a shot | Already used |
| ratings.close_shot | yes, after 35.1 s | Aim error at the rim (shot_touch.gd finish) | Already physical |
| ratings.defensive_iq | yes, after 2.6 s | Reaction, by the shared curve reads.tres; help and guard spots | Already used |
| ratings.defensive_rebound | yes, after 17.1 s | Who goes, and how well he reads the bounce | Already used |
| ratings.driving_dunk | yes, after 306.8 s | Whether he goes up for a dunk, with leap and reach | Already used |
| ratings.driving_layup | yes, after 35.1 s | Aim error of a moving finish | Already physical |
| ratings.durability | **no** | Injuries, after a game | Leave with injuries |
| ratings.free_throw | yes, after 200.4 s | Aim error at the line | Already physical |
| ratings.interior_defense | yes, after 99.1 s | Contests and guard spots inside | Already used |
| ratings.mid_range | yes, after 17.1 s | Aim error inside the line | Already physical |
| ratings.offensive_iq | yes, after 5.4 s | Quality of the choices in live_mind.gd _decide and of dribble moves | Already used |
| ratings.offensive_rebound | yes, after 17.1 s | Who goes, and how well he reads the bounce | Already used |
| ratings.pass_accuracy | yes, after 3.7 s | Aim error of a pass | Already physical |
| ratings.perimeter_defense | yes, after 5.8 s | Staying in front, contests outside | Already used |
| ratings.post_control | yes, after 35.1 s | Post play, hooks and close finishes | Hold of a spot against a push, together with strength |
| ratings.speed | yes, after 2.6 s | Top speed, by the shared curve top_speed.tres | Already physical |
| ratings.speed_with_ball | yes, after 5.0 s | Share of his top speed that is left while he dribbles | Already physical |
| ratings.stamina | yes, after 3.5 s | How fast energy goes; tired legs are slower and miss more | Already used |
| ratings.standing_dunk | yes, after 35.1 s | Whether he goes up for a dunk from standing (live/live_mind.gd:602) | Whether a big man goes straight up. Leap and reach stand in for it today |
| ratings.steal | yes, after 2.3 s | Speed of his hands, and when he pokes | Already physical |
| ratings.strength | yes, after 0.0 s | Push in a bump, by the shared curve strength.tres | Already physical |
| ratings.three_point | yes, after 2.6 s | Aim error outside the line; where he stands; whether he shoots | Already physical |
| ratings.vertical | yes, after 2.2 s | Height of a jump, by the shared curve leap.tres | Already physical |
| scout_error | not measured |  |  |
| scouted | not measured |  |  |
| stars | not measured |  |  |
| weight | yes, after 0.0 s | Mass in a collision, width of his body | Already physical |
| wingspan | yes, after 2.5 s | Reach of his arms | Already physical |
| worked_out.overall | not measured |  |  |
| worked_out.overall_C | not measured |  |  |
| worked_out.overall_PF | not measured |  |  |
| worked_out.overall_PG | not measured |  |  |
| worked_out.overall_SF | not measured |  |  |
| worked_out.overall_SG | not measured |  |  |
| worked_out.style | not measured |  |  |
| year | not measured |  |  |

## Kept, and doing nothing in the watched game

- **Pro Hockey Manager** (16): looks_height, balance, butterfly, durability, stand_up, toughness, sense.anticipation, sense.decisions, sense.judgment, sense.nerve, sense.posts, skills.net_front_hands, tendencies.fight, tendencies.play_puck, tendencies.smother, tendencies.streaky
- **College Basketball** (2): age, durability

They still work in games that are simmed without watching, in development, contracts and the overall, wherever the inventory says so. Connecting them changes how games go, so each one is a step of its own with its own statistics.

## Curves that can be edited

`games/<game>/bse_sport/curves/*.tres` open in Godot as resources: the rating, the unit, and the worth at each knot. A curve only says what a rating is worth in physical units. The rating itself is never touched.

## Edge work in whole games

Watched games run without a picture on the default league, with the same teams and seeds: 32 before, 32 with edge work, and 64 where one team had 20 more of it. Both teams together, with the error of the average.

| Per game | Before | With edge work |
|---|---|---|
| Goals | 4.56 ± 0.40 | 4.88 ± 0.32 |
| Shots | 57.4 ± 1.2 | 58.8 ± 1.5 |
| Hits | 50.6 ± 0.9 | 55.7 ± 1.1 |
| Takeaways | 60.0 ± 0.8 | 58.8 ± 1.5 |
| Offsides | 7.8 ± 0.5 | 6.8 ± 0.5 |

- Over the 640 skaters of the league the average grip in a turn is the same as before (1.000) and in a stop too (1.001). Only who has it changed.
- **Hits went up by about 5 a game**, more than chance explains. They were already above the 22 a team of the real league. The cause isn't found.
- A team with 20 more edge work scored 0.45 ± 0.34 more than the other, took 1.2 ± 1.3 more shots and won 34 of 64. That is too little to call an effect on results. In the circle trial the same rating is plain to see: 17.6 s at 45 against 15.3 s at 95.
