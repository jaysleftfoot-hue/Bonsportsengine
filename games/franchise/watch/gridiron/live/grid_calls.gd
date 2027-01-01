class_name GridCalls
extends RefCounted
## Made by tools/football_live.mjs from prototypes/ball_sports/football/defense_calls.gd. Change that one, not this.
## The defense's playbook. A call is an idea (who covers what and who comes) played from a front (who is on the field and where the first
## seven stand), as in a real one: "Nickel Cover 3 Sky". Every idea says what each of the eleven does and when a defense uses it.
## A job is one of: "rush n" through the gap n yards to the side, "man n" on the offense's man with that number (5 the tight end, 7 the
## back, 8 to 10 the receivers from the weak side to the strong one), or the name of a zone. Sides are as with the tight end on the right:
## plus is his side. Whoever is missing in "jobs" does what BASE says.

const PLACES := ["LE", "NT", "DT", "RE", "MLB", "LOLB", "ROLB", "CB1", "SS", "CB2", "FS"]
## Fronts. "line": where the four up front stand, in yards to the side. "come": through which gaps they go unless the idea says otherwise.
## "backs": where the three behind them stand, [deep, to the side]. "men": who plays instead of whom. "stands": ends who are up on two feet.
## "for": how often on ordinary, short and long downs and at the goal line. "spread": how much more often against three wide receivers.
const FRONTS := {
	"4-3 Over": {"line": [5.9, 2.3, -0.5, -4.2], "come": [5.2, 2.2, -0.8, -4.6], "backs": [[4.7, 0.9], [4.5, 4.9], [4.5, -4.4]], "for": [1.0, 1.3, 0.3, 0.0], "spread": 0.5, "about": "The line leans to the tight end"},
	"4-3 Under": {"line": [4.3, 0.5, -2.4, -5.0], "come": [3.2, 0.8, -2.2, -5.2], "backs": [[4.8, -0.7], [1.5, 6.6], [4.6, -4.2]], "for": [0.9, 1.3, 0.3, 0.0], "spread": 0.4, "about": "The line leans away, a linebacker stands over the tight end"},
	"3-4": {"line": [4.2, 0.0, -4.0, -6.3], "come": [3.4, 0.6, -2.8, -5.8], "backs": [[4.7, 1.6], [1.5, 6.4], [4.7, -1.6]], "men": {"RE": "ROLB", "ROLB": "MLB"}, "stands": [3], "for": [1.1, 1.2, 0.4, 0.0], "spread": 0.5, "about": "Three down linemen, two linebackers on the edges, two inside"},
	"Nickel": {"line": [4.6, 1.2, -1.4, -4.8], "come": [4.8, 1.2, -1.4, -5.0], "backs": [[4.8, -1.0], [4.7, 3.2], [5.0, -8.0]], "men": {"ROLB": "CB"}, "for": [1.9, 0.5, 2.2, 0.1], "spread": 2.2, "about": "A third cornerback for a linebacker"},
	"Dime": {"line": [5.2, 1.5, -1.5, -5.4], "come": [5.6, 1.4, -1.4, -5.8], "backs": [[5.0, 0.0], [5.5, 5.0], [5.0, -8.0]], "men": {"LOLB": "SS", "ROLB": "CB"}, "for": [0.15, 0.0, 1.9, 0.0], "spread": 2.0, "about": "Six defensive backs for long downs"},
	"Dollar": {"line": [5.0, 1.2, -1.6, -5.6], "come": [5.4, 1.2, -1.4, -5.8], "backs": [[6.0, 0.5], [5.0, 8.0], [5.0, -8.0]], "men": {"MLB": "SS", "LOLB": "CB", "ROLB": "CB"}, "for": [0.0, 0.0, 0.9, 0.0], "spread": 2.0, "about": "Seven defensive backs when everybody knows a pass is coming"},
	"Rush": {"line": [6.6, 2.4, -2.4, -6.6], "come": [6.8, 2.2, -2.2, -7.0], "backs": [[4.8, 0.0], [4.8, 4.2], [5.0, -8.0]], "men": {"NT": "RE", "DT": "LE", "ROLB": "CB"}, "stands": [0, 3], "for": [0.05, 0.0, 1.1, 0.0], "spread": 1.5, "about": "The specialists: four pass rushers, the ends standing up wide"},
	"Bear": {"line": [3.0, 0.0, -3.0, -5.6], "come": [2.6, 0.6, -2.4, -5.2], "backs": [[4.3, 0.6], [1.5, 5.6], [4.4, -3.6]], "for": [0.35, 1.4, 0.3, 0.6], "spread": 0.3, "about": "Every guard and the center covered, to stop the run"},
	"Goal Line": {"line": [3.2, 1.0, -1.0, -3.2], "come": [2.6, 0.8, -0.8, -2.6], "backs": [[2.2, 0.0], [1.5, 5.6], [1.5, -5.2]], "men": {"CB2": "SS"}, "for": [0.0, 0.35, 0.0, 6.0], "spread": 0.8, "about": "Everybody up at the line"}}
