class_name PhrasebookThree
extends RefCounted
## The third book: a game told in phases, what caused what, ways to end an article, more things to say after a
## game, and the column's other formats. Same marks as the other books: {slot}, [one|or the other], and a prefix
## for a phrasing only one voice uses ("w:", "h:", "n:") or only one manner of coach ("1:" short, "2:" warm,
## "3:" exact).

const PHRASES := {
	# --- The game in phases. ---
	"ph.open.run2": [
		"{theS} were up {sc} before {theX} had a goal: {P1} scored {at1}, {P2} {at2}", "{P1} {at1} and {P2} {at2} gave {theS} a {sc} start",
		"{theS} had the first two goals, from {P1} {at1} and {P2} {at2}", "h:{theS} came out flying: {P1} {at1}, {P2} {at2}, and it was {sc} before {theX} knew what building they were in",
	],
	"ph.open.run": [
		"{theS} scored the first {n_word} goals of the game: {P1} started it {at1}, and it was {sc} when {P2} scored {at2}",
		"It was {sc} before {theX} got on the board: {P1} opened the scoring {at1}, and {P2} had the last of the {n_word} {at2}",
		"{theS} did their damage first: {n_word} goals without an answer, from {P1} {at1} to {P2} {at2}",
	],
	"ph.open.only": [
		"The scoring was all {theS}: {n_word} goals, from {P1} {at1} to {P2} {at2}", "{P1} opened the scoring {at1}, and {theS} never gave one back; {P2} had the last of the {n_word}, {at2}",
		"{theS} had all {n_word} goals of the night, the first from {P1} {at1} and the last from {P2} {at2}",
	],
	"ph.turn": [
		"The game turned when {theS} scored {n_word} in a row{span}, the last of them by {P2} {at2}, to lead {sc}",
		"Down {sc0}, {theS} scored the next {n_word}{span} and led {sc} once {P2} had scored {at2}",
		"{theS} trailed {sc0}, scored {n_word} straight{span} and led {sc}; {P2} had the last of them, {at2}",
		"{theS} answered with {n_word} straight goals{span} and went from behind to a {sc} lead, the last of them by {P2} {at2}",
		"What followed decided the night: {n_word} unanswered goals for {theS}{span}, capped by {P2} {at2} for a {sc} lead",
		"h:And then {theS} woke up: {n_word} goals in a row{span}, the last by {P2} {at2}, and suddenly it was {sc} the other way",
	],
	"ph.level": [
		"{theS} came back with {n_word} straight{span}, and {P2} tied it {sc} {at2}", "Down {sc0}, {theS} got all of it back{span}: {n_word} goals, the last by {P2} {at2}", "Back came {theS}: {n_word} goals in a row{span}, the equalizer by {P2} {at2}",
		"{theS} erased it with {n_word} unanswered goals{span}; {P2} made it {sc} {at2}",
	],
	"ph.cut": [
		"{theS} got {n_word} back{span} to make it {sc}", "{n_cap} straight goals by {theS}{span} cut it to {sc}",
		"{theS} answered with {n_word} in a row{span}, {P2} making it {sc} {at2}",
	],
	"ph.extend": [
		"{theS} pulled away with the next {n_word}{span}; {P2} made it {sc} {at2}", "From {sc0}, {theS} scored {n_word} more without an answer{span}, and it was {sc}", "The next {n_word} goals all went to {theS}{span}, and the lead grew to {sc}",
		"{theS} kept adding: {n_word} more{span}, the last by {P2} {at2}, for {sc}", "n:{theS} then scored {n_word} unanswered{span}, which moved the score to {sc} and the game out of reach",
	],
	"ph.ahead": [
		"{theS} broke the tie and kept going: {n_word} goals{span}, the first by {P1} {at1}, for a {sc} lead", "From {sc0}, {theS} scored {n_word} straight{span}, {P1} getting the go-ahead goal {at1}",
		"The tie did not last: {P1} put {theS} ahead {at1}, and {less_word} more followed{span} for {sc}",
		"{P1} broke the tie {at1}, and {theS} kept coming, {n_word} goals in all{span} for {sc}",
	],
	"ph.trade": [
		"The teams traded goals from there, {n_word} of them, and {state}", "Neither side could string two together for a while: the next {n_word} goals alternated, and {state}",
		"Every goal in the next stretch got an answer; after {n_word} of them {state}", "It went back and forth after that, {n_word} goals that answered each other, and {state}",
	],
	"ph.stretch": [
		"The next {n_word} goals went {a_word} to {theS} and {b_word} to {theX}, and {state}", "Over the next {n_word} goals {theS} had the better of it, {a_word} to {b_word}, and {state}",
		"{theS} won the next stretch {a_word} goals to {b_word}; {state}",
	],
	"ph.stretch.even": ["The next {n_word} goals were split evenly, and {state}", "The teams shared the next {n_word} goals; {state}", "Nothing separated them over the next {n_word} goals, and {state}"],
	"ph.state.lead": ["{theL} led {sc}", "{theL} were up {sc}", "it was {sc} for {theL}"],
	"ph.state.tie": ["it was tied {sc}", "the score was {sc}", "it stood {sc}"],
	"ph.decider": ["The one that stood up came from {D} {atD}", "{D} got the winner {atD}", "The goal that decided it was by {D}, {atD}", "{D} scored the one that mattered, {atD}"],
	"ph.decider.former": [
		"The winner came from a man {theR} used to employ: {D}, {atD}", "{D}, who used to play for {theR}, got the winner {atD}",
		"Of all people it was {D}, once of {theR}, who scored the one that stood up, {atD}",
	],
	"ph.seal.one": ["{P} added an empty-net goal {at}", "{P} finished it into an empty net {at}", "An empty-net goal by {P} {at} closed the scoring"],
	"ph.seal.two": ["Two empty-net goals, by {P} and {P2}, made the final score", "{P} and {P2} scored into an empty net to finish it"],
	"ph.same": ["{P1} scored twice, {at1} and {at2}, and {state}", "{P1} scored {at1} and again {at2}, and {state}", "{P1} supplied both, scoring {at1} and again {at2}; {state}"],
	"ph.single.cut": ["{theS} got one back {at}", "{theS} cut it to {sc} {at}", "A goal {at} brought {theS} within {gap_word}", "{theS} answered {at} to make it {sc}"],
	"ph.single.extend": ["{theS} added another {at}", "{theS} made it {sc} {at}", "The lead grew to {sc} {at}", "One more for {theS} {at} made it {sc}"],
	"ph.single.level": ["{theS} tied it {at}", "{theS} pulled even {at}", "It was {sc} {at}, when {theS} answered", "{theS} drew level {at}"],
	"ph.single.ahead": ["{theS} went ahead {sc} {at}", "{theS} took the lead {at}", "A goal {at} put {theS} in front {sc}", "{theS} broke the tie {at}"],
	"ph.single.open": ["{theS} scored first, {at}", "{theS} had the first goal {at}"],
	"ph.trade.open": ["The first {n_word} goals alternated, and {state}", "Neither side led for long early: the first {n_word} goals answered each other, and {state}", "The teams traded the first {n_word} goals, and {state}"],
	"ph.stretch.open": ["{theS} had {a_word} of the first {n_word} goals, and {state}", "Of the first {n_word} goals, {a_word} were by {theS}; {state}"],
	"ph.stretch.even.open": ["The first {n_word} goals were split evenly, and {state}", "The teams shared the first {n_word} goals; {state}"],
	"ph.pp.all": [", both on the power play", ", both with the man advantage", ", and the power play supplied both"],
	"ph.pp": [", {k_word} of them on the power play", ", {k_word} of those with the man advantage", ", and the power play supplied {k_word} of them"],
	"ph.dry.held": ["Nobody scored in the {period}, and the lead held", "The {period} had no goals in it, which suited {theW}", "{theW} gave up nothing in the {period}", "The {period} was scoreless, and that was the game"],
	"ph.star": ["{Pstar} had {k_word} of them", "{k_cap} of those were by {Pstar}", "{Pstar} scored {k_word} of the {n_word}"],

	# --- Because. Each is printed only when its rule in GameStory.links holds. ---
	"link.stolen": [
		"{theW} were outshot {shots} and won anyway, because {G} stopped {saves} of them", "The shots said {theL}, {shots}. {G} said otherwise, with {saves} saves",
		"How do you lose a game you lead {shots} in shots? You run into {G}, who made {saves} saves", "{theL} had the puck and the chances, {shots} in shots. {theW} had {G}, and his {saves} saves were the difference",
		"{G} was the reason: {saves} saves on a night {theW} were outshot {shots}", "Outshot {shots}, {theW} needed {G} to be the best player on the ice, and with {saves} saves he was",
	],
	"link.power": [
		"The difference was the power play, where {theW} went {ppg} for {pp}", "Take away the power play and it is a different game: {theW} went {ppg} for {pp} with the man advantage",
		"{theW} won it on special teams, going {ppg} for {pp} on the power play", "At even strength there was nothing in it; {theW} went {ppg} for {pp} on the power play, and that was the margin",
		"{theL} could not stay with the {theW_bare} power play, which went {ppg} for {pp}",
	],
	"link.discipline": [
		"{theT} beat themselves: {pim} minutes in penalties, and {theX} scored {times} with the man advantage", "Too many penalties, {pim} minutes' worth, and {theT} paid for them when {theX} scored {times} on the power play",
		"{theT} spent too much of the night short-handed, {pim} minutes' worth, and {theX} made them pay {times}",
	],
	"link.mismatch": [
		"It went the way the season's numbers said it would: {theT} rank {pp_nth} in the league on the power play, {theX} rank {pk_nth} at killing penalties, and the power play scored {times}",
		"A power play that ranks {pp_nth} met a penalty kill that ranks {pk_nth}. {theT} scored {times} with the man advantage",
	],
	"link.tired": [
		"{theT} were playing for the second night running, {theX} were rested, and it showed late: {theX} scored {late_word} in the final period",
		"Legs were the story of the final period: {theT} had played the night before, {theX} had not, and {theX} scored {late_word} goals in it",
	],
	"link.trip": ["It was the {games_nth} straight road game for {theT}, and it looked like it", "{theT} have now played {games_word} in a row away from home, and the trip is wearing on them"],
	"link.pulled": ["{G} was pulled after allowing {allowed_word} goals in {minutes} minutes", "The night ended early for {G}, who gave up {allowed_word} goals in {minutes} minutes before the change was made"],
	"link.blocks": ["{theW} protected the lead the hard way, blocking {blocks} shots", "With a lead to protect, {theW} got in front of {blocks} shots", "The lead held because {theW} kept getting in the way: {blocks} blocked shots", "{theL} kept shooting and {theW} kept blocking, {blocks} times in all"],
	"link.missing": [
		"{theT} are without {name}, their leading scorer, hurt on {date}, and they managed {goals_text}", "Life without {name} is hard on {theT}. Their leading scorer has been out since {date}, and this time they managed {goals_text}",
	],
	"link.flattered": [
		"The score flatters {theW}: it was a one-goal game until the net was empty", "It was closer than {score}: {theW} led by one until the other net was empty",
		"Do not be fooled by {score}; {theL} were a goal behind when they pulled their goalie", "The {score} final hides how close it was, a one-goal game until {theL} emptied their net",
	],

	# --- Ways out of an article. ---
	"close.stakes.home": ["Next: {theN} ({record}), at home {date}", "{theN}, who are {record}, come in {date}", "{theN} ({record}) visit {date}", "h:{theN} are next, {date}, in our building. They are {record}"],
	"close.stakes.away": [
		"Next: {theN} ({record}), {date} in {Ncity}", "{date} it is on to {Ncity}, where {theN} are waiting at {record}", "A trip to {Ncity} is next, {date}; {theN} are {record}",
		"n:Next opponent: {theN}, {record}, {date} in {Ncity}",
	],
	"close.streak.w": [
		"A {n_word}-game winning streak goes on the line {date} against {theN}", "The streak, now {n_word}, gets its next test {date}: {theN}",
		"{theT} have won {n_word} straight. {theN} are next, {date}",
	],
	"close.streak.l": [
		"{theT} have lost {n_word} straight and get {theN} {date}", "The next chance to stop the slide at {n_word}: {date}, against {theN}",
		"That is {n_word} losses in a row. {theN} are next, {date}",
	],
	"close.reach": [
		"{P} needs {need_word} more for {mark} goals; his next chance is {date}", "Watch {P} {date}: he is {need_word} short of {mark} goals",
		"One number to carry into the next game, {date}: {P} is {need_word} away from {mark} goals",
	],

	# --- More to say after a game: what the coach reacts to, and how this coach talks. ---
	"quote.re.power.for": [
		"The power play won us that one. [Simple as that|No other way to say it]", "When that unit moves the puck like that, [we are hard to play against|it changes the game]",
		"1:Power play. That was the game", "2:I was happy for that group. They have worked at it", "3:The puck moved before their box was set. That is all a power play is",
	],
	"quote.re.power.against": [
		"You cannot [give that team|hand anybody] that many looks with the extra man", "We lost it on the kill. [The rest was fine|At even strength, I liked us]",
		"1:Stay out of the box. That is all", "2:The guys killing penalties are worn out, and that is on the rest of us", "3:Our kill gave up the middle of the ice. That is a structure problem, not an effort problem",
	],
	"quote.re.stolen.for": [
		"Our goalie was the best player on the ice, [and it was not close|by a distance]", "We owe him one. [Maybe more than one|We know it]",
		"1:Goalie stole it. Say thank you and move on", "2:He gave everybody on that bench a chance to breathe", "3:We gave up far too much, and he erased it. I would rather not need that again",
	],
	"quote.re.stolen.against": [
		"We did [everything|a lot] right except beat their goalie", "Some nights the other guy is just better than your chances",
		"1:Ran into a hot goalie. It happens", "2:If we play like that most nights, I will take my chances", "3:I liked the looks we got. Traffic in front of him, not so much",
	],
	"quote.re.discipline": [
		"We took ourselves out of it. [You cannot play the game from the box|That is on us]", "Too many penalties, and [most of them lazy|a few of them needless]",
		"1:Penalties. Enough said", "2:We care, sometimes too much. We have to be smarter", "3:Count the minutes we spent short-handed. You cannot build a game from there",
	],
	"quote.re.tired": [
		"No excuses, but [the schedule is the schedule|you could see the legs go]", "We ran out of gas in the last one. [They did not|It showed]",
		"1:Tired is not an excuse", "2:They emptied the tank on back-to-back nights. I cannot ask for more than that", "3:Second night in a row. I should have managed the minutes better, and that is on me",
	],
	"quote.re.blocks": [
		"That is [what winning looks like|commitment], guys laying out for each other", "Those blocks do not make the highlights. [They win games|They made the difference]",
		"1:They paid the price. Good", "2:I counted the ice bags after. Proud of them", "3:We kept them to the outside and took away the lanes. The blocks follow from that",
	],
	"quote.re.pulled": [
		"It was not about him. [I wanted to change the feeling on the bench|We hung him out to dry]", "I made the change to [wake us up|stop the bleeding], not to blame anybody",
		"1:Changed goalies. Did not change much", "2:He will be back in there. That was on the group in front of him", "3:I did not like what we were giving up in front of him. No goalie stops those for long",
	],
	"quote.re.missing": [
		"We are missing a big piece, [and it shows|but nobody is going to feel sorry for us]", "Somebody else has to [score|step up] until he is back",
		"1:He is out. We still have to score", "2:The guys are trying to do his job and their own. I love the effort", "3:Without him our entries die at the blue line. We are working on other ways in",
	],
	"quote.win.close": ["1:A win is a win", "2:I thought the room stayed together when it got tight", "3:One-goal games are decided by details, and we had more of them right"],
	"quote.win.clear": ["1:Good night. On to the next", "2:Everybody chipped in, and that is the best kind of win", "3:We won the middle of the ice, and the score followed"],
	"quote.win.big": ["1:Enjoy it tonight. It does not carry over", "2:The guys earned a fun one", "3:Nights like that come from doing the same boring things from start to finish"],
	"quote.win.back": ["1:Bad start. Good finish", "2:Nobody on that bench quit, and I never thought they would", "3:We stopped forcing passes through the middle, and the game came back to us"],
	"quote.loss.close": ["1:Close does not count", "2:I told them to keep their heads up. That was a good game", "3:One bounce, one missed assignment. That is the margin"],
	"quote.loss.clear": ["1:Not good enough", "2:We will be better. I believe in this group", "3:We lost too many races to loose pucks. That is fixable"],
	"quote.loss.big": ["1:Burn the tape", "2:It is one game. It only counts once", "3:Everything broke down at once, which at least makes it easy to find"],
	"quote.loss.blown": ["1:We stopped playing", "2:That one hurts, and it should", "3:We sat back with the lead instead of holding the puck. You saw what happens"],
	"quote.ot.win": ["1:Took long enough", "2:What a way to finish it", "3:Extra time is a coin flip you can tilt a little. We tilted it"],
	"quote.ot.loss": ["1:Not the ending we wanted", "2:That one could have gone either way, and they know it", "3:We did enough to get that far and not enough to finish it. That is accurate"],
	"quote.goalie": [
		"1:I stopped the puck. That is the job", "1:Nothing special. I saw them, I stopped them",
		"2:That is a team shutting the door, not a goalie. Ask the guys who blocked shots", "2:I will take the credit when I start clearing my own rebounds. Tonight they did it for me",
		"3:I felt big in there tonight, and I think it showed", "3:Nights like that are why you play goal. I enjoyed every minute",
	],
	"quote.scorer": [
		"1:They went in. Next game", "1:I shot it. It went in",
		"2:Put my linemates in the paper, not me. I only finished it", "2:It is a good night because we won. The rest is extra",
		"3:I wanted the puck all night, and I am not going to pretend otherwise", "3:When it is going like that you want every shift to be yours",
	],
	"quote.tail": [
		"1:That is it", "1:Next question", "1:Nothing more to it", "1:That is all I have", "1:Moving on",
		"2:I love this group", "2:Credit to the room", "2:They care about each other in there", "2:I am proud of them either way", "2:That room is a good place to be",
		"3:We will look at the video", "3:The details will be on the tape", "3:It comes down to habits", "3:We will go through it shift by shift", "3:The process matters more than the score",
	],
	"said.coach": ["1:{Clast} does not say much, and did not: \"{q}.\"", "3:{C}, the {M} coach, had it worked out: \"{q}.\""],
	"said.coach.tail": ["\"{q},\" coach {C} said. \"{tail}.\"", "\"{q},\" said {C}, the {M} coach. \"{tail}.\"", "Coach {C}: \"{q}. {tail}.\""],
	"close.stand": ["{theT} are {record}{place}", "That leaves {theT} at {record}{place}", "The record is {record}{place}"],
	"close.stand.place": [", {nth} in the league", ", good for {nth} in the league", ", which is {nth} in the league"],
	"ctx.past.player": [
		"{Plast} keeps turning up at the top of this page: on {p_date} it was the {p_score} {p_result} {theP}.", "This page last led with {Plast} on {p_date}, after the {p_score} {p_result} {theP}.",
		"If the name {Plast} sounds familiar, it should: the {p_score} {p_result} {theP} on {p_date} was his as well.", "n:{Plast} has now led this page twice since {p_date}, when it was the {p_score} {p_result} {theP}.",
	],
	"ctx.past.again": [
		"This page has now reported {again_nth_word} {again_what}s since {again_date}.", "Another {again_what} for this page: the {again_nth} since {again_date}.",
		"Readers have now had {again_nth_word} {again_what}s to read about since {again_date}.",
	],

	# --- The column's other weeks. ---
	"col.team.h": ["A closer look at {theM}", "Under the hood: {theM} after week {week}", "One team, properly: {theM}"],
	"col.team.open": [
		"No rankings this week. One team, looked at properly: {theM}, {record}, {nth} in the league.", "This week the column stays home. {theM_cap} are {record} and {nth} in the league. Here is what is under that.",
	],
	"col.team.goals": ["They are {gf_nth} in goals scored and {ga_nth} in goals allowed, {diff_text}.", "Start with the goals: {gf_nth} in the league for, {ga_nth} against, {diff_text}."],
	"col.team.split": ["At home they are {home}; on the road, {road}.", "The split: {home} at home, {road} away."],
	"col.team.form": ["The last 10 games brought {w10_word} wins.", "Lately: {w10_word} wins in 10."],
	"col.team.scorer": ["{P} leads the club with {pts} points.", "The scoring starts with {P}, who has {pts} points."],
	"col.team.verdict.better": [
		"My read: better than the record. The goal difference says so, and it usually wins that argument in the end.", "My read: there is more here than {nth} place. Teams that outscore people climb.",
	],
	"col.team.verdict.worse": [
		"My read: the record flatters them. You cannot be outscored over a season and stay up there.", "My read: I would not trust {nth} place. They have been outscored, and that catches up with a team.",
	],
	"col.team.verdict.fair": ["My read: they are what the table says they are.", "My read: no mystery here. The record is honest."],
	"col.awards.h": ["Award watch: my ballot after week {week}", "If the votes were due today", "The ballot, as it stands"],
	"col.awards.open": ["Nobody asked for my ballot. Here it is anyway.", "Ballots are not due for a while. Mine is filled in, in pencil."],
	"col.awards.mvp": [
		"Most valuable: {P} ({T}), with {pts} points. {P2} ({T2}) has {pts2} and {P3} ({T3}) has {pts3}.", "For the big one I have {P} ({T}), whose {pts} points lead {P2} ({pts2}) and {P3} ({pts3}).",
	],
	"col.awards.goalie": ["In goal: {G} ({T}) has {wins} wins, the most in the league, and gets my vote.", "Best goalie: {G} ({T}), whose {wins} wins are the most anyone has."],
	"col.awards.rookie": ["Among rookies, {R} ({T}) leads with {pts} points, and he has my vote.", "Top rookie: {R} ({T}), with {pts} points; nobody in his class has more."],
	"col.mail.h": ["You asked, the numbers answer", "Questions from the mailbag", "Mailbag: straight answers"],
	"col.mail.open": ["The questions are the ones I hear most. The answers are the ones the numbers give.", "The questions that keep coming, and what the numbers say to each."],
	"col.mail.over.yes": ["Are {T} for real? They are {nth} with a roster that rates {roster_nth}, and the goal difference is plus-{diff}. Real enough.", "Should we believe in {T}? {nth_cap} in the table, {roster_nth} on paper, plus-{diff} in goals. I do."],
	"col.mail.over.no": ["Are {T} for real? They are {nth} with a roster that rates {roster_nth}, but they have been outscored by {minus}. I am not sold.", "Should we believe in {T}? {nth_cap} in the table on a roster that rates {roster_nth}, and minus-{minus} in goals. Not yet."],
	"col.mail.under.fixed": ["What is wrong with {T}? They rate {roster_nth} on paper and sit {nth}. {w10_cap} wins in the last 10 says it may be turning.", "Is it too late for {T}? {roster_nth_cap} on paper, {nth} in the table, but {w10_word} wins in their last 10. Not too late."],
	"col.mail.under.not": ["What is wrong with {T}? They rate {roster_nth} on paper and sit {nth}, and {w10_word} wins in the last 10 says it is not fixed.", "Is it too late for {T}? {roster_nth_cap} on paper, {nth} in the table, {w10_word} wins in 10. It is getting late."],
	"col.mail.race": ["Who wins the scoring title? {P}, unless something changes: {pts} points, {gap_word} clear.", "Is the scoring race over? Not over, but {P} has {pts} points and a lead of {gap_word}."],
	"col.mail.race.tied": ["Who wins the scoring title? Ask me next week: {P} and {P2} are level at {pts}."],
	"col.mail.quiet": ["Who is nobody talking about? {T_cap}: {nth} in the table, but a goal difference of plus-{diff}.", "Which team is better than its place? {T_cap}, {nth}, with a goal difference of plus-{diff}."],
	"col.needs.h": ["Shopping lists: who needs what", "What I would buy, club by club", "Clubs and what they lack"],
	"col.needs.open": ["Every general manager has a list. These are the ones I would write.", "The phones are busy this time of year. Here is what I would be calling about."],
	"col.needs.goals": ["{T_cap}: {nth} in the table but {gf_nth} in goals scored. They need a finisher more than anything.", "{T_cap} sit {nth} while ranking {gf_nth} in scoring. A goal scorer would change that club."],
	"col.needs.defense": ["{T_cap}: {nth} in the table, {ga_nth} in goals allowed. That is a defenseman or a goalie short.", "{T_cap} are {nth} and give up too much: {ga_nth} in goals against. Help on the back end, please."],
	"col.wrong.h": ["Things I said, checked", "Keeping score on myself", "What I got wrong (and right)"],
	"col.wrong.open": ["A column that never checks its own work is just noise. So:", "Time to mark my own homework."],
	"col.wrong.worry.right": ["In week {week} I said {T} should worry. They were {then_nth} then and are {now_nth} now. I will take that one.", "Week {week}: I worried about {T}, then {then_nth}. Now {now_nth}. Right."],
	"col.wrong.worry.wrong": ["In week {week} I said {T} should worry. They were {then_nth} and are {now_nth}. Wrong.", "Week {week}: I worried about {T}, then {then_nth}. They are {now_nth} now. I worried for nothing."],
	"col.wrong.under.right": ["In week {week} I called {T} a disappointment at {then_nth}. They are {now_nth}. Still waiting.", "Week {week}: I asked questions about {T}, then {then_nth}. Now {now_nth}, and no answers yet."],
	"col.wrong.under.wrong": ["In week {week} I called {T} a disappointment at {then_nth}. They have climbed to {now_nth} since. I was too quick.", "Week {week}: I asked questions about {T}, then {then_nth}. They answered: {now_nth} now."],
	"col.wrong.over.right": ["In week {week} I praised {T} for sitting {then_nth}. They are {now_nth}. The praise stands.", "Week {week}: I liked what {T} were doing at {then_nth}. Now {now_nth}. Still do."],
	"col.wrong.over.wrong": ["In week {week} I praised {T} for sitting {then_nth}. They have slipped to {now_nth}. I was early.", "Week {week}: I liked what {T} were doing at {then_nth}. Now {now_nth}. That did not last."],
}
