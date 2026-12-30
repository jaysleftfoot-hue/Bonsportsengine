class_name Phrasebook
extends RefCounted
## The newspaper's wording. Every entry is a list of ways to say one thing. The writer picks one it has not used
## lately, then fills it in: {slot} is a fact, [one|two|three] is a choice made on the spot.
## Keys are "<story>.h" for headlines, ".lead" for the opening sentence when the story leads the page, and ".body"
## for a sentence further down. Leads carry the result themselves through {beat_L}, {W_beat_L} and the like.
## Rules for new entries: past tense, no "was/were/has/have" straight after a team slot (use the _were and _have
## slots), no quotes, and nothing the fact sheet does not hold.

## How one team beat another, by how close it was: [past, plain].
const VERBS := {
	"close": [["edged", "edge"], ["slipped past", "slip past"], ["nipped", "nip"], ["held off", "hold off"], ["got past", "get past"], ["squeezed past", "squeeze past"], ["beat", "beat"]],
	"clear": [["beat", "beat"], ["topped", "top"], ["downed", "down"], ["defeated", "defeat"], ["got past", "get past"], ["handled", "handle"], ["turned back", "turn back"]],
	"big": [["routed", "rout"], ["rolled past", "roll past"], ["hammered", "hammer"], ["overwhelmed", "overwhelm"], ["ran away from", "run away from"], ["thumped", "thump"], ["breezed past", "breeze past"]],
	"long": [["outlasted", "outlast"], ["edged", "edge"], ["beat", "beat"], ["got past", "get past"], ["survived", "survive"]],
}
## The same from the loser's side.
const LOSSES := {
	"close": ["fell {score} to", "lost {score} to", "came up a goal short against", "dropped a {score} decision to"],
	"clear": ["fell {score} to", "lost {score} to", "dropped a {score} decision to", "came up short against"],
	"big": ["fell {score} to", "lost {score} to", "had no answer for", "were beaten {score} by"],
	"long": ["fell {score}{ot} to", "lost {score}{ot} to", "dropped a {score} decision{ot} to"],
}

