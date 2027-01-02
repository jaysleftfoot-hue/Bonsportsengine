class_name Credits
extends RefCounted
## Whose recordings the game uses. The same list is in sounds/CREDITS.txt, for when the sounds are used somewhere else.
## The ones with CC BY have to be named wherever the game goes; CC0 ones do not, but are named all the same.

const FILE := "res://assets/hockey/pro/sounds/CREDITS.txt"
const BY := "CC BY 4.0"
const BY_LINK := "https://creativecommons.org/licenses/by/4.0/"
const ZERO := "CC0 1.0"
const ZERO_LINK := "https://creativecommons.org/publicdomain/zero/1.0/"

## Title, who made it, its number on freesound.org, the license, and the sounds in the game that were cut from it.
const SOUNDS: Array[Array] = [
	["Ice Hockey Sound Library_Chip off Glass", "AudioAlchemyDesigns", 826195, BY, "glass"],
	["Ice Hockey Sound Library_LR Strides with stop", "AudioAlchemyDesigns", 826196, BY, "stop, stride"],
	["Ice Hockey Sound Library_Post2", "AudioAlchemyDesigns", 826197, BY, "post"],
	["Ice Hockey Sound Library_Slapshot2", "AudioAlchemyDesigns", 826198, BY, "slap"],
	["Ice Hockey Sound Library_Stick Handles", "AudioAlchemyDesigns", 826199, BY, "tap, pass, ice"],
	["Ice Hockey Sound Library_Wrist Shot", "AudioAlchemyDesigns", 826200, BY, "wrist"],
	["Ice Hockey Sound Library_Sharp Turn", "AudioAlchemyDesigns", 826202, BY, "stop, glide"],
	["Jääkiekko, ottelu / Ice hockey, match in the ice stadium, Finland - US", "YleArkisto", 361436, BY, "buzzer"],
	["nash point foghorn", "odilonmarcenaro", 234681, BY, "goal/lighthouse"],
	["LK_LocoSound_GE_CM20EMP_K5LA_LongHorn_Sample_v1.0", "LK_LocoSound", 866941, BY, "goal/freight"],
	["Bus Truck Horn Blast (wav)", "DominikBraun", 504565, BY, "goal/motor"],
	["Distant Freight Train Horn No Background Noise", "WeenyBeany", 788420, BY, "goal/prairie"],
	["ships horn.WAV", "inchadney", 157284, BY, "goal/rig"],
	["Cruise Ship Horn, 3 Short Blasts, MS Ambience, Tilbury Docks - Stereo", "Hear_it_use_it", 849648, BY, "goal/docks"],
	["siren.WAV", "inchadney", 135825, BY, "goal/cannon"],
	["Hockey - Huge Body Check Hit Into Boards", "producerdan", 161996, ZERO, "crunch, hit"],
	["Ice Hockey Practice round", "simonlabelle", 416981, ZERO, "clash, boards, pass, crunch"],
	["Hockey game_behind goal_wide_1.wav", "fi2lcallpeace", 542621, ZERO, "clash, boards"],
	["Hockey game_behind goal_wide_2.wav", "fi2lcallpeace", 542620, ZERO, "clash, boards, pass"],
	["Skates on Ice.wav", "Rehanjo", 593623, ZERO, "stride, stop, glide, fall"],
	["Ice Skating.wav", "Santi171", 655958, ZERO, "stride, glide"],
	["Referee whistle blow, gymnasium.wav", "SpliceSound", 218318, ZERO, "whistle"],
	["Referee whistle sound.wav", "Rosa-Orenes256", 538422, ZERO, "whistle"],
	["Rogers Arena - NHL game atmosphere", "SEF7", 706497, ZERO, "crowd"],
	["Crowd reaction at ice hockey match", "icmusic", 268932, ZERO, "ooh"],
	["Crowd Cheering", "SoundBiterSFX", 730908, ZERO, "cheer"],
	["Crowd Ooohs and Ahhhs in Excitement", "noah0189", 264499, ZERO, "ooh"],
	["CRWDReac_Crowd Sigh In Disappointment_ShaneVincent_GSC24_XY-AKG214-96k.wav", "ShangusBurger", 763880, ZERO, "groan"],
	["AF Crowd Boo Hiss Nat end .wav", "mglennsound", 678539, ZERO, "boo"],
	["~100 People Crowd Applause", "SykerOfficial", 707871, ZERO, "applause"],
	["catching a baseball glove", "Luisa_Sanchez", 816984, ZERO, "glove"],
	["Catching a baseball glove", "Luisa_Sanchez", 813394, ZERO, "glove"],
	["Glove Catch 1 FF014.aif", "martinimeniscus", 164499, ZERO, "glove"],
	["Loud Pillow Hit 2.wav", "saturdaysoundguy", 388035, ZERO, "pads, hit"],
	["Pillow Punch", "JoyDreamerJourney", 190396, ZERO, "pads, hit"],
	["Pillow Smash.mp3", "daymonjlong", 344669, ZERO, "pads, hit"],
	["soccer net", "Luisa_Sanchez", 816989, ZERO, "net"],
	["Soccer net", "Luisa_Sanchez", 813410, ZERO, "net"],
	["bodyfall gym mat light impact pad.flac", "kyles", 637241, ZERO, "fall"],
	["Bodyfall", "magnuswaker", 614064, ZERO, "fall"],
	["Hockey arena goal horn with crowd applause", "SEF7", 702099, ZERO, "goal/vancouver"],
	["New York Islanders Score Goal, December 2011", "the_toilet_guy", 580524, ZERO, "goal/islanders"],
	["Cruise ship horn harbour Saint John 191003.flac", "TRP", 573826, ZERO, "goal/harbour"],
	["Cruise Ship Horn, 3x", "Kinoton", 352374, ZERO, "goal/cruise"],
	["steam-train-whistle.wav", "gadzooks", 188240, ZERO, "goal/foundry"],
	["Cruise ship fog horn", "Lord_Tarkus", 777497, ZERO, "goal/gulf"],
	["Train Horn 70 (Clean).mp3", "FunWithSound", 591874, ZERO, "goal/express"],
	["queen-mary-2_NY-3.wav", "skitchscharff", 252866, ZERO, "goal/queen"],
	["Boat Horn", "felix.blume", 162350, ZERO, "goal/privateer"],
	["Ship Horn", "germboss", 726544, ZERO, "goal/ironclad"],
	["Truck_horns.aif", "ikbenraar", 570603, ZERO, "goal/trucks"],
	["airhorn.wav", "guitarguy1985", 64476, ZERO, "goal/air"],
	["GO Transit K5CA-LS emergency horn sound", "chungus43A", 783763, ZERO, "goal/commuter"],
	["foghorn.wav", "tec_studio", 99630, ZERO, "goal/lake"],
	["Deep Horn", "Vendarro", 328541, ZERO, "goal/juggernaut"],
	["foghorn.WAV", "phonoflora", 500146, ZERO, "goal/summit"],
	["fog horn sample(dry).wav", "kathol", 37914, ZERO, "goal/falcon"],
	["foghorn.mp3", "mlppeace", 371290, ZERO, "goal/aurora"],
	["Boat Horn", "PearceWilsonKing", 346108, ZERO, "goal/foothills"],
	["Cruise ship foghorn", "TomOstepop", 673668, ZERO, "goal/voyageur"],
	["Industrial Air Horn", "mcpable", 131930, ZERO, "goal/mile_high"],
	["Fog Horn", "qubodup", 181949, ZERO, "goal/norse"],
	["P&O Arcadia Ships Horn - Evening Departure from Cozumel. Mexico.wav", "T David Pattison", 208891, ZERO, "goal/surge"],
	["Loud truck horn in front of a tent jail prison with traffic circulation recorded in Texas", "felix.blume", 667749, ZERO, "goal/desert"],
	["Steam Whistle.mp3", "Bidone", 71778, ZERO, "goal/gold_rush"],
	["Ship Horn.mp3", "Grotelue", 64601, ZERO, "goal/sound"],
	["Ship Horn - Fog Horn - Cruise Ship Grand Princess", "coalcon", 636075, ZERO, "goal/pacific"],
	["Boat Horn.aif", "devy32", 441223, ZERO, "goal/neon"],
	["ship horn very close", "tierrafilm", 420716, ZERO, "goal/niagara"],
	["Ocean Cruise Liner Ship", "TiredHippo", 317386, ZERO, "goal/glades"],
	["Foghorn", "Qvantor", 882934, ZERO, "goal/cape"],
	["Staten Island Ferry Horn (Close).mp3", "nathanvladimirovich", 261847, ZERO, "goal/ferry"],
]


static func text() -> String:
	var lines: Array[String] = [
		"SOUND CREDITS",
		"",
		"Recordings from freesound.org, used in Bon Sports: Pro Hockey Manager. All were changed: cut, mixed, and made louder, softer, higher or lower.",
		"The people who made them have nothing to do with this game and do not endorse it.",
	]
	for license: Array in [[BY, BY_LINK, "Must be credited"], [ZERO, ZERO_LINK, "No credit needed, with thanks"]]:
		lines.append_array(["", "%s: %s" % [license[2], license[0]], license[1], ""])
		for sound: Array in SOUNDS:
			if sound[3] == license[0]:
				lines.append("\"%s\" by %s" % [sound[0], sound[1]])
				lines.append("    https://freesound.org/s/%d/  (%s)" % [sound[2], sound[4]])
	lines.append_array(["", "Every other sound was made for this game.", ""])
	return "\n".join(lines)


static func show(parent: Node, on_close: Callable) -> void:
	var box := UiKit.panel(UiKit.scroll(parent), "Sound credits")
	UiKit.main_button(UiKit.row(box, 6), "Back to settings", on_close)
	for line: String in text().split("\n").slice(2):
		UiKit.paragraph(box, line, UiKit.SMALL)