## Which ideas are played from which front.
const BOOK := {
	"4-3 Over": ["Cover 1 Press", "Cover 1 Robber", "Cover 1 Hole", "Cover 2 Man Under", "Cover 3 Match", "Cover 4 Match", "Cover 1 Zone Under", "Cover 2 Zone", "Tampa 2", "Cover 3 Sky", "Cover 3 Buzz", "Cover 3 Cloud", "Cover 3 Weak", "Cover 4 Quarters", "Cover 6", "Mike A-Gap", "Will Edge", "Sam Strong", "Cross Dog", "Safety Edge", "Cover 1 Twist", "Fire Zone Sam", "Fire Zone Will", "Cover 2 Mike Blitz", "Cover 0 Press"],
	"4-3 Under": ["Cover 1 Press", "Cover 1 Robber", "Cover 1 Hole", "Cover 2 Zone", "Tampa 2", "Cover 3 Sky", "Cover 3 Cloud", "Cover 3 Match", "Cover 4 Quarters", "Cover 6 Weak", "Mike B-Gap", "Will Edge", "Sam Strong", "Cross Dog", "Cat Corner", "Fire Zone Sam", "Fire Zone Safety", "Overload Zone", "Cover 3 Twist"],
	"3-4": ["Cover 1 Press", "Cover 1 Hole", "Cover 1 Zone Under", "Cover 2 Zone", "Cover 2 Man Under", "Cover 3 Sky", "Cover 3 Buzz", "Cover 3 Weak", "Cover 4 Match", "Cover 4 Quarters", "Cover 6", "Drop Eight", "Sam Strong", "Mike A-Gap", "Double A-Gap", "Engage Eight", "Will B-Gap", "Cover 0 Off", "Fire Zone Sam", "Fire Zone Cross", "Fire Zone Corner", "Cover 2 Sam Blitz", "Overload Zone", "Simulated Edge"],
	"Nickel": ["Cover 0 Press", "Cover 0 Off", "Cover 1 Press", "Cover 1 Robber", "Cover 1 Lurk", "Cover 2 Man Under", "Cover 2 Zone", "Tampa 2", "Cover 2 Invert", "Cover 3 Sky", "Cover 3 Buzz", "Cover 3 Cloud", "Cover 3 Match", "Cover 4 Match", "Cover 4 Palms", "Cover 4 Quarters", "Cover 6", "Cover 6 Weak", "Nickel Edge", "Mike A-Gap", "Double A-Gap", "Cat Corner", "Cover 1 Twist", "Fire Zone Nickel", "Fire Zone Sam", "Fire Zone Corner", "Fire Zone Safety", "Cover 4 Mike Blitz", "Simulated A-Gap", "Simulated Edge", "Cover 2 Nickel Blitz"],
	"Dime": ["Cover 0 Off", "Cover 1 Robber", "Cover 1 Lurk", "Cover 2 Man Under", "Tampa 2", "Cover 2 Zone", "Cover 3 Buzz", "Cover 3 Sky", "Cover 4 Quarters", "Cover 4 Palms", "Cover 4 Drop", "Drop Eight", "Prevent", "Nickel Edge", "Double A-Gap", "Engage Eight", "Strong Overload", "Cover 3 Twist", "Fire Zone Nickel", "Fire Zone Safety", "Simulated A-Gap", "Cover 2 Nickel Blitz"],
	"Dollar": ["Cover 0 Off", "Cover 1 Lurk", "Cover 1 Robber", "Cover 2 Man Under", "Tampa 2", "Cover 3 Buzz", "Cover 4 Quarters", "Cover 4 Palms", "Cover 4 Drop", "Drop Eight", "Prevent", "Nickel Edge", "Fire Zone Nickel"],
	"Rush": ["Cover 1 Press", "Cover 1 Twist", "Cover 2 Man Under", "Cover 2 Zone", "Cover 3 Twist", "Cover 4 Quarters", "Double A-Gap", "Nickel Edge", "Simulated Edge"],
	"Bear": ["Cover 1 Press", "Cover 1 Hole", "Cover 3 Sky", "Cover 3 Match", "Cover 0 Press", "Mike B-Gap", "Will Edge", "Cross Dog", "Safety Edge", "Fire Zone Will"],
	"Goal Line": ["Goal Line Man", "Goal Line Zone", "Goal Line Pinch", "Goal Line Edges", "Goal Line Plug", "Goal Line Strong", "Goal Line Weak", "Goal Line Zone Edge"]}
