# Ratings inventory

Every stored field of a player in both games, as found on 2026-12-30 before any engine work. Written by `node tools/ratings/docs.js` from `ratings/baseline`. **No field was removed, renamed, merged or rescaled, and both games keep their own scales.**

## Pro Hockey Manager

Defined in core/player.gd, core/skills.gd, core/tendencies.gd, core/sense.gd, core/stamina.gd. 15049 stored players read from 11 sources: league1, league1_saved, league2, league2_saved, old_combined, old_combined_saved, old_menu, old_menu_saved, old_menus, old_menus_saved, oldest.

| Field | Kind | Lowest found | Highest found | Players with it | What it means |
|---|---|---|---|---|---|
| age | whole number | 18 | 40 | 15049 | Years |
| form | whole number | 0 | 0 | 15049 | How his last games went |
| looks_height | whole number | 167 | 206 | 15049 | Height in centimetres |
| looks_weight | whole number | 68 | 125 | 15049 | Weight in kilograms |
| others | Array |  |  | 15049 | Other positions he can play |
| personality.ambition | whole number | 0 | 100 | 15049 | Personality: contracts, mentoring, morale (ambition) |
| personality.cool | whole number | 0 | 100 | 15049 | Personality: contracts, mentoring, morale (cool) |
| personality.drive | whole number | 0 | 100 | 15049 | Personality: contracts, mentoring, morale (drive) |
| personality.leadership | whole number | 0 | 100 | 15049 | Personality: contracts, mentoring, morale (leadership) |
| personality.loyalty | whole number | 0 | 100 | 15049 | Personality: contracts, mentoring, morale (loyalty) |
| personality.money | whole number | 0 | 100 | 15049 | Personality: contracts, mentoring, morale (money) |
| personality.spotlight | whole number | 0 | 100 | 15049 | Personality: contracts, mentoring, morale (spotlight) |
| position | String |  |  | 15049 | Position |
| potential | whole number | 0 | 99 | 15049 | How good he may become |
| ratings.acceleration | whole number | 20 | 99 | 13728 | How quickly he gets up to speed |
| ratings.balance | whole number | 20 | 99 | 13728 | Stays on his feet when he is hit |
| ratings.butterfly | whole number | 20 | 99 | 1321 | Low saves |
| ratings.checking_accuracy | whole number | 20 | 99 | 13728 | Hits cleanly |
| ratings.checking_power | whole number | 20 | 99 | 13728 | Hits that win the puck back |
| ratings.defensive_pass_vision | whole number | 20 | 99 | 13728 | Sees the pass before it is made |
| ratings.defensive_positioning | whole number | 20 | 99 | 13728 | Between his man and the net |
| ratings.defensive_stick | whole number | 20 | 99 | 13728 | Keeps his stick in the lane |
| ratings.deking | whole number | 20 | 99 | 13728 | Beats a defender one against one |
| ratings.durability | whole number | 36 | 99 | 15049 | How seldom he gets hurt |
| ratings.edge_work | whole number | 20 | 99 | 13728 | Turns, cuts and stops |
| ratings.faceoffs | whole number | 20 | 99 | 13728 | How often he wins the draw |
| ratings.gap_control | whole number | 20 | 99 | 13728 | Stays close to the carrier |
| ratings.goalie_iq | whole number | 23 | 99 | 1321 | Reads the play |
| ratings.offensive_positioning | whole number | 20 | 99 | 13728 | Finds the open ice |
| ratings.offensive_stick | whole number | 20 | 99 | 13728 | Has his stick where the puck will be |
| ratings.pass_accuracy | whole number | 20 | 99 | 13728 | Puts his passes on the stick |
| ratings.pass_power | whole number | 20 | 99 | 13728 | Passes hard enough to get through |
| ratings.pass_vision | whole number | 20 | 99 | 13728 | Sees the open man |
| ratings.positioning | whole number | 22 | 99 | 1321 | Where he stands |
| ratings.puck_control | whole number | 20 | 99 | 13728 | Catches hard passes and seldom fumbles |
| ratings.puck_protection | whole number | 20 | 99 | 13728 | Body between puck and defender |
| ratings.quick_release | whole number | 20 | 99 | 13728 | Gets the shot away early |
| ratings.rebounds | whole number | 21 | 99 | 1321 | What he does with what he stops |
| ratings.reflexes | whole number | 23 | 99 | 1321 | How fast he reacts to a shot |
| ratings.shot_blocking | whole number | 20 | 99 | 13728 | Gets in the lane when the shot comes |
| ratings.shot_decisions | whole number | 20 | 99 | 13728 | Knows when to shoot and when to wait |
| ratings.shot_vision | whole number | 20 | 99 | 13728 | Sees where the goalie leaves room |
| ratings.skating | whole number | 20 | 99 | 13728 | How fast he gets |
| ratings.slap_accuracy | whole number | 20 | 99 | 13728 | How often his slap shot goes where he wants it |
| ratings.slap_power | whole number | 20 | 99 | 13728 | How hard his slap shot is |
| ratings.stand_up | whole number | 20 | 99 | 1321 | High saves |
| ratings.stick_checking | whole number | 20 | 99 | 13728 | Takes the puck off a carrier with his stick |
| ratings.strength | whole number | 20 | 99 | 13728 | Wins battles, holds his place |
| ratings.takeaways | whole number | 20 | 99 | 13728 | Reads the play and steps in |
| ratings.toughness | whole number | 20 | 99 | 13728 | Plays through hits and small injuries |
| ratings.wrist_accuracy | whole number | 20 | 99 | 13728 | Picks his spots with a wrist shot |
| ratings.wrist_power | whole number | 20 | 99 | 13728 | How hard his wrist shot is |
| scout_error | whole number | -30 | 23 | 15049 | Kept as stored |
| scout_range | whole number | 0 | 12 | 15049 | Kept as stored |
| scouted | whole number | 0 | 0 | 15049 | Kept as stored |
| sense.anticipation | whole number | 32 | 97 | 13728 | A sense from before ratings had parts, kept for old saves (anticipation) |
| sense.composure | whole number | 34 | 99 | 13728 | A sense from before ratings had parts, kept for old saves (composure) |
| sense.decisions | whole number | 35 | 99 | 13728 | A sense from before ratings had parts, kept for old saves (decisions) |
| sense.judgment | whole number | 38 | 93 | 1321 | A sense from before ratings had parts, kept for old saves (judgment) |
| sense.nerve | whole number | 37 | 97 | 1321 | A sense from before ratings had parts, kept for old saves (nerve) |
| sense.posts | whole number | 39 | 94 | 1321 | A sense from before ratings had parts, kept for old saves (posts) |
| sense.reads | whole number | 42 | 93 | 1321 | A sense from before ratings had parts, kept for old saves (reads) |
| shoots | String |  |  | 15049 | Kept as stored |
| side | String |  |  | 4793 | Kept as stored |
| skills.net_front_hands | String |  |  | 8935 | Stick skill (net_front_hands) |
| sure | whole number | 0 | 0 | 15049 | Kept as stored |
| tendencies.block | whole number | 0 | 100 | 13728 | A habit: what he likes to do, from 0 to 99 (block) |
| tendencies.challenge | whole number | 0 | 100 | 1321 | A habit: what he likes to do, from 0 to 99 (challenge) |
| tendencies.discipline | whole number | 0 | 100 | 13728 | A habit: what he likes to do, from 0 to 99 (discipline) |
| tendencies.fight | whole number | 0 | 96 | 13728 | A habit: what he likes to do, from 0 to 99 (fight) |
| tendencies.forecheck | whole number | 0 | 100 | 8935 | A habit: what he likes to do, from 0 to 99 (forecheck) |
| tendencies.join | whole number | 0 | 98 | 4793 | A habit: what he likes to do, from 0 to 99 (join) |
| tendencies.net | whole number | 0 | 100 | 13728 | A habit: what he likes to do, from 0 to 99 (net) |
| tendencies.physical | whole number | 0 | 100 | 13728 | A habit: what he likes to do, from 0 to 99 (physical) |
| tendencies.play_puck | whole number | 0 | 100 | 1321 | A habit: what he likes to do, from 0 to 99 (play_puck) |
| tendencies.power | whole number | 0 | 100 | 13728 | A habit: what he likes to do, from 0 to 99 (power) |
| tendencies.risk | whole number | 0 | 100 | 13728 | A habit: what he likes to do, from 0 to 99 (risk) |
| tendencies.shoot | whole number | 0 | 100 | 13728 | A habit: what he likes to do, from 0 to 99 (shoot) |
| tendencies.smother | whole number | 0 | 93 | 1321 | A habit: what he likes to do, from 0 to 99 (smother) |
| tendencies.streaky | whole number | 0 | 100 | 15049 | A habit: what he likes to do, from 0 to 99 (streaky) |
| worked_out.agility | number | 27.25 | 95.75 | 13728 | Kept as stored |
| worked_out.checking | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.defending | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.defense | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.defensive_iq | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.offensive_iq | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.overall | whole number | 23 | 94 | 15049 | Kept as stored |
| worked_out.passing | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.physical | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.playmaking | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.puck_handling | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.sense_anticipation | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.sense_composure | whole number | 34 | 99 | 13728 | Kept as stored |
| worked_out.sense_decisions | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.sense_judgment | number | 20 | 93.5 | 1321 | Kept as stored |
| worked_out.sense_nerve | whole number | 37 | 97 | 1321 | Kept as stored |
| worked_out.sense_posts | number | 32.25 | 85.75 | 1321 | Kept as stored |
| worked_out.sense_reads | number | 20 | 94 | 1321 | Kept as stored |
| worked_out.sense_total | whole number | 28 | 93 | 15049 | Kept as stored |
| worked_out.shooting | number | 20 | 99 | 13728 | Kept as stored |
| worked_out.stamina | whole number | 38 | 99 | 13728 | Kept as stored |

