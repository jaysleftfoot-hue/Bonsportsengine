class_name EmblemPicture
extends RefCounted
## A club's emblem as a picture, for the TV graphics. It is the one that Emblem draws, or the logo from a mod.

const SIZE := 128.0

static var _made := {}


static func of(club: Club, sport: String) -> Texture2D:
	var own := Mods.logo(club)
	if own:
		return own
	var look := Look.worn()
	var letters: Font = look.crest if look.crest else (look.head_tilted if club.badge % 2 == 0 else look.head)
	var key := "%s/%s/%d/%s/%s/%d" % [sport, Emblem.letters(club), club.badge, club.primary.to_html(), club.secondary.to_html(), letters.get_instance_id()]
	if not _made.has(key):
		_made[key] = DPITexture.create_from_string(_svg(club, sport, letters))
	return _made[key]


static func _svg(club: Club, sport: String, font: Font) -> String:
	var main := club.primary
	var second := club.secondary
	var edge := Color("f4f3ee") if Look.contrast(main, Color("15171b")) < 2.2 or second.get_luminance() < 0.2 else second
	var half := SIZE / 2.0
	var all := ""
	for layer: Array in [[1.0, edge], [0.90, main if edge == second else second], [0.82, main]]:
		var points := ""
		for p in Emblem._shape(club.badge, sport):
			points += "%.2f,%.2f " % [half + p.x * half * 0.98 * layer[0], half + p.y * half * 0.98 * layer[0]]
		all += "<polygon points='%s' fill='#%s'/>" % [points, (layer[1] as Color).to_html(false)]
	if club.badge in [0, 3] and sport != Sport.FOOTBALL:
		# Stitches, or the seams of a ball.
		var ball := sport == Sport.BASEBALL
		var far := SIZE * (0.255 if ball else 0.30)
		var open := 0.85 if ball else PI / 2.0 - 0.42
		for side: float in [-1.0, 1.0]:
			var middle := Vector2(half + side * SIZE * 0.52, half)
			var a := middle + Vector2(-side * cos(open), -sin(open)) * far
			var b := middle + Vector2(-side * cos(open), sin(open)) * far
			all += "<path d='M%.2f %.2fA%.2f %.2f 0 0 %d %.2f %.2f' fill='none' stroke='#%s' stroke-opacity='%.2f' stroke-width='%.2f'/>" % [a.x, a.y, far, far, 0 if side > 0 else 1, b.x, b.y, edge.to_html(false), 0.85 if ball else 0.5, SIZE * 0.02]
	# The letters, next to each other as the font sets them.
	var words := Emblem.letters(club)
	var tall := roundi(SIZE * (0.62 if words.length() == 1 else 0.44) * (1.12 if sport == Sport.BASEBALL else 0.86))
	var x := half - font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x / 2.0 - SIZE * 0.005
	var paper := second if Look.contrast(second, main) > 2.6 else Color("f4f3ee")
	var rim := main.darkened(0.55) if Look.contrast(paper, main.darkened(0.55)) > 2.0 else Color.WHITE
	var paths := ""
	for letter in words:
		var wide := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
		# Capitals are about seven tenths as high as the font.
		var area := Rect2(x + wide * 0.05, half + tall * 0.35 - tall * 0.70, wide * 0.90, tall * 0.70)
		paths += "<path d='%s'/>" % BseNetworkMark.outline(font, letter, area)
		x += wide
	all += "<g fill='#%s' stroke='#%s' stroke-width='%.2f' stroke-linejoin='round'>%s</g><g fill='#%s'>%s</g>" % [rim.to_html(false), rim.to_html(false), SIZE * 0.07, paths, paper.to_html(false), paths]
	return "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 %d %d'>%s</svg>" % [SIZE, SIZE, SIZE, SIZE, all]