## Zones: [how deep, how far to the side, how wide to each side], in yards, and whether nobody may get behind him there.
const ZONES := {
	"flat": [5.0, 15.0, 7.0, false], "curl": [9.0, 9.0, 5.5, false], "hook": [9.0, 4.0, 5.0, false], "middle": [9.5, 0.0, 6.0, false], "robber": [11.0, 0.0, 8.0, false],
	"pole": [17.0, 0.0, 7.0, true], "third": [16.0, 16.5, 9.0, true], "deep middle": [16.0, 0.0, 9.0, true], "post": [16.0, 0.0, 16.0, true], "half": [16.0, 11.5, 13.0, true],
	"outside quarter": [13.0, 17.0, 7.0, true], "inside quarter": [12.0, 6.5, 7.0, true], "goal line": [1.0, 0.0, 5.0, false],
	"far third": [24.0, 15.0, 10.0, true], "far middle": [27.0, 0.0, 12.0, true]}
## How corners stand: on the receiver's toes, a few yards off him, or well off him.
const CORNERS := {"press": 1.5, "squat": 4.5, "off": 7.0, "far": 10.0}
## How the safeties stand: [strong, free], each [deep, to the side]; nothing stands for over his man.
const SHELLS := {"one": [[8.0, 7.0], [13.5, 0.0]], "two": [[12.5, 9.5], [12.5, -9.5]], "none": [[6.5, 0.0], [6.5, 0.0]], "goal": [[2.5, 5.5], [2.5, -5.5]], "far": [[17.0, 11.0], [20.0, -6.0]]}

