class_name GloveStyle
extends RefCounted
## What a baseball player's glove looks like: leather, palm, laces, trim, web and maker. Like his batting stance it is made up
## once, goes with him from college to the pros, into saves, draft classes and roster files, and nothing in a game asks for it.
## Only on the day he is drafted may he change it, once.
##
## It is kept as a short word, "G1" and a digit or letter for each of FIELDS.

const MARK := "G1"
const SIGNS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## "" is the color of his team, as dark as leather.
const LEATHERS: Array = [["Tan", "a06a35"], ["Chestnut", "7a421f"], ["Mahogany", "5a2c18"], ["Chocolate", "3d271a"], ["Black", "1a1919"], ["Blonde", "bd9560"], ["Navy", "18264b"], ["Cherry", "6a1a1b"], ["Gray", "56585b"], ["Team color", ""]]
const PALMS: Array = [["Same leather", "same"], ["Tan", "9a6534"], ["Blonde", "b58d5a"], ["Chestnut", "70391c"], ["Black", "1f1d1c"], ["Camel", "a87a48"]]
const LACES: Array = [["Same leather", "same"], ["Tan", "b0814c"], ["Blonde", "d0b488"], ["Black", "191716"], ["Brown", "3a2416"], ["White", "d8d4ca"], ["Red", "99211c"], ["Team color", ""]]
const TRIMS: Array = [["Black", "151211"], ["Brown", "2f1d12"], ["Tan", "a3743f"], ["Blonde", "c9ab7b"], ["White", "cfcbc2"], ["Red", "8f201b"], ["Team color", ""]]
const WEBS: Array = [["Usual", ""], ["H web", "h"], ["Single post", "post"], ["Closed", "closed"], ["Trapeze", "trapeze"]]
## The companies of the college basketball game, and two that only know baseball. In the order of watch/assets/gloves/label.png.
const MAKERS: Array = [["BRAWLINGS", "THE FINEST IN THE BRAWL."], ["WILLSOON", "WILL ARRIVE SOON."], ["YIKES", "JUST DO IT LATER."], ["ADIDN'T", "IMPOSSIBLE IS PROBABLY RIGHT."], ["UNDER ACHIEVER", "I WILL. PROBABLY."], ["NO BALANCE", "FEARLESSLY BEIGE."]]
const FIELDS: Array = [["Leather", LEATHERS], ["Palm", PALMS], ["Laces", LACES], ["Trim", TRIMS], ["Web", WEBS], ["Brand", MAKERS]]
## How often who is drafted wears another one from then on.
const SWITCHES := 0.42


static func make(luck: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	var said: Array[int] = [0, 0, 0, 0, 0, 0]
	said[0] = rng.rand_weighted(PackedFloat32Array([1.5, 1.5, 0.9, 1.1, 1.9, 0.9, 0.5, 0.35, 0.3, 0.8]))
	var dark := said[0] in [3, 4, 6, 7, 8, 9]
	# Most gloves are one leather all through. Of the dark ones many have a light palm.
	if rng.randf() < (0.42 if dark else 0.16):
		said[1] = rng.rand_weighted(PackedFloat32Array([0.0, 1.2, 1.1, 0.5 if dark else 0.8, 0.2 if dark else 0.7, 1.0]))
	var loud := rng.randf()
	if loud < 0.42:
		said[2] = 0
	elif loud < 0.80:
		said[2] = rng.rand_weighted(PackedFloat32Array([0.0, 1.0, 0.9, 0.3 if dark else 1.2, 0.4 if dark else 1.0]))
	else:
		said[2] = [5, 6, 7, 7][rng.randi() % 4]
	said[3] = (said[2] - 1 if said[2] in [5, 6, 7] and rng.randf() < 0.7 else rng.rand_weighted(PackedFloat32Array([1.6, 1.0, 0.4, 0.4])))
	said[4] = 0 if rng.randf() < 0.55 else rng.randi_range(1, 4)
	said[5] = rng.rand_weighted(PackedFloat32Array([3.0, 2.2, 1.3, 0.6, 0.8, 0.8]))
	return word(said)


## For a man of this game. Nothing of the world's own luck is used up for it.
static func of(man: Man) -> String:
	return make(hash("glove %d %s %s %s" % [man.id, man.first, man.last, man.town]))


static func settle(man: Man) -> void:
	if not good(man.glove):
		man.glove = of(man)


## The day he is drafted: some take the chance, or the money, to wear something new. Everybody else keeps his college glove.
static func drafted(man: Man) -> void:
	settle(man)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("drafted %d %s %s %s" % [man.id, man.first, man.last, man.town])
	if rng.randf() < SWITCHES:
		var was := man.glove
		while man.glove == was:
			man.glove = make(rng.randi())


static func word(said: Array) -> String:
	var made := MARK
	for i in FIELDS.size():
		made += SIGNS[clampi(said[i], 0, (FIELDS[i][1] as Array).size() - 1)]
	return made


static func good(text: String) -> bool:
	if text.length() != MARK.length() + FIELDS.size() or not text.begins_with(MARK):
		return false
	for i in FIELDS.size():
		var at := SIGNS.find(text[MARK.length() + i])
		if at < 0 or at >= (FIELDS[i][1] as Array).size():
			return false
	return true


static func read(text: String) -> Array[int]:
	var said: Array[int] = []
	for i in FIELDS.size():
		said.append(SIGNS.find(text[MARK.length() + i]))
	return said


static func with(text: String, field: int, to: int) -> String:
	var said := read(text)
	said[field] = posmod(to, (FIELDS[field][1] as Array).size())
	return word(said)


## "Black BRAWLINGS, tan palm, red laces"
static func words(text: String) -> String:
	var said := read(text)
	var made := "%s %s" % [LEATHERS[said[0]][0], MAKERS[said[5]][0]]
	if said[1] > 0 and PALMS[said[1]][0] != LEATHERS[said[0]][0]:
		made += ", %s palm" % str(PALMS[said[1]][0]).to_lower()
	if said[2] > 0 and LACES[said[2]][0] != LEATHERS[said[0]][0]:
		made += ", %s laces" % str(LACES[said[2]][0]).to_lower()
	return made


## [leather, palm, laces, trim] for the picture. team: the color of his club.
static func colors(text: String, team: Color) -> Array[Color]:
	var said := read(text)
	var hide := Color.from_hsv(team.h, minf(team.s, 0.82), clampf(team.v * 0.55, 0.13, 0.42))
	var made: Array[Color] = []
	for i in 4:
		var says: String = FIELDS[i][1][said[i]][1]
		var color := hide if says == "" else (made[0] if says == "same" else Color(says))
		if says == "" and i >= 2:
			color = team if team.get_luminance() > 0.03 else Color("2a2a2c")
		if says == "same" and i == 2:
			color = made[0].lightened(0.06) if made[0].get_luminance() < 0.03 else made[0].darkened(0.10)
		made.append(color)
	return made