### Tables and formulas that decide what they are worth

- `core/personality.gd`: DRIVE, FILE, GROWN_UP, SPEED_LIMITS, TRAITS
- `core/player.gd`: GOALIE_CRAFT, GOALIE_RATINGS, HOT, IQ_RATINGS, LEFT_SHARE, OLD_GOALIE_WEIGHTS, OLD_WEIGHTS, OVERALL_WEIGHTS, POSITIONS, SKATER_RATINGS, STAMINA
- `core/player_randomizer.gd`: FEATURES, FILE, GEAR, LOOKS, NEEDS_TEMPLES, PEOPLE_PARTS, RECEDING_CUTS, SECTIONS
- `core/roster_file.gd`: BEFORE, COLUMNS, COLUMN_NAMES, MAX_BYTES, MAX_NAME_LENGTH, MAX_PLAYERS, POSITION_NAMES, SENSE, SKILL, STYLE
- `core/sense.gd`: ALL, EXPERIENCE, FROM_IQ, FROM_RATINGS, FROM_STYLE, HABITS, HIGHEST, LOWEST, MOST_WORTH, SHARED, USUAL, USUAL_IQ, WORDS, WORTH, YEARS_MATTER
- `core/skills.gd`: ABOUT, DURABILITY, DURABILITY_SPREAD, FALLBACK, FROM, GROUPS, HEAD, HIGHEST, LOWEST, LUCK, MAIN, OLD, OLD_GROUPS, PARTS, USUAL_DURABILITY
- `core/stamina.gd`: LIMITS, MEANING, SKATING, SPREAD, USUAL
- `core/stick_skill.gd`: FROM_ANTICIPATION, FROM_RATINGS, FROM_STYLE, HIGHEST, KEY, LOWEST, SPREAD, USUAL
- `core/sub_skills.gd`: LEARNS, LEARNS_UNTIL, MOST_WORTH, NO, TRAITS, TRAIT_RATINGS, TRAIT_STYLE, TRAIT_WORTH, YES
- `core/tendencies.gd`: ALL, FROM_RATINGS, STYLES, USUAL
- `sim/goaltending.gd`: ALONE, AROUND, CLOSE, FAR
- `sim/skill_effects.gd`: BLOCKING, BLOCKS, CLOSES, COVERS, DEKES, DRAWS, EDGES, ENTRIES, FUMBLES, GAP, GETS_THROUGH, HEALS, HITS_STICKS, HOLDS_GAP, HURTS, KEEPS, LANES, MISSES, NET_FINDS, NET_FINISH, PROTECTION, PROTECTS, RUSHES, SCREENS, SEES, SHOT, SHRUGS, STANDS, STICK, STRETCHES, USUAL, WINS_PUCKS