## "cover": how many are deep. "plays": man, zone or match, a zone that turns into man coverage. "blitz": one more than the front comes.
## "for": how often it is called on ordinary downs, short ones, long ones and at the goal line.
const IDEAS := {
	# --- man ---
	"Cover 0 Press": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "none", "for": [0.3, 0.8, 0.5, 1.5], "jobs": {"MLB": "man 7", "LOLB": "rush 6.5", "ROLB": "rush -6.5", "CB1": "man 8", "SS": "man 5", "CB2": "man 10", "FS": "man 9"}, "about": "Everybody has a man and nobody is deep. Six come."},
	"Cover 0 Off": {"cover": 0, "plays": "man", "blitz": true, "corners": "off", "shell": "none", "for": [0.3, 0.2, 0.8, 0.2], "jobs": {"MLB": "rush 0.5", "LOLB": "man 5", "ROLB": "man 7", "CB1": "man 8", "SS": "rush 6.5", "CB2": "man 10", "FS": "man 9"}, "about": "Man coverage from a few yards off, and no safety behind it."},
	"Cover 1 Press": {"cover": 1, "plays": "man", "corners": "press", "shell": "one", "for": [3.0, 3.0, 1.5, 1.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "hook -", "CB1": "man 8", "SS": "man 9", "CB2": "man 10", "FS": "post"}, "about": "Corners on the receivers' toes, one safety deep."},
	"Cover 1 Robber": {"cover": 1, "plays": "man", "corners": "off", "shell": "one", "for": [2.2, 1.0, 2.2, 0.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "robber", "CB1": "man 8", "SS": "man 9", "CB2": "man 10", "FS": "post"}, "about": "Man coverage with one who waits in the middle and steals crossing routes."},
	"Cover 2 Man Under": {"cover": 2, "plays": "man", "corners": "press", "shell": "two", "for": [1.0, 0.3, 3.0, 0.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "man 9", "CB1": "man 8", "SS": "half +", "CB2": "man 10", "FS": "half -"}, "about": "Everybody is covered tight, with two safeties behind them."},
	"Cover 3 Match": {"cover": 3, "plays": "match", "corners": "off", "shell": "one", "for": [1.6, 0.8, 1.4, 0.0], "jobs": {"MLB": "middle", "LOLB": "flat +", "ROLB": "flat -", "CB1": "third -", "SS": "curl +", "CB2": "third +", "FS": "deep middle"}, "about": "Starts as three deep and takes every deep route man to man."},
	"Cover 4 Match": {"cover": 4, "plays": "match", "corners": "off", "shell": "two", "for": [1.4, 0.5, 1.6, 0.0], "jobs": {"MLB": "middle", "LOLB": "curl +", "ROLB": "curl -", "CB1": "outside quarter -", "SS": "inside quarter +", "CB2": "outside quarter +", "FS": "inside quarter -"}, "about": "Four deep who each take the man that comes into their quarter."},
	"Cover 1 Hole": {"cover": 1, "plays": "man", "corners": "press", "shell": "one", "for": [1.6, 1.4, 0.9, 0.0], "jobs": {"MLB": "middle", "LOLB": "man 5", "ROLB": "man 7", "CB1": "man 8", "CB2": "man 10", "SS": "man 9", "FS": "post"}, "about": "Man coverage with the middle linebacker free to read the passer."},
	"Cover 1 Lurk": {"cover": 1, "plays": "man", "corners": "press", "shell": "one", "for": [1.4, 0.6, 1.8, 0.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "man 9", "CB1": "man 8", "CB2": "man 10", "SS": "robber", "FS": "post"}, "about": "The extra cornerback takes the slot and the strong safety lurks in the middle."},
	"Cover 1 Twist": {"cover": 1, "plays": "man", "corners": "press", "shell": "one", "for": [0.8, 0.3, 1.4, 0.0], "jobs": {"LE": "rush 1.0", "NT": "rush 4.8", "MLB": "man 7", "LOLB": "man 5", "ROLB": "hook -", "CB1": "man 8", "CB2": "man 10", "SS": "man 9", "FS": "post"}, "about": "Man coverage while the strong end and his tackle change places on the rush."},
	# --- zone ---
	"Goal Line Zone": {"cover": 0, "plays": "zone", "corners": "press", "shell": "goal", "for": [0.0, 0.0, 0.0, 2.0], "jobs": {"MLB": "goal line 0", "LOLB": "goal line 6", "ROLB": "goal line -6", "CB1": "goal line -15", "SS": "goal line 9.5", "CB2": "goal line 15", "FS": "goal line -9.5"}, "about": "Seven across the goal line. The end line is the deep man."},
	"Cover 1 Zone Under": {"cover": 1, "plays": "zone", "corners": "press", "shell": "one", "for": [1.0, 0.8, 0.8, 0.0], "jobs": {"MLB": "middle", "LOLB": "curl +", "ROLB": "curl -", "CB1": "man 8", "SS": "flat +", "CB2": "man 10", "FS": "post"}, "about": "Corners on their men, zones inside, one safety deep."},
	"Cover 2 Zone": {"cover": 2, "plays": "zone", "corners": "squat", "shell": "two", "for": [2.4, 0.8, 1.6, 0.0], "jobs": {"MLB": "middle", "LOLB": "curl +", "ROLB": "curl -", "CB1": "flat -", "SS": "half +", "CB2": "flat +", "FS": "half -"}, "about": "Five short zones, two halves deep. Strong against short throws outside."},
	"Tampa 2": {"cover": 2, "plays": "zone", "corners": "squat", "shell": "two", "for": [1.2, 0.2, 2.0, 0.0], "jobs": {"MLB": "pole", "LOLB": "curl +", "ROLB": "curl -", "CB1": "flat -", "SS": "half +", "CB2": "flat +", "FS": "half -"}, "about": "Cover 2 with the middle linebacker running deep down the middle."},
	"Cover 3 Sky": {"cover": 3, "plays": "zone", "corners": "off", "shell": "one", "for": [3.0, 2.2, 1.6, 0.0], "jobs": {"MLB": "hook -", "LOLB": "hook +", "ROLB": "flat -", "CB1": "third -", "SS": "flat +", "CB2": "third +", "FS": "deep middle"}, "about": "Three deep, four under, the strong safety down against the run."},
	"Cover 3 Buzz": {"cover": 3, "plays": "zone", "corners": "off", "shell": "two", "for": [1.4, 0.8, 1.4, 0.0], "jobs": {"MLB": "hook -", "LOLB": "flat +", "ROLB": "flat -", "CB1": "third -", "SS": "hook +", "CB2": "third +", "FS": "deep middle"}, "about": "Looks like two deep, then the strong safety drops into the middle."},
	"Cover 3 Cloud": {"cover": 3, "plays": "zone", "corners": "squat", "shell": "two", "for": [0.9, 0.5, 0.9, 0.0], "jobs": {"MLB": "hook -", "LOLB": "hook +", "ROLB": "flat -", "CB1": "third -", "SS": "third +", "CB2": "flat +", "FS": "deep middle"}, "about": "The strong corner stays short and the safety goes deep behind him."},
	"Cover 4 Quarters": {"cover": 4, "plays": "zone", "corners": "off", "shell": "two", "for": [1.4, 0.3, 2.6, 0.0], "jobs": {"MLB": "middle", "LOLB": "flat +", "ROLB": "flat -", "CB1": "outside quarter -", "SS": "inside quarter +", "CB2": "outside quarter +", "FS": "inside quarter -"}, "about": "Four deep, three under. Hard to beat over the top."},
	"Cover 6": {"cover": 3, "plays": "zone", "corners": "off", "shell": "two", "for": [0.9, 0.2, 1.3, 0.0], "jobs": {"MLB": "middle", "LOLB": "flat +", "ROLB": "curl -", "CB1": "flat -", "SS": "inside quarter +", "CB2": "outside quarter +", "FS": "half -"}, "about": "Quarters on the strong side and a half on the weak one."},
	"Drop Eight": {"cover": 3, "plays": "zone", "corners": "off", "shell": "two", "for": [0.1, 0.0, 1.5, 0.0], "jobs": {"RE": "curl -", "MLB": "middle", "LOLB": "curl +", "ROLB": "flat -", "CB1": "third -", "SS": "flat +", "CB2": "third +", "FS": "deep middle"}, "about": "Only three come and eight cover."},
	"Prevent": {"cover": 3, "plays": "zone", "corners": "far", "shell": "far", "for": [0.0, 0.0, 0.25, 0.0], "late": true, "jobs": {"MLB": "middle", "LOLB": "curl +", "ROLB": "curl -", "CB1": "far third -", "SS": "far third +", "CB2": "curl +", "FS": "far middle"}, "about": "Everything stays in front of them. For the last seconds of a half."},
	"Cover 2 Invert": {"cover": 2, "plays": "zone", "corners": "off", "shell": "two", "for": [0.8, 0.3, 1.2, 0.0], "jobs": {"MLB": "middle", "LOLB": "curl +", "ROLB": "curl -", "CB1": "half -", "SS": "flat +", "CB2": "half +", "FS": "flat -"}, "about": "The corners go deep and the safeties come down into the flats."},
	"Cover 3 Weak": {"cover": 3, "plays": "zone", "corners": "off", "shell": "two", "for": [1.0, 0.6, 1.0, 0.0], "jobs": {"MLB": "hook +", "LOLB": "flat +", "ROLB": "hook -", "CB1": "third -", "SS": "deep middle", "CB2": "third +", "FS": "flat -"}, "about": "Three deep with the free safety coming down on the weak side."},
	"Cover 4 Palms": {"cover": 4, "plays": "match", "corners": "squat", "shell": "two", "for": [1.1, 0.3, 1.6, 0.0], "jobs": {"MLB": "middle", "LOLB": "curl +", "ROLB": "flat -", "CB1": "outside quarter -", "SS": "inside quarter +", "CB2": "outside quarter +", "FS": "inside quarter -"}, "about": "Quarters with short corners who jump the quick out."},
	"Cover 4 Drop": {"cover": 4, "plays": "zone", "corners": "far", "shell": "far", "for": [0.0, 0.0, 1.2, 0.0], "jobs": {"MLB": "pole", "LOLB": "curl +", "ROLB": "curl -", "CB1": "outside quarter -", "SS": "inside quarter +", "CB2": "outside quarter +", "FS": "inside quarter -"}, "about": "Everybody starts deep and keeps the first down in front of them."},
	"Cover 6 Weak": {"cover": 3, "plays": "zone", "corners": "off", "shell": "two", "for": [0.8, 0.2, 1.2, 0.0], "jobs": {"MLB": "middle", "LOLB": "curl +", "ROLB": "flat -", "CB1": "outside quarter -", "SS": "half +", "CB2": "flat +", "FS": "inside quarter -"}, "about": "Quarters on the weak side and a half on the strong one."},
	"Cover 3 Twist": {"cover": 3, "plays": "zone", "corners": "off", "shell": "one", "for": [0.7, 0.3, 1.3, 0.0], "jobs": {"DT": "rush -4.6", "RE": "rush -1.0", "MLB": "hook -", "LOLB": "hook +", "ROLB": "flat -", "CB1": "third -", "SS": "flat +", "CB2": "third +", "FS": "deep middle"}, "about": "Three deep while the weak end loops inside behind his tackle."},
	# --- goal line ---
	"Goal Line Man": {"cover": 0, "plays": "man", "corners": "press", "shell": "goal", "goal": true, "for": [0.0, 0.0, 0.0, 4.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "goal line -3", "CB1": "man 8", "SS": "goal line 4", "CB2": "man 10", "FS": "man 9"}, "about": "Everybody up, a man for every receiver."},
	"Goal Line Pinch": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "goal", "goal": true, "for": [0.0, 1.0, 0.0, 3.0], "jobs": {"LE": "rush 3.0", "RE": "rush -3.0", "MLB": "rush 0.0", "LOLB": "man 5", "ROLB": "man 7", "CB1": "man 8", "SS": "rush 6.0", "CB2": "man 10", "FS": "man 9"}, "about": "Everybody dives inside to stop the short run."},
	"Goal Line Edges": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "goal", "goal": true, "for": [0.0, 0.4, 0.0, 2.0], "jobs": {"MLB": "man 7", "LOLB": "rush 6.5", "ROLB": "rush -6.5", "CB1": "man 8", "SS": "man 5", "CB2": "man 10", "FS": "man 9"}, "about": "Both outside linebackers come round the corner."},
	"Goal Line Plug": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "goal", "goal": true, "for": [0.0, 1.0, 0.0, 2.4], "jobs": {"LE": "rush 4.0", "RE": "rush -4.0", "MLB": "rush 0.0", "LOLB": "man 5", "ROLB": "rush -2.0", "CB1": "man 8", "SS": "man 7", "CB2": "man 10", "FS": "man 9"}, "about": "Two linebackers fill the middle, the ends stay wide."},
	"Goal Line Strong": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "goal", "goal": true, "for": [0.0, 0.6, 0.0, 1.8], "jobs": {"LE": "rush 2.0", "MLB": "rush 3.6", "LOLB": "rush 6.6", "ROLB": "man 7", "CB1": "man 8", "SS": "man 5", "CB2": "man 10", "FS": "man 9"}, "about": "Everything comes from the tight end's side."},
	"Goal Line Weak": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "goal", "goal": true, "for": [0.0, 0.6, 0.0, 1.6], "jobs": {"RE": "rush -2.0", "MLB": "rush -3.6", "LOLB": "man 5", "ROLB": "rush -6.6", "CB1": "man 8", "SS": "man 7", "CB2": "man 10", "FS": "man 9"}, "about": "Everything comes from the weak side."},
	"Goal Line Zone Edge": {"cover": 0, "plays": "zone", "blitz": true, "corners": "press", "shell": "goal", "goal": true, "for": [0.0, 0.0, 0.0, 1.6], "jobs": {"MLB": "goal line 2", "LOLB": "goal line 7", "ROLB": "rush -6.5", "CB1": "goal line -14", "SS": "goal line 10.5", "CB2": "goal line 15", "FS": "goal line -6"}, "about": "Zone at the goal line with a linebacker round the weak edge."},
	# --- man blitzes ---
	"Mike A-Gap": {"cover": 1, "plays": "man", "blitz": true, "corners": "press", "shell": "one", "for": [2.0, 2.0, 1.6, 1.0], "jobs": {"MLB": "rush 0.3", "LOLB": "man 5", "ROLB": "man 7", "CB1": "man 8", "SS": "man 9", "CB2": "man 10", "FS": "post"}, "about": "The middle linebacker comes straight up the middle."},
	"Will Edge": {"cover": 1, "plays": "man", "blitz": true, "corners": "off", "shell": "one", "for": [2.0, 1.0, 2.0, 0.0], "jobs": {"RE": "rush -2.5", "MLB": "man 7", "LOLB": "man 5", "ROLB": "rush -6.5", "CB1": "man 8", "SS": "man 9", "CB2": "man 10", "FS": "post"}, "about": "The end goes inside and the weak linebacker comes round him."},
	"Double A-Gap": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "none", "for": [0.5, 0.5, 1.6, 0.5], "jobs": {"NT": "rush 2.5", "DT": "rush -2.5", "MLB": "rush 0.7", "LOLB": "man 7", "ROLB": "rush -0.7", "CB1": "man 8", "SS": "man 5", "CB2": "man 10", "FS": "man 9"}, "about": "Two linebackers through both gaps beside the center."},
	"Cat Corner": {"cover": 0, "plays": "man", "blitz": true, "corners": "off", "shell": "one", "for": [0.6, 0.3, 0.9, 0.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "hook -", "CB1": "rush -8.0", "SS": "man 9", "CB2": "man 10", "FS": "man 8"}, "about": "The weak corner comes off the edge and the safety takes his man."},
	"Safety Edge": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "one", "for": [0.8, 1.4, 0.6, 1.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "hook -", "CB1": "man 8", "SS": "rush 7.0", "CB2": "man 10", "FS": "man 9"}, "about": "The strong safety comes off the edge."},
	"Engage Eight": {"cover": 0, "plays": "man", "blitz": true, "corners": "off", "shell": "none", "for": [0.1, 0.2, 0.6, 0.4], "jobs": {"MLB": "rush 0.3", "LOLB": "rush 6.5", "ROLB": "rush -6.5", "CB1": "man 8", "SS": "rush 2.6", "CB2": "man 10", "FS": "man 9"}, "about": "Eight come. Somebody will be open if they don't get there."},
	"Mike B-Gap": {"cover": 1, "plays": "man", "blitz": true, "corners": "press", "shell": "one", "for": [1.2, 1.6, 1.0, 0.5], "jobs": {"MLB": "rush 2.8", "LOLB": "man 5", "ROLB": "man 7", "CB1": "man 8", "CB2": "man 10", "SS": "man 9", "FS": "post"}, "about": "The middle linebacker comes between guard and tackle."},
	"Will B-Gap": {"cover": 1, "plays": "man", "blitz": true, "corners": "press", "shell": "one", "for": [1.2, 1.4, 1.2, 0.5], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "rush -2.6", "CB1": "man 8", "CB2": "man 10", "SS": "man 9", "FS": "post"}, "about": "The weak linebacker comes between guard and tackle."},
	"Sam Strong": {"cover": 0, "plays": "man", "blitz": true, "corners": "off", "shell": "one", "for": [0.9, 1.0, 0.9, 0.6], "jobs": {"MLB": "man 7", "LOLB": "rush 6.8", "ROLB": "hook -", "CB1": "man 8", "CB2": "man 10", "SS": "man 5", "FS": "man 9"}, "about": "The strong linebacker comes off the edge and the safety takes the tight end."},
	"Cross Dog": {"cover": 1, "plays": "man", "blitz": true, "corners": "press", "shell": "one", "for": [1.0, 1.2, 1.2, 0.6], "jobs": {"MLB": "rush -2.6", "LOLB": "man 5", "ROLB": "rush 0.4", "CB1": "man 8", "CB2": "man 10", "SS": "man 9", "FS": "post"}, "about": "Two linebackers cross and come through each other's gap. The back is left to whoever is free."},
	"Nickel Edge": {"cover": 1, "plays": "man", "blitz": true, "corners": "off", "shell": "one", "for": [1.3, 0.5, 1.8, 0.0], "jobs": {"MLB": "man 7", "LOLB": "man 5", "ROLB": "rush -7.5", "CB1": "man 8", "CB2": "man 10", "SS": "man 9", "FS": "post"}, "about": "The extra cornerback comes off the slot."},
	"Strong Overload": {"cover": 0, "plays": "man", "blitz": true, "corners": "press", "shell": "none", "for": [0.2, 0.2, 1.0, 0.0], "jobs": {"LE": "rush 2.6", "MLB": "rush 4.0", "LOLB": "rush 7.0", "ROLB": "man 7", "CB1": "man 8", "CB2": "man 10", "SS": "man 5", "FS": "man 9"}, "about": "Three come round the strong side, and everybody else has a man."},
	# --- zone blitzes ---
	"Fire Zone Sam": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "one", "for": [2.0, 1.4, 2.0, 0.0], "jobs": {"RE": "hook -", "LE": "rush 3.0", "MLB": "rush -2.6", "LOLB": "rush 6.5", "ROLB": "flat -", "CB1": "third -", "SS": "curl +", "CB2": "third +", "FS": "deep middle"}, "about": "Two linebackers come, the weak end drops, three deep."},
	"Fire Zone Will": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "one", "for": [1.6, 1.0, 1.8, 0.0], "jobs": {"LE": "flat +", "RE": "rush -3.0", "MLB": "rush 2.6", "LOLB": "hook +", "ROLB": "rush -6.5", "CB1": "third -", "SS": "hook -", "CB2": "third +", "FS": "deep middle"}, "about": "The same from the weak side: the strong end drops out."},
	"Fire Zone Corner": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "two", "for": [0.8, 0.5, 1.0, 0.0], "jobs": {"RE": "rush -2.6", "MLB": "middle", "LOLB": "flat +", "ROLB": "curl -", "CB1": "rush -7.5", "SS": "deep middle", "CB2": "third +", "FS": "third -"}, "about": "A corner comes and the safety behind him takes his third."},
	"Fire Zone Safety": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "one", "for": [1.2, 1.4, 1.0, 0.0], "jobs": {"MLB": "middle", "LOLB": "flat +", "ROLB": "flat -", "CB1": "third -", "SS": "rush 6.8", "CB2": "third +", "FS": "deep middle"}, "about": "The strong safety comes, three stay deep."},
	"Fire Zone Cross": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "one", "for": [1.1, 0.9, 1.4, 0.0], "jobs": {"LE": "flat +", "MLB": "rush -2.6", "LOLB": "hook +", "ROLB": "rush 0.5", "CB1": "third -", "SS": "hook -", "CB2": "third +", "FS": "deep middle"}, "about": "The inside linebackers cross, the strong end drops."},
	"Fire Zone Nickel": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "two", "for": [1.3, 0.5, 1.8, 0.0], "jobs": {"LE": "hook +", "MLB": "rush 2.6", "LOLB": "flat +", "ROLB": "rush -7.5", "CB1": "third -", "SS": "deep middle", "CB2": "third +", "FS": "flat -"}, "about": "The slot corner and the middle linebacker come, three deep behind them."},
	"Cover 2 Sam Blitz": {"cover": 2, "plays": "zone", "blitz": true, "corners": "squat", "shell": "two", "for": [0.9, 0.8, 1.0, 0.0], "jobs": {"MLB": "hook +", "LOLB": "rush 6.6", "ROLB": "hook -", "CB1": "flat -", "SS": "half +", "CB2": "flat +", "FS": "half -"}, "about": "The strong linebacker comes with two safeties deep."},
	"Cover 2 Nickel Blitz": {"cover": 2, "plays": "zone", "blitz": true, "corners": "squat", "shell": "two", "for": [0.8, 0.3, 1.2, 0.0], "jobs": {"MLB": "hook -", "LOLB": "hook +", "ROLB": "rush -7.0", "CB1": "flat -", "SS": "half +", "CB2": "flat +", "FS": "half -"}, "about": "The slot corner comes with two safeties deep."},
	"Cover 4 Mike Blitz": {"cover": 4, "plays": "zone", "blitz": true, "corners": "off", "shell": "two", "for": [0.8, 0.4, 1.2, 0.0], "jobs": {"MLB": "rush 0.3", "LOLB": "curl +", "ROLB": "curl -", "CB1": "outside quarter -", "SS": "inside quarter +", "CB2": "outside quarter +", "FS": "inside quarter -"}, "about": "Five come and four stay deep."},
	"Simulated Edge": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "two", "for": [0.9, 0.4, 1.3, 0.0], "jobs": {"LE": "hook +", "MLB": "hook -", "LOLB": "rush 6.8", "ROLB": "flat -", "CB1": "third -", "SS": "flat +", "CB2": "third +", "FS": "deep middle"}, "about": "Only four come, but one of them is a linebacker and the end drops."},
	"Cover 2 Mike Blitz": {"cover": 2, "plays": "zone", "blitz": true, "corners": "squat", "shell": "two", "for": [1.2, 0.8, 1.6, 0.0], "jobs": {"MLB": "rush 0.3", "LOLB": "hook +", "ROLB": "hook -", "CB1": "flat -", "SS": "half +", "CB2": "flat +", "FS": "half -"}, "about": "The middle linebacker comes with two safeties deep."},
	"Overload Zone": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "two", "for": [0.6, 0.4, 1.2, 0.0], "jobs": {"LE": "rush 2.6", "NT": "rush -0.5", "RE": "flat -", "MLB": "hook +", "LOLB": "rush 5.2", "ROLB": "hook -", "CB1": "third -", "SS": "rush 7.5", "CB2": "third +", "FS": "deep middle"}, "about": "More come from the strong side than can be blocked there."},
	"Simulated A-Gap": {"cover": 3, "plays": "zone", "blitz": true, "corners": "off", "shell": "two", "for": [1.0, 0.5, 1.6, 0.0], "jobs": {"RE": "flat -", "MLB": "rush 0.3", "LOLB": "flat +", "ROLB": "hook -", "CB1": "third -", "SS": "hook +", "CB2": "third +", "FS": "deep middle"}, "about": "Looks like a blitz, but only four come: an end drops instead."}}