const PHRASES := {
	# --- How goals are told in the run of play. {S} is the scorer, {theT} his team, {sc} the score, {at} the time. ---
	"goal.first": [
		"{S} opened the scoring {at}{how}{help}", "{S} put {theT} on the board {at}{how}{help}", "{theT} struck first when {S} scored {at}{how}{help}",
		"{S} got {theT} going {at}{how}{help}", "the first goal came {at}, when {S} [beat|solved] {Gx}{how}{help}", "{S} gave {theT} a 1-0 lead {at}{how}{help}",
	],
	"goal.tie": [
		"{S} tied it {sc} {at}{how}{help}", "{S} pulled {theT} level {at}{how}{help}", "{S} answered {at}{how}{help}", "{theT} drew even on a goal by {S} {at}{how}",
		"{S} [evened|squared] the score at {sc} {at}{how}{help}", "{S} got {theT} back to {sc} {at}{how}{help}",
	],
	"goal.ahead": [
		"{S} put {theT} [ahead|in front|up] {sc} {at}{how}{help}", "{S} gave {theT} the lead {at}{how}{help}", "{S} broke the tie {at}{how}{help}",
		"{theT} went [ahead|in front] {sc} when {S} scored {at}{how}{help}", "{S} put {theT} on top {sc} {at}{how}{help}",
	],
	"goal.more": [
		"{S} made it {sc} {at}{how}{help}", "{S} stretched the lead to {sc} {at}{how}{help}", "{S} added another {at}{how}{help}", "{S} padded the lead {at}{how}{help}",
		"{S} pushed the margin to {gap} {at}{how}{help}", "it was {sc} after {S} scored {at}{how}{help}",
	],
	"goal.cut": [
		"{S} cut the deficit to {sc} {at}{how}{help}", "{S} got {theT} within {gap} {at}{how}{help}", "{S} pulled one back {at}{how}{help}",
		"{S} trimmed the lead to {sc} {at}{how}{help}", "{S} kept {theT} in it {at}{how}{help}", "{theT} got one back from {S} {at}{how}{help}",
	],
	"goal.winner": [
		"{S} scored the winner {at}{how}{help}", "{S} put {theT} ahead to stay {at}{how}{help}", "{S} settled it {at}{how}{help}",
		"the deciding goal came from {S} {at}{how}{help}", "{S} broke the tie for good {at}{how}{help}",
	],
	"goal.empty": [
		"{S} [sealed|finished|closed] it into an empty net {at}", "{S} added an empty-net goal {at}", "{S} hit the empty net {at} to make it {sc}",
	],
	"goal.also": [
		"{names} also scored for {theT}", "{theT} got {other_goals} from {names}", "{names} had {other_goals} for {theT}",
	],
	"goal.rest": [
		"{names} scored for {theT}", "{theT} got {the_goals} from {names}", "{names} did the scoring for {theT}",
	],
	"flow.bridge.lead": ["{n_more} left {theT} [ahead|in front|up] {sc}", "After {n_more}, {theT} led {sc}", "{theT} led {sc} after {n_more}", "{n_more} followed, and {theT} led {sc}"],
	"flow.bridge.tie": ["{n_more} left it tied {sc}", "After {n_more}, it was {sc}", "It was {sc} after {n_more}", "{n_more} followed, and the score was {sc}"],
	"flow.none": [
		"Neither team scored in the {period}", "The {period} passed without a goal", "There was no scoring in the {period}", "The {period} went by scoreless",
		"Nobody scored in the {period}", "The {period} was scoreless", "The {period} produced no goals", "The teams skated through a scoreless {period}",
	],
	"flow.none.two": [
		"There was no scoring in the {p1} or {p2} period", "Neither team scored in the {p1} or the {p2}", "The {p1} and {p2} periods [passed|went by] without a goal",
		"Nobody scored in the {p1} or {p2} period", "The {p1} and {p2} periods were scoreless", "No goals came in the {p1} or the {p2}", "The {p1} and {p2} periods produced no goals",
	],
	"flow.blank": [
		"Neither team scored through {n} periods and overtime", "Regulation and overtime produced no goals", "The goaltenders gave up nothing through {n} periods and overtime",
	],
	"flow.shootout": [
		"{theW} then took the shootout", "the shootout went {theW's} way", "{theW} came out ahead in the shootout", "it took a shootout, and {theW} won it",
	],
	"help.one": [", set up by {A}", ", assisted by {A}", " off a pass from {A}", ", with {A} assisting", " on a feed from {A}"],
	"help.two": [", set up by {A} and {B}", ", assisted by {A} and {B}", ", with {A} and {B} assisting", ", with help from {A} and {B}"],

	# --- The goalies, the shots and the standing, for the paragraphs after the story. ---
	"net.both": [
		"{G} [made|finished with] {saves} saves for {theT}, and {G2} stopped {saves2} shots for {theX}", "{G} stopped {saves} of {faced} shots[ in the win|]. {G2} made {saves2} saves for {theX}",
		"In goal, {G} made {saves} saves and {G2} made {saves2}", "{theT} got {saves} saves from {G}. {G2} [finished with|had] {saves2} at the other end",
	],
	"net.one": ["{G} [made|finished with] {saves} saves for {theT}", "{G} stopped {saves} of {faced} shots for {theT}"],
	"shots.far": [
		"{theT} outshot {theX} {shots}", "Shots [favored|went] {theT} {shots}", "{theT} finished with a {shots} [edge|advantage] in shots",
	],
	"shots.near": ["Shots were {shots} for {theT}", "The shot count [finished|ended] {shots} in favor of {theT}", "{theT} had a slim {shots} edge in shots"],
	"shots.even": ["Each team had {n} shots", "Shots were even at {n}"],
	"power": [
		"{theT} went {ppg} for {pp} on the power play[, and {theX} {ppg2} for {pp2}|; {theX} went {ppg2} for {pp2}]", "On the power play, {theT} finished {ppg} for {pp} and {theX} {ppg2} for {pp2}",
	],
	"stand.win": [
		"The win [moved|lifted] {theT} to {record}", "{theT} improved to {record}", "{Tcity} moved to {record} with the win", "With the win, {theT} moved to {record}",
	],
	"stand.loss": [
		"The loss [dropped {theT} to|left {theT} at] {record}", "{theT} fell to {record}", "{Tcity} dropped to {record} with the loss", "{theT} slipped to {record}",
	],
	"stand.tie": ["The point left {theT} at {record}", "{theT} moved to {record}"],
	"stand.place": [", {nth} in the {group}", ", good for {nth} in the {group}", ", {nth} in the {group} standings"],
	"stand.place.low": [", {nth} in the {group}", ", {nth} in the {group} standings", ", which is {nth} in the {group}"],
	"next.home": [
		"{theT} [host|welcome|entertain] {theN} on {date}", "Next up for {theT} [is|is a visit from] {theN}, on {date}", "{theN} [visit|come to town] on {date}",
		"{theT} stay home to [face|meet|play] {theN} on {date}",
	],
	"next.away": [
		"{theT} [visit|travel to face|go on the road to play] {theN} on {date}", "Next up for {theT} is a trip to {Ncity} on {date}", "{theT} play at {Ncity} on {date}",
		"A road game [against|with] {theN} [follows|is next] on {date}",
	],
	"next.none": ["That was the last game on {theT's} schedule", "{theT} have no more games scheduled"],

	# --- Stories. ---
	"comeback.h": [
		"{W} [rally|storm back|come back|fight back] to [beat|edge|top] {L}{h_ot}", "{W} erase {deficit} deficit, [beat|edge|stun] {L}{h_ot}", "Down {def_score}, {W} [rally past|come back on|turn the tables on] {L}",
		"{L} let {deficit} lead slip away against {W}", "{W} [climb|dig] out of {deficit} hole to [beat|top] {L}", "Comeback [lifts|carries] {W} past {L}{h_ot}",
	],
	"comeback.lead": [
		"{theW} [erased|wiped out|climbed out of|overcame] a {deficit} deficit and {beat_L} {when}.", "Down {def_score} in the {def_period}, {theW} [rallied|came back|fought back] {to_beat_L} {when}.",
		"{theL} led {def_score} in the {def_period} {when}. {theW} [took it from there|had the last word|did the rest], [rallying|coming back] for {a_win}.",
		"A {deficit} lead was not enough for {theL}, who {fell_to_W} {when} after {theW} [scored {run} straight goals|rallied].",
		"{theW} trailed {def_score} in the {def_period} before [turning the game around|finding their legs|rallying] for {a_win_over_L} {when}.",
	],
	"comeback.body": [
		"{theT} trailed {def_score} in the {def_period} before [rallying|coming back]", "It was a comeback: {theT} [were|had been] down {def_score} in the {def_period}",
		"{theT} had to [erase|make up] a {deficit} deficit to get there",
	],
	"comeback.late.lead": [
		"{theW} trailed [going into|entering|heading into] the {last} period and still {beat_L} {when}.", "Behind [in|entering] the {last} period, {theW} [rallied|came back] {to_beat_L} {when}.",
		"{theL} took a lead into the {last} period {when} and could not [hold|protect|keep] it, [falling|losing] {score}{ot} to {theW}.",
	],
	"comeback.late.h": ["{W} [rally|come back] in {last} to [beat|edge|top] {L}{h_ot}", "Late [rally|push|surge] [lifts|carries] {W} past {L}{h_ot}", "{L} can't hold [late|third-period] lead against {W}"],
	"comeback.late.body": ["{theT} trailed in the {last} period before [rallying|coming back]", "{theT} did it from behind, trailing in the {last} period"],

	"hat_trick.h": [
		"{Plast} hat trick [powers|leads|carries|lifts] {T} past {X}", "{Plast} scores {n}, {T} [beat|top|handle] {X}", "{Plast} [nets|bags|collects] hat trick as {T} [beat|top|down] {X}",
		"Three for {Plast}: {T} [beat|top|get past] {X}", "{Plast} [has|records|posts] hat trick in {T} win",
	],
	"hat_trick.lost.h": ["{Plast} hat trick not enough as {X} [beat|top|edge] {T}", "{X} [beat|top|get past] {T} despite {Plast} hat trick", "{Plast} scores {n}, but {X} [take|win] it"],
	"hat_trick.lead": [
		"{P} scored {n} [times|goals] and {theW} {beat_L} {when}.", "{P} [had|recorded|collected] a hat trick {when}, [leading|carrying|sending] {theW} to {a_win_over_L}.",
		"{theW} {beat_L} {when} behind {n} goals from {P}.", "{P} [did most of the damage|led the way] with {n} goals as {theW} {beat_L} {when}.",
	],
	"hat_trick.lost.lead": [
		"{P} scored {n} [times|goals] {when}, and it was not enough: {theL} {fell_to_W}.", "A hat trick from {P} could not save {theL}, who {fell_to_W} {when}.",
		"{theW} {beat_L} {when} despite {n} goals from {P}.",
	],
	"hat_trick.body": [
		"{P} scored {n} [times|goals] for {theT}", "{P} [had|finished with|recorded] a hat trick for {theT}", "{theT} got {n} goals from {P}",
		"{P} [completed|finished] his hat trick {hat_at}",
	],

	"big_night.h": [
		"{Plast} [has|posts|collects] {pts} as {T} [beat|top|down] {X}", "{Plast} [leads|paces|drives] {T} past {X}", "{pts_cap} for {Plast} in {T} win over {X}",
		"{Plast}, {T} [too much|a handful] for {X}",
	],
	"big_night.lost.h": ["{X} [beat|top] {T} despite {pts} from {Plast}", "{Plast} [has|posts] {pts}, but {X} [beat|top] {T}"],
	"big_night.lead": [
		"{P} had {line} and {theW} {beat_L} {when}.", "{P} [had a hand in|figured in|was in on] {pts_n} goals {when} as {theW} {beat_L}.",
		"{theW} {beat_L} {when}, with {P} [contributing|supplying|putting up] {line}.", "With {line}, {P} [led|paced|drove] {theW} to {a_win_over_L} {when}.",
	],
	"big_night.lost.lead": ["{P} had {line} {when}, but {theL} {fell_to_W}.", "{theW} {beat_L} {when} despite {line} from {P}."],
	"big_night.body": [
		"{P} finished with {line} for {theT}", "{P} had {line}", "{P} [was in on|had a hand in|figured in] {pts_n} of {theT's} goals", "{theT} got {line} from {P}",
	],

	"shutout.h": [
		"{Glast} [blanks|shuts out|stops] {L} as {W} win {score}", "{Glast} makes {saves} saves, {W} [blank|shut out] {L}", "{W} [blank|shut out|silence] {L} {score}",
		"{Glast}, {W} shut the door on {L}", "{Glast} stops {saves} in {W} shutout", "{W} win {score} behind {Glast} shutout", "No way past {Glast} as {W} [beat|top] {L}",
		"{Glast} perfect in {W} win over {L}", "{L} held scoreless by {Glast}, {W}", "{Glast} posts {saves}-save shutout against {L}", "{W} ride {Glast} shutout past {L}",
		"{Glast} turns away all {saves} as {W} [top|beat] {L}", "Nothing gets by {Glast}: {W} {score}, {L} 0",
	],
	"shutout.lead": [
		"{G} [stopped|turned aside|turned away] all {saves} shots he faced and {theW} {beat_L} {when}.", "{G} made {saves} saves for the shutout as {theW} {beat_L} {when}.",
		"{theW} {beat_L} {when} behind {article_saves} {saves}-save shutout from {G}.", "{theL} [put|fired|sent] {saves} shots at {G} {when} and none went in. {theW} won {score}{ot}.",
	],
	"shutout.body": [
		"{G} [stopped|turned aside] all {saves} shots for the shutout", "{G} made {saves} saves for his {so_nth} shutout of the season", "{G} did not allow a goal on {saves} shots",
		"The shutout was {G's}: {saves} shots, {saves} saves",
	],
	"shutout.first.body": ["{G} made {saves} saves for the first shutout of his career", "It was the first career shutout for {G}, who stopped {saves} shots"],
	"shutout.team.h": ["{W} [blank|shut out] {L} {score}", "{W} keep {L} off the board"],
	"shutout.team.lead": ["{theW} did not allow a goal and {beat_L} {when}.", "{theL} could not score {when}, and {theW} won {score}{ot}."],
	"shutout.team.body": ["{theT} kept {theX} off the board on {saves} shots", "{theT} did not allow a goal"],

	"blowout.h": [
		"{W} [rout|roll past|hammer|run over|overwhelm] {L} {score}", "{W} score {wg_word}, [rout|bury|flatten] {L}", "{W} [pour it on|run away] against {L}",
		"{W} leave no doubt in {score} [rout|win] over {L}", "Long night for {L} as {W} [roll|cruise] {score}",
	],
	"blowout.lead": [
		"{theW} scored {wg_word} [times|goals] and {beat_L} {when}.", "It was [one-sided|lopsided] {when}: {theW} {beat_L}.",
		"{theW} left no doubt {when}, [rolling|cruising] to {a_win_over_L}.", "{theL} had no answers {when} and {fell_to_W}.",
		"{theW} [built|ran up] a {margin}-goal margin on {theL} {when} in {a_win}.",
	],
	"blowout.body": [
		# Nothing: the score has been given, and saying it again in other words is filler.
	],

	"overtime.h": [
		"{Plast} [wins it|ends it|scores] in overtime as {W} [beat|edge|top] {L}", "{W} [edge|beat|outlast|get past] {L} in overtime", "{Plast} overtime goal [lifts|sends] {W} past {L}",
		"{W} need overtime to [beat|get past|put away] {L}", "Overtime winner from {Plast} [sinks|beats|finishes] {L}",
	],
	"overtime.lead": [
		"{P} scored {ot_time} into {ot_name} and {theW} {beat_L_plain} {when}.", "{P} [ended it|won it|settled it] {ot_time} into {ot_name}, giving {theW} {a_win_over_L} {when}.",
		"{theW} needed {ot_name} to do it, but {beat_L_plain} {when} on a goal by {P}.", "It took {ot_name}. {P} scored at {ot_clock} and {theW} {beat_L_plain} {when}.",
	],
	"overtime.body": [
		"{P} scored the winner {ot_time} into {ot_name}", "The game went to {ot_name}, where {P} [ended|won|settled] it at {ot_clock}", "{P} [won|ended] it in {ot_name}",
	],

	"shootout.h": [
		"{W} [edge|beat|outlast|get past] {L} in shootout", "{W} take shootout from {L}", "Shootout goes to {W} over {L}", "{W} [win|prevail] in shootout after {tie_score} [draw|deadlock]",
	],
	"shootout.lead": [
		"{theW} won the shootout and {beat_L} {when}.", "It took a shootout, and {theW} [came out ahead|won it], [beating|edging] {theL} {score} {when}.",
		"{theW} and {theL} [were|stood] tied {tie_score} after overtime {when}. The shootout [went to|belonged to] {theW}, who took a {score} win.", "Regulation and overtime [settled nothing|were not enough] {when}. {theW} won the shootout and with it the game, {score} over {theL}.",
	],
	"shootout.body": ["The game was [decided|settled] in a shootout after a {tie_score} tie", "It took a shootout to [separate|split] the teams", "Overtime settled nothing, and {theT} took the shootout"],

	"late_winner.h": [
		"{Plast} [wins it|scores] late as {W} [beat|edge|top] {L}", "Late goal from {Plast} [lifts|sends] {W} past {L}", "{W} [edge|beat|get past] {L} on late {Plast} goal",
		"{Plast} [breaks|snaps] tie with {left_h} left, {W} [beat|edge] {L}", "{W} [strike|score] late to [beat|edge|sink] {L}",
	],
	"late_winner.lead": [
		"{P} scored with {left} [left|remaining|to play] and {theW} {beat_L} {when}.", "{P} broke a tie with {left} [left|remaining] {when}, [giving|handing] {theW} {a_win_over_L}.",
		"{theW} {beat_L} {when} on a goal by {P} with {left} [left|to play] in the {last} period.", "With {left} [left|remaining] and the score tied, {P} [scored|put one in], and {theW} {beat_L} {when}.",
	],
	"late_winner.body": ["{P} scored the winner with {left} [left|remaining]", "The deciding goal came with {left} left, from {P}", "{P} broke the tie with {left} to play"],

	"goalie_duel.h": [
		"{W} [edge|beat|get past] {L} {score} in goaltenders' duel", "{Glast} outduels {G2last} as {W} [edge|beat] {L}", "Goals [scarce|hard to come by] as {W} [edge|beat] {L} {score}",
		"{Glast}, {G2last} trade saves; {W} win {score}",
	],
	"goalie_duel.lead": [
		"{G} and {G2} [traded saves|matched each other save for save] {when}, and {theW} {beat_L}.", "Goals were [scarce|hard to come by] {when}. {theW} found one more than {theL} and won {score}{ot}.",
		"{theW} {beat_L} {when} in a game [owned|run|controlled] by the two goaltenders.", "{G} made {saves} saves, {G2} made {saves2}, and {theW} {beat_L} {when}.",
	],
	"goalie_duel.body": ["Both goaltenders were [sharp|hard to beat]: {G} made {saves} saves and {G2} made {saves2}", "{G} and {G2} [combined for|made] {both} saves between them", "Between them, {G} and {G2} stopped {both} shots"],

	"stolen.h": [
		"{Glast} makes {saves} saves as {W} [steal one from|hold off|survive] {L}", "{Glast} [stands tall|holds the fort], {W} [edge|beat] {L}", "Outshot {shots_l}, {W} [beat|edge] {L} behind {Glast}",
		"{Glast} stops {saves}, [carries|lifts] {W} past {L}",
	],
	"stolen.lead": [
		"{G} made {saves} saves and {theW}, outshot {shots_l}, {beat_L} {when}.", "{theL} had most of the shots {when}. {theW} had {G}, who made {saves} saves, and won {score}{ot}.",
		"Outshot {shots_l}, {theW} [leaned on|rode] {G} {to_beat_L} {when}.", "{G} [turned aside|stopped] {saves} of {faced} shots {when} and {theW} {beat_L}.",
	],
	"stolen.body": ["{theT} [were|had been] outshot {shots_l}, but {G} made {saves} saves", "{G} [was the difference|kept {theT} in it], stopping {saves} of {faced} shots"],

	"special_teams.power_play.h": ["Power play [carries|lifts|drives] {W} past {L}", "{W} [cash in|strike {ppg_word} times] on power play, [beat|top] {L}", "{W} power play [too much for|sinks|burns] {L}"],
	"special_teams.power_play.lead": [
		"{theW} scored {ppg_word} [times|goals] on the power play and {beat_L} {when}.", "The power play [made the difference|decided it] {when}: {theW} went {ppg} for {pp} and {beat_L}.",
		"{theW} {beat_L} {when}, converting {ppg} of {pp} power plays.",
	],
	"special_teams.power_play.body": ["{theT} scored {ppg_word} [times|goals] on {pp_word} power plays", "The power play [was the difference|did the damage] for {theT}, going {ppg} for {pp}"],
	"special_teams.short_handed.h": ["Short-handed goal [lifts|sends] {W} past {L}", "{W} [beat|edge] {L} on short-handed goal"],
	"special_teams.short_handed.lead": ["{theW} scored the deciding goal while short-handed and {beat_L} {when}.", "A short-handed goal [made the difference|decided it] {when} as {theW} {beat_L}."],
	"special_teams.short_handed.body": ["The winning goal came while {theT} [were|had been left] short-handed", "{theT} got the deciding goal while killing a penalty"],
	"special_teams.penalty_kill.h": ["{W} kill {faced} penalties, [beat|edge|hold off] {L}", "Penalty kill [carries|holds up for] {W} against {L}"],
	"special_teams.penalty_kill.lead": ["{theW} killed all {faced_word} penalties they took and {beat_L} {when}.", "{theL} had {faced_word} power plays {when} and scored on none of them. {theW} won {score}{ot}."],
	"special_teams.penalty_kill.body": ["{theT} killed all {faced_word} of {theX's} power plays", "{theX} went 0 for {faced} on the power play"],
	"special_teams.power_play_winner.h": ["Power-play goal [lifts|sends] {W} past {L}", "{W} [beat|edge] {L} on power-play goal"],
	"special_teams.power_play_winner.lead": ["{theW} scored the deciding goal on the power play and {beat_L} {when}.", "A power-play goal [made the difference|decided it] as {theW} {beat_L} {when}."],
	"special_teams.power_play_winner.body": ["The deciding goal came on the power play", "{theT} got the winner with the man advantage"],

	"upset.h": [
		"{W} [surprise|upset|stun|knock off] {L}{h_ot}", "{W} [catch|trip up] {L} [napping|off guard]", "{L} [stumble|slip up] against {W}", "{nth_cap}-place {W} [upset|surprise|knock off] {L}",
	],
	"upset.lead": [
		"{theW} came in {nth} in the league and {theL} {nth2}. {theW} won anyway, {score}{ot}, {when}.", "{theW} [surprised|upset|knocked off] {theL} {score}{ot} {when}.",
		"The standings said {theL}. The scoreboard said {theW}, {score}{ot}, {when}.", "{theL} [stumbled|slipped up] {when}, [falling|losing] {score}{ot} to {theW}, who began the day {nth} in the league.",
	],
	"upset.early.h": ["{W} [surprise|upset|stun|knock off] {L}{h_ot}", "{W} [catch|trip up] {L} early in season", "{L} [stumble|slip up] against {W}"],
	"upset.early.lead": ["{theW} [surprised|upset|knocked off] {theL} {score}{ot} {when}.", "{theL} [stumbled|slipped up] {when}, [falling|losing] {score}{ot} to {theW}."],
	"upset.body": ["It went against the standings: {theT} began the day {nth} in the league and {theX} {nth2}", "{theX} came in {nth2} in the league, {theT} {nth}"],
	"upset.early.body": ["On paper {theX} had the stronger roster", "{theT} came in as the underdog"],

	"win_streak.h": ["{T} win {nth_h} straight, [beat|top|edge] {X}", "{T} [stay hot|keep rolling|make it {n_word} in a row], [beat|top] {X}", "Streak at {n_word} as {T} [beat|top|get past] {X}", "No stopping {T}: {n_word} straight after win over {X}"],
	"win_streak.lead": [
		"{theW} won their {nth} [straight|in a row|consecutive game] {when}, [beating|topping|getting past] {theL} {score}{ot}.", "Make it {n_word} [straight|in a row] for {theW}, who {beat_L} {when}.",
		"{theW} {beat_L} {when} for their {nth} [straight win|win in a row].", "The winning streak reached {n_word} {when} as {theW} {beat_L}.",
	],
	"win_streak.body": ["It was the {nth} straight win for {theT}", "{theT} have won {n_word} in a row", "The winning streak is at {n_word} for {theT}", "{Tcity} has not lost in {n_word} games"],
	"streak_snapped.h": ["{T} [end|snap|halt] {n_word}-game skid, [beat|top|edge] {X}", "{T} [stop the slide|get back in the win column] against {X}", "Skid over: {T} [beat|top] {X}"],
	"streak_snapped.lead": [
		"{theW} [ended|snapped|halted] a {n_word}-game losing streak {when}, [beating|topping] {theL} {score}{ot}.", "The losing streak is over at {n_word}. {theW} {beat_L} {when}.",
		"After {n_word} straight losses, {theW} {beat_L} {when}.",
	],
	"streak_snapped.body": ["The win ended a {n_word}-game losing streak for {theT}", "{theT} had lost {n_word} in a row", "It was the first win in {n_plus} games for {theT}"],
	"streak_ended.h": ["{X} [end|snap|halt] {T} streak at {n_word}", "{T} streak ends at {n_word} with loss to {X}", "{X} [cool off|stop] {T}"],
	"streak_ended.lead": [
		"{theL} lost for the first time in {n_plus} games {when}, {score}{ot} to {theW}.", "{theW} ended {theL's} {n_word}-game winning streak {when}, [winning|prevailing] {score}{ot}.",
		"The winning streak stopped at {n_word} for {theL}, who {fell_to_W} {when}.",
	],
	"streak_ended.body": ["The loss ended a {n_word}-game winning streak for {theT}", "{theT} had won {n_word} in a row", "{theT_were} beaten for the first time in {n_plus} games"],
	"losing_streak.h": ["{T} drop {nth_h} straight, [fall|lose] to {X}", "Skid at {n_word} as {T} [fall|lose] to {X}", "No end to {T} slide: {X} win {score}"],
	"losing_streak.lead": [
		"{theL} lost their {nth} [straight|in a row] {when}, [falling|going down] {score}{ot} to {theW}.", "The losing streak is at {n_word}. {theL} {fell_to_W} {when}.",
		"{theW} {beat_L} {when}, [sending {theL} to|handing {theL}] their {nth} straight loss.",
	],
	"losing_streak.body": ["It was the {nth} straight loss for {theT}", "{theT} have lost {n_word} in a row", "The losing streak is at {n_word} for {theT}"],

	"point_streak.body": ["{P} [extended|pushed|ran] his point streak to {n_word} games", "{P} has a point in {n_word} straight games", "{P} has scored or assisted in {n_word} games in a row"],
	"goal_streak.body": ["{P} scored for the {nth} straight game", "{P} has a goal in {n_word} straight games", "{P} [extended|pushed|ran] his goal streak to {n_word} games"],
	"goalie_streak.body": ["{P} won his {nth} straight [start|decision]", "{P} has won {n_word} in a row", "It was the {nth} win in a row for {P}"],
	"point_streak.h": ["{Plast} [extends|pushes] streak to {n_word} as {W} [beat|top] {L}"],
	"goal_streak.h": ["{Plast} scores in {nth_h} straight as {W} [beat|top] {L}"],
	"goalie_streak.h": ["{Plast} wins {nth_h} straight as {W} [beat|top] {L}"],

	"milestone.first_goal.h": ["{Plast} scores first career goal as {W} [beat|top|edge] {L}", "First goal for {Plast} in {W} win over {L}", "{Plast} gets his first; {W} [beat|top] {L}"],
	"milestone.first_goal.lead": ["{P} scored the first goal of his career {when} and {result}.", "{P} will remember this one: his first career goal came {when} as {result}."],
	"milestone.first_goal.body": ["{P} scored the first goal of his career", "The goal was the first of {P's} career", "{P}, playing his {gp_nth} career game, scored his first goal"],
	"milestone.first_point.body": ["{P} [picked up|collected|recorded] the first point of his career", "The assist was {P's} first career point"],
	"milestone.goals.h": ["{Plast} scores {number_nth} career goal as {W} [beat|top|edge] {L}", "Goal No. {number} for {Plast} in {W} win over {L}"],
	"milestone.goals.lead": ["{P} scored the {number_nth} goal of his career {when} and {result}.", "Career goal No. {number} for {P} came {when} as {result}."],
	"milestone.goals.body": ["{P} reached {number} career goals", "{P} scored the {number_nth} goal of his career", "The goal was No. {number} of {P's} career"],
	"milestone.points.h": ["{Plast} reaches {number} career points as {W} [beat|top|edge] {L}", "{number_nth} point for {Plast} in {W} win over {L}"],
	"milestone.points.lead": ["{P} reached {number} career points {when} and {result}.", "{P} [picked up|collected] the {number_nth} point of his career {when} as {result}."],
	"milestone.points.body": ["{P} reached {number} career points", "{P} [picked up|collected] the {number_nth} point of his career", "{P} now has {number} career points"],
	"milestone.games.body": ["{P} played the {number_nth} game of his career", "It was career game No. {number} for {P}", "{P} appeared in his {number_nth} game"],
	"milestone.season_goals.body": ["{P} reached {number} goals for the season", "{P} scored his {number_nth} goal of the season", "{P} became {a_number}-goal scorer this season"],
	"milestone.first_win.h": ["{Plast} earns first career win as {W} [beat|top|edge] {L}", "First win for {Plast}: {W} [beat|top] {L}"],
	"milestone.first_win.lead": ["{P} made {saves} saves for the first win of his career {when} as {theW} {beat_L}.", "{P} earned his first career win {when}, stopping {saves} shots as {theW} {beat_L}."],
	"milestone.first_win.body": ["{P} earned the first win of his career", "The win was the first of {P's} career", "{P} made {saves} saves for his first career win"],
	"milestone.wins.body": ["{P} earned the {number_nth} win of his career", "The win was No. {number} of {P's} career"],
	"milestone.wins.h": ["{Plast} earns {number_nth} career win as {W} [beat|top|edge] {L}"],
	"milestone.wins.lead": ["{P} earned the {number_nth} win of his career {when} as {theW} {beat_L}."],

	"rookie_night.h": ["Rookie {Plast} [leads|sparks|lifts] {T} past {X}", "{T} rookie {Plast} [has|posts] {pts} in win over {X}", "Rookie {Plast} [shines|stands out] as {T} [beat|top] {X}"],
	"rookie_night.lost.h": ["Rookie {Plast} [shines|stands out] in {T} loss to {X}"],
	"rookie_night.lead": ["Rookie {P} had {line} and {theW} {beat_L} {when}.", "{theW} {beat_L} {when} with a rookie [leading the way|out front]: {P} had {line}."],
	"rookie_night.lost.lead": ["Rookie {P} had {line} {when}, but {theL} {fell_to_W}."],
	"rookie_night.body": ["Rookie {P} had {line}", "{P}, a rookie, finished with {line}", "It was a [good|strong] night for rookie {P}, who had {line}"],
	"rookie_night.goalie.h": ["Rookie {Plast} makes {saves} saves as {T} [beat|top|edge] {X}"],
	"rookie_night.goalie.lead": ["Rookie goaltender {P} made {saves} saves and {theW} {beat_L} {when}."],
	"rookie_night.goalie.body": ["Rookie goaltender {P} made {saves} saves", "{P}, a rookie, stopped {saves} shots"],

	"clinch.h": ["{T} [clinch|secure|lock up] playoff [spot|berth]", "{T} are in: playoff [spot|berth] [clinched|secured]", "Playoffs [await|beckon for] {T} after [game|result] against {X}"],
	"clinch.lead": [
		"{theT} [are going to|will play in|are headed to] the playoffs. They [clinched|secured|locked up] a [spot|berth] {when} as {result}.", "{theT} [clinched|secured|locked up] a playoff [spot|berth] {when} as {result}.",
		"The playoff [spot|berth] is [official|certain]. {theT} [clinched|secured] it {when} as {result}.",
	],
	"clinch.body": ["{theT} [clinched|secured|locked up] a playoff [spot|berth]", "The result put {theT} in the playoffs", "{theT_are} now sure of a playoff [spot|berth]"],
	"eliminated.h": ["{T} eliminated from playoff race", "Playoff hopes end for {T}", "{T} [out of|fall out of] playoff race after [game|result] against {X}"],
	"eliminated.lead": [
		"The playoff race is over for {theT}. They were eliminated {when} as {result}.", "{theT} [can no longer reach|will miss] the playoffs. The [end|math] [came|caught up with them] {when} as {result}.",
		"{theT_were} eliminated from the playoff race {when} as {result}.",
	],
	"eliminated.body": ["{theT_were} eliminated from the playoff race", "The result ended {theT's} playoff hopes", "{theT} can no longer reach the playoffs"],
	"race.body": [
		"The result mattered in the playoff race: {theT} [sit|stand] {nth} in the {group}, {gap_text}", "With the playoff line close, the two points were worth having: {theT_are} {nth} in the {group}, {gap_text}",
		"{theT} [sit|stand] {nth} in the {group}, {gap_text}",
	],
	"race.h": ["{W} [gain ground|pick up two points] in playoff race, [beat|top|edge] {L}", "{W} [beat|top|edge] {L} in game with playoff [weight|stakes]"],
	"race.lead": ["{theW} [picked up|took] two points they needed {when}, [beating|topping|getting past] {theL} {score}{ot}.", "With the playoff line close, {theW} {beat_L} {when}."],
	"rivalry.body": [
		"The teams are {division} Division rivals. {h2h_text}", "It was {a_division} game. {h2h_text}", "Both teams play in the {division} Division. {h2h_text}",
	],

	"champion.h": ["{T} win the {title}", "Champions: {T} [beat|finish off|defeat] {X} for the {title}", "The {title} belongs to {T}", "{T} [finish|close out] {X}, [claim|capture|take] the {title}"],
	"champion.lead": [
		"{theT} are champions. They {beat_L} {when} to [win|take|capture] the {title}, {series_score} in the final.", "{theT} won the {title} {when}, [finishing off|closing out] {theX} with {a_win} in {game_n}.",
		"The {title} belongs to {theT}, who {beat_L} {when} to [win|take] the final {series_score}.",
	],
	"champion.body": ["{theT} won the final {series_score}", "The {title} is {theT's}, {series_score} in the final"],
	"series_won.h": ["{T} [eliminate|finish off|oust] {X}, [advance|move on]", "{T} [close out|put away] {X} in {game_n}", "{T} [advance|move on] with {score} win over {X}", "{T} take series {series_score}"],
	"series_won.sweep.h": ["{T} [sweep|complete sweep of] {X}", "Sweep: {T} [finish off|eliminate] {X}"],
	"series_won.lead": [
		"{theT} [are moving on|are through]. They {beat_L} {when} to [win|take] the {round_l} series {series_score}.", "{theT} [eliminated|finished off|ousted] {theX} {when}, winning {game_n} {score}{ot} to take the series {series_score}.",
		"{theT} [closed out|put away] {theX} {when} with {a_win} in {game_n} of the {round_l}.",
	],
	"series_won.sweep.lead": ["{theT} [completed|finished] a sweep of {theX} {when}, winning {game_n} {score}{ot}.", "{theT} needed the minimum. They {beat_L} {when} to sweep the {round_l} series."],
	"series_won.body": ["{theT} won the series {series_score}", "The series ended {series_score} for {theT}", "{theT} [advance|move on] after taking the series {series_score}"],
	"series_state.opener.h": ["{W} take {game_n} from {L}{h_ot}", "{W} [strike first|draw first blood] against {L}", "{W} open {round_l} with {score} win over {L}"],
	"series_state.lead.h": ["{W} [take|grab|claim] {series_score} series lead over {L}", "{W} win {game_n}, lead {L} {series_score}", "{W} [beat|top|edge] {L}{h_ot} to go up {series_score}"],
	"series_state.tied.h": ["{W} [even|tie|square] series with {L}", "{W} win {game_n} to [even|tie|square] series at {wins_word}", "Series tied: {W} [beat|top|edge] {L}{h_ot}"],
	"series_state.brink.h": ["{W} one win [away|from advancing] after {game_n} victory", "{W} [push|put] {L} to the brink", "{W} [beat|top|edge] {L}{h_ot}, lead series {series_score}"],
	"series_state.alive.h": ["{W} stay alive, [beat|top|edge] {L}{h_ot}", "{W} [force|earn] {next_game_n} with win over {L}", "Not done yet: {W} [beat|top|edge] {L} in {game_n}"],
	"series_state.closer.h": ["{W} [get on the board|answer back] in series with {L}", "{W} win {game_n}, cut {L} series lead to {series_score_l}"],
	"series_state.lead": [
		"{theW} {beat_L} {when} in {game_n} of the {round_l} and {series_clause}.", "{theW} [beat|topped|got past] {theL} {score}{ot} in {game_n} {when} and {series_clause}.",
		"{game_n_cap} went to {theW}, who {beat_L} {when} and {series_clause}.",
	],
	"series_state.body": ["{theT} {series_clause}", "With the win, {theT} {series_clause}", "{game_n_cap} of the {round_l} left the series at {series_score} for {theLead}"],

	"injury.body": [
		"{P} left the game with {an_injury} and is expected to miss {absence}", "{theT} lost {P} to {an_injury}; he is expected to be out {absence}", "{P} was hurt ({injury}) and is expected to miss {absence}",
	],
	"injury.h": ["{W} [beat|top|edge] {L}{h_ot} but lose {Plast} to injury", "{Plast} hurt as {W} [beat|top|edge] {L}{h_ot}"],
	"return.body": ["{P} [returned|was back in the lineup] after missing {absence_past}", "{P} played for the first time in {absence_past}", "It was the first game back for {P}, who [missed|had been out] {absence_past}"],
	"opener.h": ["{W} open season with {score} win over {L}", "{W} [beat|top|edge] {L}{h_ot} in season opener", "Opening night goes to {W}"],
	"opener.lead": [
		"{theW} opened the season {when} by [beating|topping|getting past] {theL} {score}{ot}.", "The season [began|started] {when} with {a_win} for {theW} over {theL}.",
		"Opening night [went to|belonged to] {theW}, who {beat_L} {when}.",
	],
	"opener.body": ["It was the season opener for {theT}", "The game was the first of the season for {theT}", "{theT} began [their|the] {games}-game schedule"],
	"finale.body": ["It was the last game of the regular season for {theT}", "The game closed the regular season for {theT}", "{theT} finished the regular season {record}"],
	"tie.h": ["{H} and {A} [tie|draw|finish level] {tie_score}", "{H}, {A} [settle for|share] a point each", "No winner as {H}, {A} [tie|draw] {tie_score}"],
	"tie.lead": [
		"{theH} and {theA} [played to|settled for|finished in] a {tie_score} tie {when}.", "Nobody won {when}. {theH} and {theA} [tied|drew] {tie_score}.",
		"{theH} and {theA} each took a point from a {tie_score} tie {when}.",
	],
	"result.h": [
		"{W} [beat|top|get past|down|defeat] {L} {score}{h_ot}", "{W} [take|win] {score} decision over {L}", "{W} [handle|turn back|hold off] {L}{h_ot}", "{Slast} [leads|paces|sparks] {W} past {L}",
		"{W} too much for {L} {when_h}", "{L} [fall|lose] {score} to {W}",
	],
	"result.lead": [
		"{theW} {beat_L} {when}.", "{theL} {fell_to_W} {when}.", "{theW} [came away with|skated off with|picked up] {a_win_over_L} {when}.", "{S} scored the deciding goal and {theW} {beat_L} {when}.",
		"{theW} [earned|took] two points {when}, [beating|topping|getting past] {theL} {score}{ot}.",
	],

	# --- The line under the headline. ---
	"deck.scorer": ["{Slast} scores {goals_word}", "{goals_cap} goals for {Slast}", "{Slast} [has|collects] {points_word} points"],
	"deck.goalie": ["{Glast} stops {saves}", "{Glast} makes {saves} saves", "{saves} saves for {Glast}"],
	"deck.record": ["{Mcity} [now|moves to|stands] {record}", "{Mcity} is {record}", "{M} [improve|move] to {record}"],
	"deck.record.loss": ["{Mcity} [now|falls to|stands] {record}", "{Mcity} is {record}", "{M} [slip|fall] to {record}"],
	"deck.next": ["{N} [next|up next] on {day_next}", "{day_next}: {N}"],
	"deck.series": ["{Lead} lead series {series_score}", "Series [stands|sits] at {series_score}"],
	"deck.series.tied": ["Series tied at {wins_word}", "Series [level|even] at {wins_word} apiece"],

	# --- The weekly edition. ---
	"week.champion.h": ["{T} are champions", "{T} win the {title}", "The {title} goes to {T}"],
	"week.champion.lead": [
		"The season ended with {theT} on top. They beat {theX} {series_score} in the final to win the {title}.", "{theT} are champions. The final went {series_score} against {theX}, and the {title} is theirs.",
	],
	"week.series.h": ["{Lead} lead {Trail} {series_score} in {round_l}", "{round} [takes shape|rolls on]: {Lead} up {series_score}", "{Lead} [hold|own] {series_score} edge on {Trail}"],
	"week.series.tied.h": ["{Lead} and {Trail} [level|even] at {wins_word} in {round_l}", "{round}: nothing between {Lead} and {Trail}"],
	"week.series.lead": [
		"The {round_l} is the story this week. {theLead} lead {theTrail} {series_score} in a best-of-{best_of} series.", "{theLead} [hold|carry] a {series_score} lead over {theTrail} in the {round_l}.",
	],
	"week.series.tied.lead": ["{theLead} and {theTrail} are level at {wins_word} games apiece in the {round_l}.", "Nothing separates {theLead} and {theTrail} in the {round_l}: {wins_word} wins each."],
	"week.series.need": ["It takes {need_word} wins to take the series.", "The first side to {need_word} wins [goes through|takes it]."],
	"week.series.over": ["{theTrail} are out.", "That is the end of the road for {theTrail}."],
	"week.clinch.h": ["Playoff picture [sharpens|takes shape|comes into focus]", "{In} [clinch|punch ticket|book place]; race [narrows|tightens]", "Who's in, who's out: the race in week {week}"],
	"week.clinch.h.out": ["Playoff picture [sharpens|takes shape|comes into focus]", "Race [narrows|thins]: {Out} eliminated", "Who's in, who's out: the race in week {week}"],
	"week.clinch.lead": [
		"The playoff field [is filling in|took shape this week]. {in_text}", "{in_text} The playoff race [narrowed|tightened] in week {week}.",
	],
	"week.team_streak.h": ["{T} make it {n_word} [straight|in a row]", "Nobody can [stop|slow] {T}: {n_word} [straight|in a row]", "{T} [stay|remain] the hottest team in the league", "{n_cap} [straight|and counting] for {T}"],
	"week.team_streak.lead": [
		"{theT} have won {n_word} in a row, the longest [run|streak] in the league right now.", "The hottest team in the league is {theT}, [winners of|unbeaten in] {n_word} straight.",
		"{Tcity} has not lost in {n_word} games, and nobody else in the league can say that.",
	],
	"week.player_week.h": ["{Plast} [owns|runs|takes over] the week", "Week {week} belongs to {Plast}", "{Plast} [piles up|puts up] {pts} in [big|standout] week", "{T} [ride|lean on] {Plast} through week {week}"],
	"week.player_week.goalie.h": ["{Plast} [owns|shuts down] the week", "Week {week} belongs to {Plast}", "{Plast} wins {w_word}, [leads|backstops] {T}"],
	"week.player_week.lead": [
		"{P} of {theT} had {line} this week, the best seven days of any [player|skater] in the league.", "Nobody had a better week than {P}. The {Tcity} {position} put up {line}.",
		"{P} is our player of the week after [putting up|collecting|piling up] {line} for {theT}.",
	],
	"week.player_week.goalie.lead": [
		"{P} of {theT} won {w_word} [starts|games] and stopped {sv} of {shots} shots, the best week of any [player|goaltender] in the league.", "Nobody had a better week than {P}. The {Tcity} goaltender went {w}-for-{gp} and stopped {sv} of {shots} shots.",
		"{P} is our player of the week after winning {w_word} [starts|games] for {theT} with {article_rate} {rate} save percentage.",
	],
	"week.player_week.body": ["Player of the week: {P} of {theT}, with {line}", "{P} of {theT} is our player of the week after [putting up|collecting] {line}"],
	"week.player_week.goalie.body": ["Player of the week: {P} of {theT}, who won {w_word} [starts|games] and stopped {sv} of {shots} shots", "{P} of {theT} is our player of the week: {w_word} wins, {sv} saves on {shots} shots"],
	"week.team_week.h": ["{T} [go|finish] {wl} in [perfect|spotless] week", "Perfect week for {T}", "{T} [sweep|run] the week"],
	"week.team_week.lead": ["{theT} [went|finished] {wl} this week and outscored opponents {gf}-{ga}.", "No team had a better week than {theT}: {wl}, with {gf} goals for and {ga} against."],
	"week.team_week.body": ["{theT} had the best week in the league at {wl}, outscoring opponents {gf}-{ga}", "The best week belonged to {theT}: {wl}, {gf} goals for and {ga} against"],
	"week.new_leader.h": ["{T} [take over|move into|climb to] first place", "New leader: {T} [on top|in front]", "{T} [take|grab] top spot in the league"],
	"week.new_leader.lead": ["{theT} are the new league leaders. They [climbed|moved up] from {was_nth} to first this week and have {points} points.", "First place changed hands this week. {theT} moved up from {was_nth} and now lead the league with {points} points."],
	"week.slump.h": ["{T} [slide|skid] reaches {n_word}", "No end in sight for {T}: {n_word} straight losses", "{T} [searching|looking] for answers after {n_word} losses"],
	"week.slump.lead": ["{theT} have lost {n_word} in a row, the longest [slide|skid] in the league.", "The [slide|skid] is at {n_word} for {theT}, and no team in the league has gone longer without a win."],
	"week.slump.body": ["At the other end, {theT} have lost {n_word} in a row", "{theT} have dropped {n_word} straight"],
	"week.team_streak.body": ["{theT} have won {n_word} in a row", "The longest winning streak belongs to {theT}, at {n_word}"],
	"week.roundup.h": ["Week {week} in the {league}", "Around the league: week {week}", "{games} games, seven days: the week in review"],
	"week.roundup.lead": ["Week {week} of the {season} season is [in the books|done]: {games} games from {from_date} to {to_date}.", "The league played {games} games between {from_date} and {to_date}. Here is what [mattered|stood out]."],
	"week.top": [
		"{theT} lead the league with {points} points", "At the top of the table, {theT} have {points} points", "{theT} [sit|stand] first with {points} points",
	],
	"week.up": ["{theT} [climbed|moved up|jumped] from {from_nth} to {to_nth}", "{theT} rose from {from_nth} to {to_nth}"],
	"week.down": ["{theT} [fell|slid|dropped] from {from_nth} to {to_nth}", "{theT} went from {from_nth} to {to_nth}"],
	"week.own.good": ["{theT} went {wl} this week and [sit|stand] {nth} in the league at {record}", "A {wl} week left {theT} {nth} in the league at {record}"],
	"week.own.bad": ["{theT} went {wl} this week and [sit|stand] {nth} in the league at {record}", "It was a {wl} week for {theT}, who are {nth} in the league at {record}"],
	"week.own.none": ["{theT} did not play this week and [sit|stand] {nth} in the league at {record}"],
	"week.own.playoff": ["{theT} went {wl} in the playoffs this week", "In the playoffs, {theT} went {wl} this week"],
	"week.own.next": ["Next for {Tcity}: {list}", "Coming up for {theT}: {list}", "The week ahead for {theT}: {list}"],
	"week.few": ["The league played {games} games in the week", "There were {games} games in the week"],
	"week.long": ["Overtime or a shootout decided {n} of the week's {games} games", "Of the week's {games} games, {n} went past regulation"],
	"week.shutouts": ["There were {n_word} shutouts", "Goaltenders posted {n_word} shutouts"],
}