## College Basketball

Defined in core/player.gd, core/body_size.gd. 21440 stored players read from 8 sources: league1, league1_recruits, league1_recruits_saved, league1_saved, league2, league2_recruits, league2_recruits_saved, league2_saved.

| Field | Kind | Lowest found | Highest found | Players with it | What it means |
|---|---|---|---|---|---|
| age | whole number | 17 | 24 | 21440 | Years |
| freak | String |  |  | 21440 | A rare body |
| hand | String |  |  | 21440 | The hand he shoots with |
| height | whole number | 68 | 90 | 21440 | Inches |
| personality.ambition | whole number | 0 | 100 | 21440 | Personality: contracts, mentoring, morale (ambition) |
| personality.cool | whole number | 0 | 100 | 21440 | Personality: contracts, mentoring, morale (cool) |
| personality.drive | whole number | 0 | 100 | 21440 | Personality: contracts, mentoring, morale (drive) |
| personality.leadership | whole number | 0 | 100 | 21440 | Personality: contracts, mentoring, morale (leadership) |
| personality.loyalty | whole number | 0 | 100 | 21440 | Personality: contracts, mentoring, morale (loyalty) |
| personality.money | whole number | 0 | 100 | 21440 | Personality: contracts, mentoring, morale (money) |
| personality.spotlight | whole number | 0 | 100 | 21440 | Personality: contracts, mentoring, morale (spotlight) |
| position | String |  |  | 21440 | Position |
| potential | whole number | 46 | 99 | 21440 | How good he may become |
| ratings.agility | whole number | 25 | 99 | 21440 | How quickly he starts, stops and turns |
| ratings.ball_handle | whole number | 25 | 98 | 21440 | Dribbles without losing it |
| ratings.block | whole number | 25 | 99 | 21440 | Blocks shots |
| ratings.close_shot | whole number | 25 | 91 | 21440 | Shots from close up |
| ratings.defensive_iq | whole number | 25 | 94 | 21440 | Reads the floor without it |
| ratings.defensive_rebound | whole number | 25 | 96 | 21440 | Rebounds at his own end |
| ratings.driving_dunk | whole number | 25 | 99 | 21440 | Dunks on the move |
| ratings.driving_layup | whole number | 25 | 99 | 21440 | Layups on the move |
| ratings.durability | whole number | 33 | 99 | 21440 | How seldom he gets hurt |
| ratings.free_throw | whole number | 29 | 99 | 21440 | Free throws |
| ratings.interior_defense | whole number | 25 | 99 | 21440 | Defense close to the hoop |
| ratings.mid_range | whole number | 25 | 97 | 21440 | Jump shots inside the line |
| ratings.offensive_iq | whole number | 25 | 99 | 21440 | Reads the floor with the ball |
| ratings.offensive_rebound | whole number | 25 | 99 | 21440 | Rebounds at their end |
| ratings.pass_accuracy | whole number | 25 | 93 | 21440 | Puts his passes where he wants |
| ratings.perimeter_defense | whole number | 25 | 99 | 21440 | Defense outside |
| ratings.post_control | whole number | 25 | 99 | 21440 | Backing his man down |
| ratings.speed | whole number | 25 | 99 | 21440 | How fast he runs |
| ratings.speed_with_ball | whole number | 25 | 99 | 21440 | How fast he is with the ball |
| ratings.stamina | whole number | 39 | 96 | 21440 | How slowly he tires |
| ratings.standing_dunk | whole number | 25 | 99 | 21440 | Dunks from standing |
| ratings.steal | whole number | 25 | 99 | 21440 | Takes the ball away |
| ratings.strength | whole number | 25 | 99 | 21440 | How strong he is |
| ratings.three_point | whole number | 25 | 99 | 21440 | Jump shots from outside |
| ratings.vertical | whole number | 25 | 99 | 21440 | How high he jumps |
| scout_error | number | -9 | 9 | 21440 | Kept as stored |
| scouted | whole number | 0 | 0 | 21440 | Kept as stored |
| stars | whole number | 0 | 5 | 21440 | Kept as stored |
| weight | whole number | 150 | 318 | 21440 | Pounds |
| wingspan | whole number | 70 | 98 | 21440 | Inches from hand to hand |
| worked_out.overall | whole number | 40 | 82 | 21440 | Kept as stored |
| worked_out.overall_C | number | 31.35 | 80.78 | 21440 | Kept as stored |
| worked_out.overall_PF | number | 33.15 | 80.38 | 21440 | Kept as stored |
| worked_out.overall_PG | number | 30.66 | 80.39999999999999 | 21440 | Kept as stored |
| worked_out.overall_SF | number | 34.55 | 80.97 | 21440 | Kept as stored |
| worked_out.overall_SG | number | 31.55 | 81.76 | 21440 | Kept as stored |
| worked_out.style | String |  |  | 21440 | Kept as stored |
| year | whole number | 0 | 4 | 21440 | Kept as stored |

### Tables and formulas that decide what they are worth

- `core/body_size.gd`: HEIGHTS, MAX, MIN, PER_INCH, PER_REACH, USUAL_REACH, WEIGHTS
- `core/development.gd`: PACE, SPEED
- `core/freaks.gd`: KINDS, SHARE
- `core/personality.gd`: FILE, GROWN_UP, TRAITS
- `core/player.gd`: GROUPS, LAST_YEAR, POSITIONS, POSITION_NAMES, RATINGS, STATS, TITLES, WEIGHTS, YEARS, YEAR_NAMES
- `core/player_maker.gd`: TO_GROW
- `core/styles.gd`: FINISHES, FINISH_SHARES, PLAIN, PLAIN_ABOUT, STYLES, USUAL