## Every call by its name.
static var CALLS := _all()


static func _all() -> Dictionary:
	var made := {}
	for front: String in BOOK:
		for idea: String in BOOK[front]:
			made[idea if front == "Goal Line" else front + " " + idea] = {"front": front, "idea": idea}
	return made


static func idea(name: String) -> Dictionary:
	return IDEAS[CALLS[name]["idea"]]


static func front(name: String) -> Dictionary:
	return FRONTS[CALLS[name]["front"]]


## Who of a roster plays in this call, place by place.
static func people(name: String) -> Array:
	var swaps: Dictionary = front(name).get("men", {})
	var usual := {"NT": "DT", "CB1": "CB", "CB2": "CB"}
	var made := []
	for place: String in PLACES:
		made.append(swaps.get(place, usual.get(place, place)))
	return made


## What the situation is: 0 an ordinary down, 1 a short one, 2 a long one, 3 at the goal line.
static func situation(down: int, need: int, to_go: int) -> int:
	return 3 if to_go <= 3 else 1 if need <= 2 else 2 if down == 3 and need >= 6 or need >= 13 else 0


## A call for the situation, with `roll` from 0 to 1. `alone` and `comes` say what the defense wants to play: 1 yes, 0 no, -1 either.
## `wide` is whether the offense has come out with its receivers spread. `book` has the calls a coordinator knows and how much he likes each
## of them; empty is all of them alike.
static func pick(roll: float, where: int, alone := -1, comes := -1, late := false, wide := false, book := {}) -> String:
	var sum := 0.0
	var open: Array[String] = []
	var much := PackedFloat32Array()
	for name: String in (book if book else CALLS):
		var its := idea(name)
		if alone >= 0 and (its["plays"] != "zone") != (alone == 1) or comes >= 0 and its.get("blitz", false) != (comes == 1):
			continue
		var often := often(name, where, late, wide) * float(book.get(name, 1.0))
		if often > 0.0:
			open.append(name)
			much.append(often)
			sum += often
	if open.is_empty():
		return pick(roll, where, -1, comes, late, wide, book) if alone >= 0 else pick(roll, 0, -1, -1, false, false, book if comes >= 0 else {})
	roll *= sum
	for k in open.size():
		roll -= much[k]
		if roll <= 0.0:
			return open[k]
	return open[-1]


