class_name PhrasebookTwo
extends RefCounted
## The wording that came with the second writer: ways to open an article other than with the result, what the paper
## knows from following the league, what people said afterwards, and the weekly column.
## An entry that begins with "w:", "h:" or "n:" belongs to one voice only: the wire writer, the homer, the numbers man.
## Rules as in Phrasebook, and one more: a number may only be printed if the fact sheet holds it.

const PHRASES := {
	# --- Openings on the moment the game turned. {at} is when, {S} who, {tied} the score before it. ---
	"open.moment": [
		"It was {tied} {at} when {S} scored. Nothing after that changed the result.", "A {tied} game tipped {at}, on a goal by {S}.",
		"{S} broke a {tied} tie {at}, and the goal held up.", "The night came down to a single goal, scored {at} by {S} with the score {tied}.",
		"h:Remember the time: {at}. It was {tied}, {S} had the puck, and then it was not {tied} anymore.", "w:{S} scored {at} to break a {tied} tie, and that goal stood as the winner.",
		"With the score {tied} {at}, {S} found the net, and the lead never changed hands again.",
		"n:The deciding goal came {at}, with the score {tied}. {S} scored it.",
	],
	# --- Openings on a player. {P} is his name, {theT} his team, {theR} the other one. ---
	"open.player.draft.own": [
		"{theT} called the name of {P} with the {pick} pick of the {year} draft. This was the sort of night they had in mind.",
		"{P} was the {pick} player chosen in {year}, and it was {theT} who chose him. This game showed why.",
		"h:Somebody at the {year} draft table said the name {P} at No. {pick_no}. Buy that person lunch.",
	],
	"open.player.draft": [
		"{P} went {pick} in the {year} draft. He played like it.", "The {pick} pick of the {year} draft had himself a night. {P} was the difference.",
		"n:{P}, the {pick} pick in {year}, was the best player on the ice by the numbers that count.",
	],
	"open.player.tenure": [
		"{P} is in his {nth} season with {theT}. This game belonged to him.", "This is season number {nth_no} for {P} with {theT}, and this was one of the nights that explain why he is still here.",
		"h:{P} has been one of ours for {n_word} seasons now. Nights like this one are why nobody wants that to change.",
	],
	"open.player.old": [
		"At {age}, {P} keeps finding ways to decide games.", "{P} is {age}. He played this one like a man with plenty left.", "h:{P} is {age} years old, and in this one he was the youngest-looking player on the ice.",
	],
	"open.player.young": [
		"{P} is {age}. He did not play like it.", "At {age}, {P} is not supposed to be the story yet. This time he was.", "n:{P} is {age}, an age at which most players are still learning the league. He ran this game.",
	],
	"open.player.from": [
		"{P} wore the colors of {theFrom} last season. This was the kind of night {theT} had in mind when they brought him in.",
		"A season ago {P} played for {theFrom}. {theT} are glad that changed.", "h:Thank you, {From}. {P} was yours last season, and this time he was the best thing about ours.",
	],
	"open.player.former": [
		"{P} used to play for {theR}. This time he beat them.", "{P} knows {theR} well, having spent {f_word} of his seasons with them. He made them pay for letting him go.",
		"There was a familiar face on the other side for {theR}, and {P} did the damage.", "w:{P}, a former member of {theR}, was the difference against his old club.",
	],
	"open.player.pace": [
		"{P} has {season_g} goals in {season_gp} games. At that rate he finishes with {pace}.", "Do the arithmetic on {P}: {season_g} goals, {season_gp} games, a pace for {pace}.",
		"n:The goals column next to the name of {P} reads {season_g} after {season_gp} games, which projects to {pace}.",
	],

	# --- Openings on where the paper's team stands. ---
	"open.table.streak_w": [
		"{theM_have} not lost since {since}.", "Make it {n_word} in a row for {theM}.", "{theM} last lost on {since}. They have played {n_word} games since and won them all.",
		"h:{N_cap} straight now, and nobody around here is in a hurry for it to stop.", "w:{theM} extended their winning streak to {n_word} games.", "n:The streak for {theM}: {n_word} games, all wins, since the loss of {since}.",
	],
	"open.table.streak_l": [
		"{theM_have} not won since {since}.", "The last win for {theM} came on {since}. They have played {n_word} games since without another.",
		"h:It has been {n_word} games since {theM} last won, and every one of them has felt long.", "w:{theM} went a {nth} straight game without a win.",
		"n:{theM_are} winless in {n_word} games, a run that began after {since}.",
	],
	"open.table.home.good": [
		"Home ice keeps being good to {theM}: {home_record}.", "{theM_are} {home_record} in their own building, and this game showed how.", "h:Visitors do not enjoy our building. {theM_are} {home_record} in it.",
	],
	"open.table.home.bad": [
		"Home ice has not been much help to {theM}: {home_record}.", "{theM_are} {home_record} in their own building after this one.", "h:The home crowd keeps showing up. At {home_record}, {theM} owe it a few.",
	],
	"open.table.road.good": [
		"{theM_are} {road_record} away from home, and this was another good trip.", "The road has suited {theM}: {road_record}.", "h:Pack the bags more often. {theM_are} {road_record} on the road.",
	],
	"open.table.road.bad": [
		"The road has not been kind to {theM}: {road_record}.", "{theM_are} {road_record} away from home after this one.", "n:Away from home {theM_are} {road_record}, and this one did not help.",
	],
	"open.table.month.good": [
		"{Month} has been good to {theM}: {month_record}.", "{theM_are} {month_record} in {Month}.", "h:Can every month be {Month}? {theM_are} {month_record} in it.",
	],
	"open.table.month.bad": [
		"{Month} has been hard on {theM}: {month_record}.", "{theM_are} {month_record} in {Month}, and this one went the same way.", "h:{Month} cannot end soon enough. {theM_are} {month_record} in it.",
	],
	"open.table.h2h.all": [
		"{theM} and {theO} have played {no_word} times this season, and {theM} have won every one.", "{theO} have seen {theM} {no_word} times this season and have yet to beat them.",
		"h:{theO} must be tired of us. {No_cap} meetings this season, {no_word} wins for {theM}.",
	],
	"open.table.h2h.none": [
		"{theM_have} now played {theO} {no_word} times this season and lost every one.", "{theO} have had the answer for {theM} all season: {no_word} meetings, {no_word} wins.",
		"h:Whatever {theO} know about {theM}, they have known it {no_word} times this season.",
	],
	"open.table.last10.good": [
		"{theM_have} won {w10_word} of their last 10.", "Ten games, {w10_word} wins: {theM_are} on a run.", "n:Over the last 10 games {theM_have} {w10_word} wins.",
	],
	"open.table.last10.bad": [
		"{theM_have} won {w10_word} of their last 10.", "Ten games, {w10_word} wins: {theM_are} in a rut.", "n:Over the last 10 games {theM_have} only {w10_word} wins.",
	],

	# --- Openings on a number. ---
	"open.number.saves": [
		"{G} saw {faced} shots and stopped {saves} of them.", "{G} made {saves} saves, and {theT} needed plenty of them.", "n:The line for {G}: {saves} saves on {faced} shots.",
		"h:{G} stopped {saves} shots. Somebody get that man a chair.",
	],
	"open.number.shots": [
		"{theT} put {shots} shots on net.", "The shot counter read {shots} for {theT} by the end.", "n:The shot count: {shots} for {theT}, {shots_x} for {theX}.",
	],
	"open.number.total": [
		"The teams combined for {total} goals.", "There were {total} goals, and the goalies would like to forget most of them.", "n:Count them: {total} goals. Defense was optional.",
	],
	"open.number.pp": [
		"{theT} scored {ppg_word} times on the power play.", "Penalties decided this one: {theT} went {ppg} for {pp} with the extra man.", "n:The power play went {ppg} for {pp}. That was the difference for {theT}.",
	],

	# --- What the paper knows from following the league. One sentence each, further down the article. ---
	"ctx.meet.revenge": [
		"It answered {m_date}, when {theO} won {m_score}.", "{theO} had won the last meeting, {m_score} on {m_date}.", "The last time these teams met, on {m_date}, {theO} won {m_score}.",
	],
	"ctx.meet.again": [
		"{theM} also won the last meeting, {m_score} on {m_date}.", "It went the same way on {m_date}, when {theM} won {m_score}.", "{theM} had beaten {theO} {m_score} on {m_date} as well.",
	],
	"ctx.meet.lost_again": [
		"{theO} also won the last meeting, {m_score} on {m_date}.", "It went the same way on {m_date}, when {theO} won {m_score}.", "{theM} had lost {m_score} to {theO} on {m_date} as well.",
	],
	"ctx.meet.turned": [
		"{theM} had won the last meeting, {m_score} on {m_date}.", "On {m_date} it was {theM} who won, {m_score}.", "The last meeting, on {m_date}, went {m_score} to {theM}.",
	],
	"ctx.meet.blown": [
		"It was the {blown_nth} time this season {theM} have let a multi-goal lead get away against {theO}.", "Multi-goal leads against {theO} keep slipping: this was the {blown_nth} one {theM} have lost this season.",
	],
	"ctx.meet.rally": [
		"It was the {rally_nth} time this season {theM} have come from more than a goal down to beat {theO}.", "For the {rally_nth} time this season, {theO} watched {theM} erase a multi-goal deficit.",
	],
	"ctx.last_year": [
		"{theM} went {ly_w}-{ly_l} against {theO} last season.", "Last season the series between them finished {ly_w}-{ly_l} from where {theM} stand.", "A season ago {theM} won {ly_w_word} of the {ly_n_word} decisions between the two.",
	],
	"ctx.streak.since.w": [
		"The last defeat for {theM} was {since_score}, {since_where} {theR}, on {since}.", "{theM_have} not lost since a {since_score} defeat {since_where} {theR} on {since}.", "The winning streak began after {since}, when {theM} lost {since_score} {since_where} {theR}.",
	],
	"ctx.streak.since.l": [
		"The last win for {theM} was {since_score}, {since_where_w} {theR}, on {since}.", "{theM_have} not won since a {since_score} result {since_where_w} {theR} on {since}.", "The losing streak began after {since}, when {theM} won {since_score} {since_where_w} {theR}.",
	],
	"ctx.month": ["{theM_are} {month_record} in {Month}.", "That makes it {month_record} in {Month} for {theM}.", "n:{Month} so far for {theM}: {month_record}."],
	"ctx.home.win": ["The win made {theM} {home_record} at home.", "{theM_are} now {home_record} in their own building.", "At home, {theM_are} {home_record}."],
	"ctx.home.loss": ["{theM} fell to {home_record} at home.", "{theM_are} {home_record} in their own building.", "The home record for {theM} is {home_record}."],
	"ctx.road.win": ["{theM} improved to {road_record} on the road.", "{theM_are} now {road_record} away from home.", "On the road, {theM_are} {road_record}."],
	"ctx.road.loss": ["{theM} fell to {road_record} on the road.", "{theM_are} {road_record} away from home.", "The road record for {theM} is {road_record}."],
	"ctx.last10": ["{theM_have} won {w10_word} of their last 10.", "Over their last 10 games {theM_are} {l10_record}.", "n:Last 10 games for {theM}: {l10_record}."],
	"ctx.draft.own": ["{theT} drafted {Plast} {pick} overall in {year}.", "{Plast}, {ref}, was the {pick} pick of the {year} draft, taken by {theT}.", "{Plast} was the club's choice at No. {pick_no} in {year}."],
	"ctx.draft": ["{Plast}, {ref}, was the {pick} pick of the {year} draft.", "{Plast} went {pick} overall in {year}.", "{Plast} was chosen {pick} overall in the {year} draft."],
	"ctx.tenure": ["{Plast}, {ref}, is in his {nth} season with {theT}.", "This is the {nth} season {Plast} has spent with {theT}.", "{Plast} has been with {theT} for {n_word} seasons."],
	"ctx.from": ["{Plast} came over from {theFrom} after last season.", "{Plast}, {ref}, played for {theFrom} a season ago.", "{theFrom} had {Plast} last season."],
	"ctx.former": [
		"{Plast} spent {f_word} of his seasons with {theR}.", "{Plast}, {ref}, is a former member of {theR}.", "{theR} know {Plast} well: he played {f_word} of his seasons for them.",
	],
	"ctx.pace": [
		"{Plast}, {ref}, has {season_g} goals in {season_gp} games, a pace for {pace} over the full schedule.", "With {season_g} goals in {season_gp} games, {Plast} is on pace for {pace}.",
		"n:{Plast}: {season_g} goals in {season_gp} games, which projects to {pace}.",
	],
	"ctx.past.player": [
		"Readers of this page have seen {Plast} here before: he was the story of the {p_score} {p_result} {theP} on {p_date}.", "{Plast} led this page on {p_date} too, after the {p_score} {p_result} {theP}.",
		"{Plast} is no stranger to this page. On {p_date} he was the story of the {p_score} {p_result} {theP}.",
	],
	"ctx.past.again": [
		"It was the {again_nth} {again_what} this page has reported since {again_date}.", "This page wrote about {again_a_what} on {again_date} as well, and this made {again_nth_word} since then, counting that one.",
		"Call it a habit: the {again_nth} {again_what} on this page since {again_date}.",
	],
	"stat.hits": ["n:{theT} out-hit {theX} {hits}-{hits_x}.", "n:The hit count was {hits}-{hits_x} for {theT}."],
	"stat.blocks": ["n:{theT} blocked {blocks} shots.", "n:{theT} got in front of {blocks} shots."],
	"stat.shooting": ["n:{theT} scored on {goals_word} of {shots} shots.", "n:{theT} needed {shots} shots for their {goals_word} goals."],

	# --- What they said. Nothing in a quote is a fact the sheet does not hold: no numbers, no names. ---
	"quote.win.close": [
		"[It was not pretty|It was tight all night], but [we found a way|we got it done]", "Those are the games you have to [win|learn to win] in this league", "You do not need many when you [defend|check] like that",
		"We bent a little. [We did not break|That was all]", "I liked [how calm we stayed|our bench] when it got tight", "Take the points and [move on|get on the bus]",
		"Nobody [panicked|got loose] late, and that is [the whole thing|a good sign]",
	],
	"quote.win.clear": [
		"[That is|That was] how we want to play", "We were [on our toes|skating] from the first shift", "[Good|Solid] game. [Start to finish|We did not give them much]",
		"We got the lead and [played the right way with it|did not sit on it]", "I thought [we earned that one|the group earned that]", "[Simple hockey|We kept it simple], and it [worked|paid off]",
	],
	"quote.win.big": [
		"[Everything|A lot] went in tonight. [It will not always|Enjoy it, because it will not always]", "You do not get many like that. [We will take it|Enjoy it and move on]",
		"[The guys|We] were [hungry|ready], and it showed on the scoreboard", "Nights like that are [fun|easy to coach]. [The next one will not be|Tomorrow we start over]",
		"We [kept our foot down|did not let up], which I [liked|was glad to see]",
	],
	"quote.win.back": [
		"We were behind and nobody [panicked|hung his head]", "[That room|This group] does not [quit|go away]. [You saw it tonight|Tonight was the proof]", "I did not love the start. I [loved|liked] [the answer|what came after]",
		"[Down a couple|Behind like that], you find out [who you are|what you have]. [I liked what I saw|We found out something good]", "We [made it hard on ourselves|dug a hole], then we [climbed out|dug out of it]",
	],
	"quote.loss.close": [
		"We were [right there|a bounce away]. [That is the hard part|It stings]", "A play here or there and [we are talking about something else|it is a different night]", "I cannot fault the effort. [The result is what it is|We just did not finish]",
		"Close does not get you [anything|points] in this league", "We [deserved|might have deserved] better. [You do not always get it|It does not matter now]", "That one [hurts|is going to sit with us] for a [day|night]",
	],
	"quote.loss.clear": [
		"We were a step [behind|slow] all night", "[Not good enough|We were second to too many pucks]. [We know it|Everybody in there knows it]", "They were better. [It is that simple|Give them credit]",
		"We will look at [the tape|it], [fix it|clean it up] and [go again|move on]", "We [chased|were chasing] the game from [early on|the start]",
	],
	"quote.loss.big": [
		"[That is on all of us|No excuses]. [Starting with me|We were not ready]", "[Burn the tape|You flush that one]. [We have to be better|There is nothing in it worth keeping]", "I [do not have much to say|will keep it short]. [We were not good|That was not us]",
		"[Embarrassing|That is not acceptable]. [We owe our fans more|We owe each other more]", "We got what we deserved tonight",
	],
	"quote.loss.blown": [
		"We had the lead and we [gave it away|stopped playing]", "You cannot [take your foot off|let up] in this league. [We did|We found that out again]", "[That one is on us|We let them back in it]. The game was [there|ours to finish]",
		"We played [half|part of] a game. [That gets you nothing|You saw what that gets you]", "[A lead like that|With a lead like that], you have to [close|finish]. We did not",
	],
	"quote.ot.win": [
		"[Overtime|Extra time] is a coin flip. [Tonight it landed our way|I will take our side of it]", "We [stayed with it|kept coming] and got [rewarded|the bounce]", "I [just|only] wanted to get it on net. [It went in|The rest is luck]",
		"[Long night|That took a while]. [Worth it|It was worth the wait]", "You take the win [any way it comes|and you do not ask how]",
	],
	"quote.ot.loss": [
		"We got something out of it. [We wanted more|It does not feel like much]", "[Overtime|Extra time] is a coin flip. [It was not ours tonight|We lost the toss]", "[Tough|Hard] way to lose. [We will be back at it tomorrow|It stings]",
		"I liked [most of|a lot of] our game. [Not the ending|Just not the last shift]", "We were good for long stretches. [It does not feel that way right now|Ask me about it tomorrow]",
	],
	"quote.goalie": [
		"I [saw|was seeing] the puck [well|early]. [The guys in front|The defense] let me", "[The guys|They] cleared [the rebounds|everything in front]. [That makes my night easy|I just had to stop the first one]",
		"[Some nights|Sometimes] the puck [just hits you|finds you]. [I will take it|Tonight was one]", "I [try not to|do not] think about the count. [Next shot|Stop the next one], that is all",
	],
	"quote.about_goalie": [
		"He was our best player tonight. [It was not close|Simple as that]", "[He gave us a chance|He kept us in it]. [That is all you ask of a goalie|That is his job and he did it]", "When your goalie plays like that, [you had better win|you owe him the win]",
	],
	"quote.scorer": [
		"The puck was [following|finding] me tonight. [It happens|I will not ask why]", "[My linemates|The guys] did the [hard part|work]. I [just had to shoot|was standing in the right place]",
		"[I got some bounces|They went in tonight]. [Some nights they do not|Next week maybe they do not]", "I [do not|try not to] count them. [The win is what you remember|The win matters more]",
	],
	"quote.streak.w": [
		"We are not [counting|talking about it]. [The next game is the only one|We just play the next one]", "[Confidence|Winning] is a [funny|good] thing. [We have some right now|You try to keep it]",
		"[Streaks end|It will end sometime]. [You make sure it is not from lack of work|Not tonight, though]",
	],
	"quote.streak.l": [
		"[Nobody is coming to help us|We have to dig out of this ourselves]", "It is [heavy|hard] in there right now. [The only way out is work|We have to stay together]", "We [are close|are not far off]. [I know how that sounds|Nobody wants to hear it, I know]",
	],
	"quote.champion": [
		"[I do not have the words|Ask me tomorrow]. [This group earned every bit of it|They earned it]", "You dream about [this|lifting it]. [It is better than the dream|It is heavier than I thought]",
		"[Every one of them|This whole room] gave everything. [That is why we are standing here|Now they get to keep it forever]",
	],
	"said.coach": ["\"{q},\" coach {C} said.", "\"{q},\" said {C}, the {M} coach.", "\"{q},\" coach {C} said afterwards.", "Coach {C} kept it short: \"{q}.\"", "\"{q},\" coach {C} said. \"{q2}.\""],
	"said.coach.again": ["\"{q},\" {Clast} said.", "{Clast} again: \"{q}.\"", "\"{q},\" {Clast} added."],
	"said.player": ["\"{q},\" {P} said.", "\"{q},\" said {P}.", "\"{q},\" {P} said afterwards.", "{P} shrugged it off: \"{q}.\"", "\"{q},\" said {P}, {ref}."],

	# --- The champions' story. ---
	"flow.bridge.told": ["Then came the goal by {D} that made it {sc}", "{D} then scored the goal that settled it, for {sc}", "That set up the goal by {D}: {sc}", "The goal by {D} followed, and it was {sc}"],
	"champ.path": ["The road to the {title} went through {path}.", "To get there, {theT} beat {path}.", "On the way to the {title}, {theT} put out {path}."],
	"champ.mvp": [
		"{MVP} was named the most valuable player of the final: {mvp_line}.", "The final's most valuable player was {MVP}, with {mvp_line}.", "{MVP} took the honors as the most valuable player of the final after {mvp_line}.",
	],
	"champ.first": ["It is the first {title} in the club's records.", "The club had never won the {title} before.", "For {theT}, it is a first: no earlier {title} is on the club's books."],
	"champ.again": [
		"It is the club's {title_nth} {title}, and the first since {last_title}.", "{theT} had last won it in {last_title}. This is the {title_nth} for the club.",
	],
	"champ.repeat": ["It is a second straight {title} for the club, and the {title_nth} in all.", "{theT} are champions for the second year running. The club now has {title_count} titles."],
	"champ.how": [
		"The goal that won the {title} came from {S}, {at}.", "{S} scored the goal the club will remember, {at}.", "It was {S} who scored the winner, {at}.",
	],

	# --- The weekly column. Opinions, said as opinions, each from a number on the sheet. ---
	"col.h": ["Power rankings: {top} on top, and who should worry", "The column: why {top} are No. 1 this week", "Five teams, one question mark: the weekly rankings"],
	"col.open": [
		"Standings tell you what has happened. Rankings are one columnist's guess at what happens next, so here is mine after week {week}.",
		"Every week this column ranks the five teams it would least like to play. Week {week}:", "The table does not lie, but it can be slow to catch up. Here is how the top of the league looks from this chair after week {week}.",
	],
	"col.rank.hot": [
		"{T} ({record}). {w10_cap} wins in the last 10, and I see no reason to argue with that.", "{T} ({record}). Few are playing better: {w10_word} wins in 10.", "{T} ({record}). Hot is hot, and {w10_word} of the last 10 is hot.",
	],
	"col.rank.diff": [
		"{T} ({record}). A goal difference of plus-{diff} says the record is no accident.", "{T} ({record}). Plus-{diff} in goals. I trust that number more than any streak.", "{T} ({record}). You do not get to plus-{diff} by luck.",
	],
	"col.rank.cool": [
		"{T} ({record}). The record earns the spot, but {w10_word} wins in the last 10 makes me nervous.", "{T} ({record}). Still here on the strength of the season, not the last 10 games ({w10_word} wins).",
	],
	"col.rank.plain": [
		"{T} ({record}). {nth_cap} in the table and that feels right to me.", "{T} ({record}). Steady, which is not the same as dull.", "{T} ({record}). No complaints from this chair.", "{T} ({record}). Solid in every column I look at.",
		"{T} ({record}). I keep waiting for a slip and it keeps not coming.",
	],
	"col.over": [
		"The team doing the most with the least, to my eye, is {T}: {roster_nth} in the league on paper, {nth} in the table.", "Rank the rosters by their ratings and {T} come out {roster_nth}. They sit {nth}. Somebody there is doing good work.",
		"I did not expect {T} to be {nth}. Their roster rates {roster_nth}, and I would vote for that coach.",
	],
	"col.under": [
		"The other way around: {T} rate {roster_nth} on paper and sit {nth}. In my book that is the league's biggest disappointment so far.", "{T} have the {roster_nth} best roster by the ratings and the {nth} best record. I would be asking questions.",
	],
	"col.worry": [
		"Who should worry? {T}. They are {nth} in the table but have won {w10_word} of their last 10, and I think the table has not caught up yet.", "I would be uneasy if I were {T}: {nth} place looks fine, {w10_word} wins in 10 does not.",
		"My pick to slide is {T}. The place in the table ({nth}) flatters a team that has won {w10_word} of 10.",
	],
	"col.worry.diff": [
		"Who should worry? {T}. They are {nth} with a goal difference of minus-{diff}, and I do not think that lasts.", "I do not trust {T} at {nth}. Teams that are minus-{diff} in goals tend to find their level.",
	],
	"col.award": [
		# {gap_word} is how many points the leader is ahead.
		"If the scoring race ended today, {P} of {theT} would win it with {pts} points, {gap_word} clear of {P2}. He has my vote for most valuable player until someone gives me a reason.",
		"The scoring race: {P} ({theT}) has {pts} points and leads {P2} by {gap_word}. For me he is the front-runner for the big award.", "{P} of {theT} leads the league with {pts} points, {gap_word} ahead of {P2}. I think it is his award to lose.",
	],
	"col.award.tied": [
		"The scoring race is a tie at {pts} points between {P} of {theT} and {P2}. I would not want to pick between them yet.", "{P} ({theT}) and {P2} share the scoring lead at {pts} points. Ask me again in a month.",
	],
	"col.need.goals": [
		"As for {theM}: they are {gf_nth} in goals scored and {ga_nth} in goals allowed. If I ran the club I would be shopping for a scorer.", "{theM} rank {gf_nth} in scoring and {ga_nth} in goals against. To me the need is plain: someone who can finish.",
	],
	"col.need.defense": [
		"As for {theM}: they are {gf_nth} in goals scored and {ga_nth} in goals allowed. If I ran the club I would be shopping for help in their own end.", "{theM} rank {gf_nth} in scoring and {ga_nth} in goals against. To me the need is plain: defense, or a goalie.",
	],
	"col.need.none": [
		"As for {theM}: {gf_nth} in goals scored, {ga_nth} in goals allowed. I would leave that roster alone.", "{theM} rank {gf_nth} in scoring and {ga_nth} in goals against. I do not see a hole worth a trade.",
	],
}