## How often everybody calls it there.
static func often(name: String, where: int, late := false, wide := false) -> float:
	var its := idea(name)
	var from := front(name)
	return (its["for"][where] as float) * (from["for"][where] as float) * (float(from["spread"]) if wide else 1.0) * (30.0 if late and its.has("late") else 1.0)


static func job(name: String, place: int) -> String:
	var its: Dictionary = idea(name)["jobs"]
	if its.has(PLACES[place]):
		return its[PLACES[place]]
	return "rush %.1f" % front(name)["come"][place] if place < 4 else "hook +"


## How many come.
static func rushers(name: String) -> int:
	var many := 0
	for k in 11:
		many += int(job(name, k).begins_with("rush"))
	return many


## Where somebody with this zone stands, in yards: [how deep, how far to the side, how wide, whether it is a deep one].
static func zone(its: String) -> Array:
	var cut := its.rfind(" ")
	var end := its.substr(cut + 1)
	var name := its
	var side := 0.0
	if end in ["+", "-"] or end.is_valid_float():
		name = its.substr(0, cut)
		side = 1.0 if end == "+" else -1.0 if end == "-" else 0.0
	var made: Array = (ZONES[name] as Array).duplicate()
	made[1] = float(end) if name == "goal line" else made[1] * side if side != 0.0 else made[1]
	return made
