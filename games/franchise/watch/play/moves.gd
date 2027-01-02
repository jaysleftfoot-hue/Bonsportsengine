class_name BallMoves
extends RefCounted
## What the players on a ball field do, as poses at moments. Everything is for a right-hander and mirrored for a left-hander.
## Moment 0 is when the ball is let go, hit or caught, so that the game can say when that has to happen.

## Recorded, and played as what a pitcher's body aims for.
const PITCH := "res://watch/play/clips/pitch.json"
## Who throws from three quarters or from the side has another one: a short kick, and the arm comes round lower.
const THROW := "res://watch/play/clips/throw.json"
const PITCH_LOW := "res://watch/play/clips/pitch_low.json"
## Two swings: with a stride, and from both feet.
const SWINGS := ["res://watch/play/clips/swing.json", "res://watch/play/clips/swing_still.json"]
## How far a man has moved on when the move is over.
const TRAVEL := {"pitch": Vector3(0, 0, 1.40), "throw": Vector3(0, 0, 0.72), "slide": Vector3.ZERO}

## Moves with one fast moment: what gets fast, how fast in metres a second at moment 0, over which part of the move, and how
## suddenly the speed comes and goes.
const PEAKS := {
	"swing": {"top": 38.0, "from": -0.20, "to": 0.34, "in": 1.5, "out": 1.6},
	"pitch": {"top": 39.0, "from": -0.15, "to": 0.24, "in": 2.0, "out": 2.4},
	"windup": {"top": 39.0, "from": -0.15, "to": 0.24, "in": 2.0, "out": 2.4},
	"throw": {"top": 38.0, "from": -0.13, "to": 0.28, "in": 2.0, "out": 2.4},
}
const TICK := 0.002

## Not everybody throws the same way: what is different, by move and moment. The first is the usual way. How they stand at the plate
## and get ready to swing is in BattingStances, and how they pitch in Deliveries; for the moves of a batter `style` is his family there.
const STYLES := 24
const AT_BAT := ["bat", "swing", "take", "bunt", "regrip"]
const OWN_MOVES := {
	# The fist out to the side, down like a hammer, and a finger to the side.
	"strike": [
		{},
		{-0.10: {"trunk": Vector3(-0.12, 0, 0), "hr": Vector3(-0.30, 1.64, 0.20)}, 0.05: {"trunk": Vector3(0.05, 0.12, 0), "hr": Vector3(-0.26, 1.30, 0.50), "gr": Vector3(0.1, 0.5, 0.85), "pr": Vector3(0.9, 0.1, 0), "grip": Vector2(0.5, 1.4)}, 0.40: {"trunk": Vector3(0.03, 0.08, 0), "hr": Vector3(-0.27, 1.26, 0.46), "gr": Vector3(0.1, 0.5, 0.85), "pr": Vector3(0.9, 0.1, 0)}},
		{-0.10: {"trunk": Vector3(-0.25, 0, 0), "hr": Vector3(-0.30, 1.40, 0.24)}, 0.05: {"trunk": Vector3(-0.40, 0, 0.06), "hr": Vector3(-0.74, 1.42, 0.16), "gr": Vector3(-1, 0.1, 0.1), "pr": Vector3(0, -1, 0.2)}, 0.40: {"trunk": Vector3(-0.36, 0, 0.05), "hr": Vector3(-0.72, 1.44, 0.16), "gr": Vector3(-1, 0.1, 0.1), "pr": Vector3(0, -1, 0.2)}},
	],
	# The fist up, or a punch out before him.
	"out": [
		{},
		{-0.12: {"hr": Vector3(-0.34, 1.52, -0.02), "trunk": Vector3(-0.30, 0, 0)}, 0.0: {"trunk": Vector3(0.18, 0.10, 0), "hr": Vector3(-0.24, 1.42, 0.52), "gr": Vector3(0, 0.45, 0.9), "pr": Vector3(0.9, 0.1, 0)}, 0.35: {"trunk": Vector3(0.14, 0.08, 0), "hr": Vector3(-0.26, 1.38, 0.48), "gr": Vector3(0, 0.45, 0.9), "pr": Vector3(0.9, 0.1, 0)}},
	],
	# The long one from the pitch, and a quick one: each has its own recording.
	"throw": [{}, {}],
}

## Nor does everybody wait for the ball the same way.
const WAITS := {
	"field": [
		{},
		# Higher, one foot ahead, the free hand on his knee.
		{"hips": Vector3(0.02, -0.15, -0.14), "pelvis": Vector3(0.06, 0.40, 0), "trunk": Vector3(-0.04, 0.22, 0), "fl": Vector3(0.25, 0, 0.13), "fr": Vector3(-0.25, 0, -0.10), "hl": Vector3(0.30, 0.72, 0.36), "hr": Vector3(-0.26, 0.64, 0.24)},
		# Low and wide, both hands out before him.
		{"hips": Vector3(-0.02, -0.25, -0.19), "pelvis": Vector3(-0.05, 0.50, 0), "trunk": Vector3(0.04, 0.24, 0), "fl": Vector3(0.32, 0, 0.0), "fr": Vector3(-0.32, 0, 0.05), "hl": Vector3(0.14, 0.58, 0.48), "hr": Vector3(-0.15, 0.62, 0.46)},
	],
	"deep": [
		{},
		{"hips": Vector3(0.03, -0.08, -0.07), "pelvis": Vector3(0.10, 0.22, 0), "fl": Vector3(0.20, 0, 0.12), "fr": Vector3(-0.19, 0, -0.10), "hl": Vector3(0.30, 0.90, 0.20), "hr": Vector3(-0.29, 0.86, 0.16)},
		{"hips": Vector3(-0.02, -0.16, -0.14), "pelvis": Vector3(-0.06, 0.40, 0), "fl": Vector3(0.26, 0, 0.0), "fr": Vector3(-0.26, 0, 0.04), "hl": Vector3(0.22, 0.70, 0.32), "hr": Vector3(-0.22, 0.68, 0.32)},
	],
}
const WAITING := ["ready", "ready_deep"]

static var _made := {}
static var _warps := {}
static var _still := {}

const STILL := {
	"stand": {},
	"easy": {"hips": Vector3(0.03, -0.03, 0), "pelvis": Vector3(0, 0, 0.03), "hl": Vector3(0.27, 1.02, 0.10), "hr": Vector3(-0.27, 1.02, 0.08), "el": Vector3(1, -0.1, -0.5), "er": Vector3(-1, -0.1, -0.5), "pl": Vector3(-0.8, 0, -0.5), "pr": Vector3(0.8, 0, -0.5)},
	"knees": {"body": true, "hips": Vector3(0, -0.10, -0.14), "pelvis": Vector3(0, 0.35, 0), "trunk": Vector3(0, 0.32, 0), "head": Vector2(0, -0.45), "fl": Vector3(0.2, 0, 0), "fr": Vector3(-0.2, 0, 0), "hl": Vector3(0.25, 0.70, 0.19), "hr": Vector3(-0.25, 0.70, 0.19), "pl": Vector3(-0.2, -0.6, -0.7), "pr": Vector3(0.2, -0.6, -0.7), "gl": Vector3(-0.35, -0.8, 0.4), "gr": Vector3(0.35, -0.8, 0.4), "el": Vector3(1, 0, -0.3), "er": Vector3(-1, 0, -0.3)},
	"field": {"body": true, "hips": Vector3(0, -0.21, -0.17), "pelvis": Vector3(0, 0.45, 0), "trunk": Vector3(0, 0.25, 0), "head": Vector2(0, -0.50), "fl": Vector3(0.27, 0, 0.05), "flr": Vector2(0.2, 0.1), "fr": Vector3(-0.27, 0, -0.03), "frr": Vector2(-0.2, 0.1), "knees": Vector2(0.16, 0.16), "hl": Vector3(0.23, 0.66, 0.42), "hr": Vector3(-0.22, 0.68, 0.40), "pl": Vector3(-0.3, 0.7, 0.6), "pr": Vector3(0.6, 0.5, 0.4), "gl": Vector3(-0.1, -0.5, 0.85), "gr": Vector3(0.1, -0.5, 0.85), "el": Vector3(1, -0.3, -0.7), "er": Vector3(-1, -0.3, -0.7)},
	"deep": {"body": true, "hips": Vector3(0, -0.12, -0.10), "pelvis": Vector3(0, 0.30, 0), "trunk": Vector3(0, 0.18, 0), "head": Vector2(0, -0.34), "fl": Vector3(0.22, 0, 0.04), "fr": Vector3(-0.22, 0, -0.04), "knees": Vector2(0.14, 0.14), "hl": Vector3(0.26, 0.80, 0.27), "hr": Vector3(-0.26, 0.80, 0.26), "pl": Vector3(-0.7, 0.1, -0.5), "pr": Vector3(0.7, 0.1, -0.5), "el": Vector3(1, -0.2, -0.8), "er": Vector3(-1, -0.2, -0.8)},
	"low": {"body": true, "hips": Vector3(0, -0.46, -0.24), "pelvis": Vector3(0, 0.75, 0), "trunk": Vector3(0, 0.35, 0), "head": Vector2(0, -0.35), "fl": Vector3(0.31, 0, 0.12), "flr": Vector2(0.35, 0.0), "fr": Vector3(-0.3, 0, -0.08), "frr": Vector2(-0.35, 0.15), "knees": Vector2(0.28, 0.28), "hl": Vector3(0.06, 0.16, 0.52), "hr": Vector3(-0.10, 0.26, 0.50), "pl": Vector3(0, 0.75, 0.65), "pr": Vector3(0.45, -0.6, 0.5), "gl": Vector3(0, -0.75, 0.6), "gr": Vector3(0.2, 0.1, 0.95), "el": Vector3(1, 0, -0.5), "er": Vector3(-1, 0, -0.5)},
	"high": {"hips": Vector3(0, -0.05, 0), "trunk": Vector3(0, -0.14, 0), "head": Vector2(0, -0.45), "fl": Vector3(0.17, 0, 0.12), "fr": Vector3(-0.17, 0, -0.10), "hl": Vector3(0.10, 1.92, 0.30), "hr": Vector3(-0.09, 1.80, 0.28), "pl": Vector3(0, 0.25, 1), "pr": Vector3(0.5, 0.2, 0.8), "gl": Vector3(0, 1, -0.1), "gr": Vector3(0.1, 1, 0.1), "el": Vector3(1, -0.3, 0.2), "er": Vector3(-1, -0.3, 0.2)},
	"chest": {"hips": Vector3(0, -0.08, -0.03), "pelvis": Vector3(0, 0.12, 0), "head": Vector2(0, -0.1), "fl": Vector3(0.16, 0, 0.12), "fr": Vector3(-0.16, 0, -0.1), "knees": Vector2(0.14, 0.14), "hl": Vector3(0.10, 1.40, 0.45), "hr": Vector3(-0.08, 1.36, 0.42), "pl": Vector3(0, 0, 1), "pr": Vector3(0.5, 0, 0.8), "gl": Vector3(0, 1, 0.15), "gr": Vector3(0.1, 1, 0.2), "el": Vector3(1, -0.6, -0.2), "er": Vector3(-1, -0.6, -0.2)},
	"stretch": {"body": true, "hips": Vector3(0, -0.50, 0.52), "pelvis": Vector3(-0.2, 0.35, 0), "trunk": Vector3(-0.1, 0.10, 0), "head": Vector2(0.1, -0.25), "fl": Vector3(0.08, 0, 1.20), "flr": Vector2(0.1, 0.0), "fr": Vector3(-0.10, 0, -0.10), "frr": Vector2(-0.7, 0.6), "hl": Vector3(0.12, 1.22, 1.08), "hr": Vector3(-0.50, 0.74, 0.50), "pl": Vector3(0, 0.1, 1), "pr": Vector3(0.9, 0.1, 0.2), "gl": Vector3(0, 1, 0.3), "el": Vector3(1, -0.6, -0.1), "er": Vector3(-0.8, -0.5, -0.8)},
	# With his toe on the edge of the bag: tall and in no hurry, as long as he can make himself, down for one in the dirt, and up on his toes.
	"bag_tall": {"hips": Vector3(0.02, -0.07, 0.16), "pelvis": Vector3(-0.15, 0.12, 0), "trunk": Vector3(-0.05, 0.04, 0), "head": Vector2(0.1, -0.1), "fl": Vector3(0.10, 0, 0.46), "flr": Vector2(0.1, 0.0), "fr": Vector3(-0.12, 0, -0.12), "frr": Vector2(-0.6, 0.15), "hl": Vector3(0.14, 1.36, 0.62), "hr": Vector3(-0.22, 1.22, 0.36), "pl": Vector3(0, 0.05, 1), "pr": Vector3(0.5, 0, 0.8), "gl": Vector3(0, 1, 0.2), "el": Vector3(1, -0.6, -0.1), "er": Vector3(-1, -0.4, -0.3)},
	"bag_long": {"body": true, "hips": Vector3(0, -0.53, 0.60), "pelvis": Vector3(-0.35, 0.48, 0), "trunk": Vector3(-0.15, 0.16, 0), "head": Vector2(0.2, -0.45), "fl": Vector3(0.06, 0, 1.22), "flr": Vector2(0.1, 0.0), "fr": Vector3(-0.12, 0, -0.12), "frr": Vector2(-0.8, 0.85), "knees": Vector2(0.15, 0.0), "hl": Vector3(0.12, 1.14, 1.26), "hr": Vector3(-0.46, 0.98, 0.18), "pl": Vector3(0.1, 0.25, 0.95), "gl": Vector3(0.1, 0.5, 0.8), "el": Vector3(1, -0.6, -0.1), "er": Vector3(-1, -0.2, -0.6)},
	"bag_low": {"body": true, "hips": Vector3(0, -0.57, 0.46), "pelvis": Vector3(-0.25, 0.72, 0), "trunk": Vector3(-0.1, 0.30, 0), "head": Vector2(0.15, -0.45), "fl": Vector3(0.18, 0, 0.98), "flr": Vector2(0.25, 0.0), "fr": Vector3(-0.12, 0, -0.12), "frr": Vector2(-0.7, 0.85), "knees": Vector2(0.25, 0.1), "hl": Vector3(0.08, 0.32, 1.02), "hr": Vector3(-0.32, 0.44, 0.84), "pl": Vector3(0, 0.45, 0.9), "pr": Vector3(0.7, 0.3, 0.5), "gl": Vector3(0, -0.9, 0.45), "gr": Vector3(0.1, -0.7, 0.6), "el": Vector3(1, 0, -0.4), "er": Vector3(-0.9, -0.3, -0.7)},
	"bag_high": {"hips": Vector3(0.03, 0.01, 0.04), "pelvis": Vector3(-0.1, 0.0, 0), "trunk": Vector3(-0.08, -0.10, 0.06), "head": Vector2(0.05, -0.45), "fl": Vector3(0.12, 0.03, 0.22), "flr": Vector2(0.1, 0.45), "fr": Vector3(-0.10, 0, -0.12), "frr": Vector2(-0.5, 0.5), "hl": Vector3(0.14, 2.02, 0.28), "hr": Vector3(-0.38, 1.16, 0.14), "pl": Vector3(0, 0.2, 1), "pr": Vector3(0.6, 0, -0.6), "gl": Vector3(0, 1, -0.05), "el": Vector3(1, -0.3, 0.2), "er": Vector3(-1, -0.2, -0.6)},
	"crouch": {"body": true, "hips": Vector3(0, -0.70, -0.20), "pelvis": Vector3(0, 0.22, 0), "trunk": Vector3(0, 0.24, 0), "head": Vector2(0, -0.28), "fl": Vector3(0.25, 0, 0.08), "flr": Vector2(0.5, 0.50), "fr": Vector3(-0.25, 0, 0.04), "frr": Vector2(-0.5, 0.55), "knees": Vector2(0.50, 0.50), "hl": Vector3(0.10, 0.76, 0.44), "hr": Vector3(-0.17, 0.62, 0.34), "pl": Vector3(0, -0.05, 1), "pr": Vector3(0.9, -0.1, 0.1), "gl": Vector3(0.1, 1, 0.1), "gr": Vector3(0.35, 0.15, 0.9), "grip": Vector2(0.5, 1.3), "el": Vector3(1, -0.5, -0.1), "er": Vector3(-1, -0.2, -0.3)},
	# Down on both knees behind a ball in the dirt: round shoulders, chin on his chest, the glove between his knees.
	"block": {"body": true, "hips": Vector3(0, -0.66, -0.20), "pelvis": Vector3(0, 0.40, 0), "trunk": Vector3(0, 0.34, 0), "head": Vector2(0, 0.02), "fl": Vector3(0.30, 0.02, -0.44), "flr": Vector2(0.15, 1.15), "fr": Vector3(-0.30, 0.02, -0.44), "frr": Vector2(-0.15, 1.15), "knees": Vector2(0.10, 0.10), "hl": Vector3(0.03, 0.17, 0.40), "hr": Vector3(-0.10, 0.24, 0.30), "pl": Vector3(0, 0.15, 1), "pr": Vector3(0.5, 0.0, 0.8), "gl": Vector3(0, -1, 0.15), "gr": Vector3(0.1, -1, 0.1), "grip": Vector2(0.5, 1.3), "el": Vector3(1, 0.1, -0.2), "er": Vector3(-1, 0.1, -0.2)},
	# On the rubber with his face to the plate, before a windup.
	"address": {"hips": Vector3(0.06, -0.03, 0.0), "pelvis": Vector3(0.0, 0.04, 0), "trunk": Vector3(0, 0.05, 0), "head": Vector2(0, 0.02), "fl": Vector3(0.17, 0, 0.02), "flr": Vector2(0.15, 0), "fr": Vector3(-0.02, 0, 0.02), "frr": Vector2(-0.25, 0), "hl": Vector3(0.045, 1.24, 0.27), "hr": Vector3(-0.195, 1.265, 0.20), "pl": Vector3(-1, 0.05, -0.2), "pr": Vector3(1, 0, 0.2), "gl": Vector3(-0.2, 1, 0.35), "gr": Vector3(0.1, 0.8, 0.7), "grip": Vector2(0.6, 0.9), "el": Vector3(1, -0.8, -0.2), "er": Vector3(-1, -0.8, -0.2)},
	"mask": {"body": true, "hips": Vector3(0, -0.27, -0.18), "pelvis": Vector3(0, 0.40, 0), "trunk": Vector3(0, 0.30, 0), "head": Vector2(0, -0.45), "fl": Vector3(0.25, 0, 0.1), "fr": Vector3(-0.25, 0, -0.1), "knees": Vector2(0.16, 0.16), "hl": Vector3(0.12, 0.82, 0.24), "hr": Vector3(-0.30, 0.68, 0.18), "pl": Vector3(-0.2, 0, -1), "pr": Vector3(0.2, -0.6, -0.7), "gl": Vector3(-1, 0, 0), "gr": Vector3(0.35, -0.8, 0.4), "el": Vector3(1, -0.3, -0.1), "er": Vector3(-1, 0, -0.3)},
	"set": {"hips": Vector3(0, -0.06, 0.15), "pelvis": Vector3(-1.50, 0.03, 0), "trunk": Vector3(0, 0.06, 0), "head": Vector2(1.25, 0.05), "fl": Vector3(-0.01, 0, 0.30), "flr": Vector2(-1.45, 0), "fr": Vector3(0, 0, 0.0), "frr": Vector2(-1.60, 0), "hl": Vector3(0.045, 1.24, 0.27), "hr": Vector3(-0.195, 1.265, 0.20), "pl": Vector3(-1, 0.05, -0.2), "pr": Vector3(1, 0, 0.2), "gl": Vector3(-0.2, 1, 0.35), "gr": Vector3(0.1, 0.8, 0.7), "grip": Vector2(0.6, 0.9), "el": Vector3(1, -0.8, -0.2), "er": Vector3(-1, -0.8, -0.2)},
	"sign": {"body": true, "hips": Vector3(0, -0.10, 0.02), "pelvis": Vector3(-0.35, 0.30, 0), "trunk": Vector3(0.1, 0.25, 0), "head": Vector2(0.2, -0.40), "fl": Vector3(0.16, 0, 0.20), "fr": Vector3(-0.10, 0, 0.0), "frr": Vector2(-0.9, 0), "hl": Vector3(0.14, 0.98, 0.40), "hr": Vector3(-0.26, 0.90, -0.18), "pl": Vector3(-1, 0, 0), "pr": Vector3(0.6, 0, -0.8), "gl": Vector3(-0.3, 0.5, 0.8), "grip": Vector2(0.6, 1.0)},
	"bat": {"hips": Vector3(-0.04, -0.13, -0.05), "pelvis": Vector3(0.08, 0.16, 0), "trunk": Vector3(-0.20, 0.10, 0), "head": Vector2(1.10, 0.02), "fl": Vector3(0.33, 0, 0.03), "flr": Vector2(0.35, 0), "fr": Vector3(-0.35, 0, 0), "frr": Vector2(0.02, 0), "knees": Vector2(0.05, 0.05), "hl": Vector3(-0.16, 1.44, 0.22), "bat": Vector3(-0.28, 0.90, -0.30), "el": Vector3(0.3, -1, 0.5), "er": Vector3(-0.4, -1.0, -0.2), "grip": Vector2(1.35, 1.35)},
	"carry": {"hips": Vector3(0.02, -0.03, 0), "pelvis": Vector3(0, 0.02, 0), "head": Vector2(0, 0.12), "hl": Vector3(0.36, 0.87, 0.12), "hr": Vector3(-0.31, 0.86, 0.08), "bat": Vector3(0.10, -0.60, 0.79), "both": 0.0, "el": Vector3(0.6, -0.2, -1), "grip": Vector2(1.35, 0.5)},
	"lead": {"body": true, "hips": Vector3(0, -0.19, -0.15), "pelvis": Vector3(0, 0.45, 0), "trunk": Vector3(0, 0.20, 0), "head": Vector2(0.9, -0.25), "fl": Vector3(0.3, 0, 0.02), "flr": Vector2(0.15, 0.1), "fr": Vector3(-0.3, 0, 0), "frr": Vector2(-0.25, 0.1), "knees": Vector2(0.14, 0.14), "hl": Vector3(0.30, 0.66, 0.34), "hr": Vector3(-0.30, 0.66, 0.34), "el": Vector3(1, 0, -0.6), "er": Vector3(-1, 0, -0.6)},
	"slide": {"body": true, "lies": 1.0, "loose": Vector2(1, 1), "hips": Vector3(0, -0.94, 0), "pelvis": Vector3(-0.55, -0.72, -0.92), "trunk": Vector3(0.28, 0.08, 0.79), "head": Vector2(0.25, 0.42), "fl": Vector3(0.10, 0.075, 0.80), "flr": Vector2(0, -0.15), "fr": Vector3(-0.02, 0.022, 0.60), "frr": Vector2(0.0, 0.55), "knees": Vector2(0.25, 1.25), "hl": Vector3(0.42, 0.62, 0.05), "hr": Vector3(-0.46, 0.07, -0.52), "pl": Vector3(-0.3, -0.8, 0.4), "pr": Vector3(0, -1, 0.1), "el": Vector3(0.8, -0.5, -0.5), "er": Vector3(-0.35, 0.1, -1), "grip": Vector2(0.7, 0.35)},
	"dive": {"body": true, "lies": 1.0, "loose": Vector2(1, 1), "hips": Vector3(0, -0.94, -0.62), "pelvis": Vector3(0, 1.50, 0), "trunk": Vector3(0, -0.22, 0), "head": Vector2(0, -0.75), "fl": Vector3(0.17, 0.085, -1.66), "flr": Vector2(0, 1.0), "fr": Vector3(-0.17, 0.16, -1.58), "frr": Vector2(0, 1.0), "knees": Vector2(0.15, 0.15), "hl": Vector3(0.20, 0.07, 0.50), "hr": Vector3(-0.22, 0.05, 0.42), "pl": Vector3(0, -1, 0.1), "pr": Vector3(0, -1, 0.1), "gl": Vector3(0, 0.1, 1), "gr": Vector3(0, 0.1, 1), "el": Vector3(1, 0.0, -0.4), "er": Vector3(-1, 0.0, -0.4), "grip": Vector2(0.2, 0.2)},
	"tag": {"body": true, "hips": Vector3(0, -0.36, -0.16), "pelvis": Vector3(0, 0.62, 0), "trunk": Vector3(-0.1, 0.30, 0), "head": Vector2(0, -0.2), "fl": Vector3(0.29, 0, 0.12), "fr": Vector3(-0.29, 0, -0.08), "knees": Vector2(0.24, 0.24), "hl": Vector3(0.05, 0.24, 0.55), "hr": Vector3(-0.32, 0.72, 0.25), "pl": Vector3(0, -0.3, 1), "gl": Vector3(-0.1, -0.9, 0.3)},
	"out": {"hips": Vector3(0, -0.03, 0), "pelvis": Vector3(0, 0.06, 0), "trunk": Vector3(-0.25, 0.05, 0), "hl": Vector3(0.18, 1.12, 0.24), "hr": Vector3(-0.34, 1.86, 0.20), "pr": Vector3(0.2, 0.0, 1), "gr": Vector3(0, 1, 0), "grip": Vector2(0.8, 1.6), "er": Vector3(-1, -0.4, 0.1), "el": Vector3(1, -0.3, -0.4)},
	"safe": {"hips": Vector3(0, -0.10, -0.03), "pelvis": Vector3(0, 0.16, 0), "fl": Vector3(0.18, 0, 0), "fr": Vector3(-0.18, 0, 0), "hl": Vector3(0.80, 1.40, 0.12), "hr": Vector3(-0.80, 1.40, 0.12), "pl": Vector3(0, -1, 0.1), "pr": Vector3(0, -1, 0.1), "el": Vector3(0.1, -0.5, -1), "er": Vector3(-0.1, -0.5, -1), "grip": Vector2(0.1, 0.1)},
	"happy": {"hips": Vector3(0, -0.03, 0), "trunk": Vector3(0, -0.10, 0), "hl": Vector3(0.36, 2.02, 0.12), "hr": Vector3(-0.36, 2.02, 0.12), "pl": Vector3(-0.4, 0, 1), "pr": Vector3(0.4, 0, 1), "grip": Vector2(1.5, 1.5), "el": Vector3(1, -0.2, 0.1), "er": Vector3(-1, -0.2, 0.1)},
}

## Before a pitch with nobody on base: a step back, the foot turned on the rubber, and round into the lift. From there on it is the
## pitch itself.
const WINDUP := [
	[-2.50, "address", {}],
	[-2.16, "", {"hips": Vector3(0.02, -0.04, -0.02), "fl": Vector3(0.21, 0.07, -0.12), "flr": Vector2(0.15, 0.30), "hl": Vector3(0.045, 1.30, 0.28), "hr": Vector3(-0.195, 1.325, 0.21)}],
	[-1.92, "", {"hips": Vector3(0.09, -0.06, -0.10), "pelvis": Vector3(-0.08, 0.03, 0), "fl": Vector3(0.23, 0, -0.24), "flr": Vector2(0.15, 0.10), "hl": Vector3(0.045, 1.38, 0.27), "hr": Vector3(-0.195, 1.405, 0.20)}],
	[-1.68, "", {"hips": Vector3(0.10, -0.06, -0.09), "pelvis": Vector3(-0.35, 0.03, 0), "head": Vector2(0.3, 0.04), "fr": Vector3(-0.01, 0.03, 0.03), "frr": Vector2(-0.9, 0.12)}],
	[-1.44, "set", {"hips": Vector3(0.02, -0.06, 0.02), "pelvis": Vector3(-0.85, 0.03, 0), "head": Vector2(0.8, 0.05), "fl": Vector3(0.14, 0.05, -0.12), "flr": Vector2(-0.5, 0.45), "fr": Vector3(0, 0, 0), "frr": Vector2(-1.60, 0), "hl": Vector3(0.045, 1.36, 0.27), "hr": Vector3(-0.195, 1.385, 0.20)}],
	[-1.20, "", {"hips": Vector3(0.0, -0.04, 0.03), "pelvis": Vector3(-1.38, 0.0, 0), "head": Vector2(1.2, 0.05), "fl": Vector3(-0.10, 0.34, 0.03), "flr": Vector2(-1.25, 0.45)}],
]

## [moment, what is different]. Everything not named stays as it was at the moment before, so each only tells what moves.
const MOVES := {
	"pitch": [
		[-1.45, "set", {}],
		[-0.95, "", {"hips": Vector3(-0.01, -0.03, 0.05), "pelvis": Vector3(-1.62, -0.02, 0), "trunk": Vector3(-0.08, 0.04, 0), "head": Vector2(1.38, 0.05), "fl": Vector3(-0.29, 0.60, 0.13), "flr": Vector2(-1.55, 0.35)}],
		[-0.72, "", {"hips": Vector3(-0.02, -0.06, 0.12), "pelvis": Vector3(-1.68, 0.0, 0), "head": Vector2(1.42, 0.05), "fl": Vector3(-0.30, 0.68, 0.18), "flr": Vector2(-1.6, 0.50), "hl": Vector3(0.05, 1.16, 0.28), "hr": Vector3(-0.215, 1.17, 0.255)}],
		[-0.42, "", {"hips": Vector3(-0.01, -0.20, 0.42), "pelvis": Vector3(-1.52, 0.05, 0.10), "trunk": Vector3(-0.06, 0.02, -0.12), "head": Vector2(1.40, 0.05), "fl": Vector3(-0.10, 0.26, 0.86), "flr": Vector2(-1.30, 0.0), "frr": Vector2(-1.55, 0.05), "hl": Vector3(0.42, 1.36, 0.20), "hr": Vector3(-0.36, 1.05, 0.02), "pl": Vector3(-0.3, -0.7, -0.5), "gl": Vector3.ZERO, "pr": Vector3(0, -0.6, -0.9), "gr": Vector3.ZERO, "el": Vector3(0.5, 0.6, -0.5), "er": Vector3(-1, 0.25, -0.35)}],
		[-0.27, "", {"hips": Vector3(0, -0.27, 0.66), "pelvis": Vector3(-1.20, 0.06, 0.05), "trunk": Vector3(-0.32, 0.01, -0.09), "head": Vector2(1.38, 0.02), "fl": Vector3(0.0, 0.10, 1.20), "flr": Vector2(-0.70, -0.05), "frr": Vector2(-1.45, 0.25), "hl": Vector3(0.60, 1.46, 0.18), "hr": Vector3(-0.63, 1.40, -0.16), "er": Vector3(-1, -0.25, -0.35)}],
			[-0.15, "", {"hips": Vector3(0, -0.30, 0.82), "pelvis": Vector3(-0.72, 0.06, 0), "trunk": Vector3(-0.66, 0.0, -0.05), "head": Vector2(1.30, 0.0), "fl": Vector3(0.05, 0.0, 1.42), "flr": Vector2(-0.15, -0.10), "fr": Vector3(0, 0, 0.06), "frr": Vector2(-1.35, 0.60), "hl": Vector3(0.66, 1.50, 0.14), "hr": Vector3(-0.44, 1.80, -0.06), "pr": Vector3(-0.2, 0.0, -1), "el": Vector3(0.3, -0.4, -1), "er": Vector3(-1, -0.15, -0.35)}],
		[-0.06, "", {"hips": Vector3(0.03, -0.29, 0.95), "pelvis": Vector3(-0.10, 0.14, 0), "trunk": Vector3(-0.35, -0.05, 0.12), "head": Vector2(0.45, -0.05), "flr": Vector2(-0.10, 0), "fr": Vector3(0, 0.04, 0.22), "frr": Vector2(-0.8, 1.0), "hl": Vector3(0.38, 1.36, 0.30), "hr": Vector3(-0.50, 1.66, -0.24), "pr": Vector3(0.1, 0.9, 0.3), "er": Vector3(-1, 0.05, 0.25), "el": Vector3(1, -0.6, -0.4)}],
		[0.0, "", {"hips": Vector3(0.05, -0.27, 1.04), "pelvis": Vector3(0.10, 0.32, 0.03), "trunk": Vector3(0.16, 0.22, 0.26), "head": Vector2(-0.20, -0.45), "fr": Vector3(-0.02, 0.09, 0.40), "frr": Vector2(-0.45, 1.15), "hl": Vector3(0.24, 1.32, 0.22), "hr": Vector3(-0.36, 1.90, 0.46), "pr": Vector3(0.1, -0.4, 0.95), "gr": Vector3(0.05, 0.75, 0.65), "er": Vector3(-1, 0.1, -0.1)}],
		[0.09, "", {"hips": Vector3(0.06, -0.24, 1.16), "pelvis": Vector3(0.32, 0.55, 0.03), "trunk": Vector3(0.48, 0.38, 0.12), "head": Vector2(-0.6, -0.75), "flr": Vector2(0.06, 0), "fr": Vector3(-0.10, 0.25, 0.58), "frr": Vector2(-0.2, 1.2), "hl": Vector3(0.26, 1.26, 0.10), "hr": Vector3(-0.16, 1.28, 0.58), "pr": Vector3(-0.8, -0.5, 0.1), "gr": Vector3.ZERO, "er": Vector3(-0.9, 0.35, 0.1)}],
		[0.24, "", {"hips": Vector3(0.05, -0.20, 1.28), "pelvis": Vector3(0.42, 0.70, 0), "trunk": Vector3(0.52, 0.38, 0), "head": Vector2(-0.7, -0.85), "flr": Vector2(0.12, 0), "fr": Vector3(-0.22, 0.42, 0.85), "frr": Vector2(0.0, 1.0), "pr": Vector3(-0.35, -0.5, -0.8), "hr": Vector3(0.30, 1.25, 0.52), "er": Vector3(-0.8, 0.2, 0.5)}],
		[0.48, "", {"hips": Vector3(0, -0.20, 1.34), "pelvis": Vector3(0.15, 0.52, 0), "trunk": Vector3(0.20, 0.30, 0), "head": Vector2(-0.3, -0.70), "fl": Vector3(0.10, 0, 1.42), "fr": Vector3(-0.30, 0.10, 1.44), "frr": Vector2(-0.1, 0.2), "hr": Vector3(0.02, 1.05, 0.36), "hl": Vector3(0.24, 1.15, 0.26), "er": Vector3(-1, -0.2, -0.2)}],
		[0.80, "field", {"hips": Vector3(0, -0.16, 1.30), "fl": Vector3(0.28, 0, 1.44), "fr": Vector3(-0.30, 0, 1.40)}],
	],
	"throw": [
		# He stays low with the ball, the rear foot goes in front of him and turns, and he comes up over it only as he steps.
		[-0.80, "chest", {"hips": Vector3(0, -0.24, -0.08), "pelvis": Vector3(-0.30, 0.34, 0), "trunk": Vector3(-0.1, 0.16, 0), "head": Vector2(0.4, -0.30), "fl": Vector3(0.18, 0, 0.18), "flr": Vector2(0.0, 0.0), "fr": Vector3(-0.18, 0, -0.18), "frr": Vector2(-0.5, 0.2), "hl": Vector3(0.05, 1.22, 0.33), "hr": Vector3(-0.10, 1.22, 0.30), "pr": Vector3(0.9, -0.1, 0.3), "pl": Vector3(-0.6, 0.2, 0.3)}],
		[-0.62, "", {"hips": Vector3(0, -0.22, 0.02), "pelvis": Vector3(-0.55, 0.28, 0), "trunk": Vector3(-0.15, 0.12, 0), "head": Vector2(0.6, -0.20), "fl": Vector3(0.20, 0.0, 0.26), "flr": Vector2(-0.1, 0.3), "fr": Vector3(-0.18, 0.09, -0.06), "frr": Vector2(-0.9, 0.2)}],
		[-0.46, "", {"hips": Vector3(0, -0.21, 0.08), "pelvis": Vector3(-0.85, 0.20, 0), "trunk": Vector3(-0.2, 0.06, 0), "head": Vector2(0.85, -0.08), "hl": Vector3(0.02, 1.32, 0.26), "hr": Vector3(-0.17, 1.32, 0.20), "pr": Vector3(0.9, -0.25, 0.2), "pl": Vector3(-0.8, 0.2, -0.3), "fr": Vector3(-0.10, 0, 0.02), "frr": Vector2(-1.15, 0.0), "fl": Vector3(0.12, 0.08, 0.36), "flr": Vector2(-0.5, 0.2)}],
		[-0.28, "", {"hips": Vector3(0, -0.17, 0.14), "pelvis": Vector3(-1.15, 0.06, 0), "trunk": Vector3(-0.20, 0.0, -0.08), "head": Vector2(1.1, 0.0), "fr": Vector3(-0.06, 0, 0.0), "frr": Vector2(-1.35, 0.0), "fl": Vector3(0.0, 0.15, 0.54), "flr": Vector2(-0.8, 0.0), "hl": Vector3(0.40, 1.42, 0.24), "hr": Vector3(-0.40, 1.42, 0.02), "gl": Vector3.ZERO, "gr": Vector3.ZERO, "pr": Vector3(0, -0.4, -0.9), "pl": Vector3(-0.3, -0.7, -0.5), "er": Vector3(-1, -0.45, -0.35), "el": Vector3(0.6, 0.2, -0.6)}],
		[-0.20, "", {"hips": Vector3(0, -0.17, 0.27), "pelvis": Vector3(-0.98, 0.06, 0), "trunk": Vector3(-0.34, 0.0, -0.05), "head": Vector2(1.1, 0.0), "fl": Vector3(0.02, 0.10, 0.74), "flr": Vector2(-0.45, 0.0), "frr": Vector2(-1.3, 0.15), "hl": Vector3(0.50, 1.45, 0.22), "hr": Vector3(-0.60, 1.40, -0.16), "er": Vector3(-1, -0.25, -0.35)}],
		[-0.165, "", {"hips": Vector3(0, -0.19, 0.36), "pelvis": Vector3(-0.78, 0.06, 0), "trunk": Vector3(-0.38, 0.0, -0.05), "fl": Vector3(0.03, 0.05, 0.86), "hr": Vector3(-0.56, 1.52, -0.28), "er": Vector3(-1, 0.0, -0.1)}],
			[-0.13, "", {"hips": Vector3(0, -0.21, 0.42), "pelvis": Vector3(-0.65, 0.06, 0), "trunk": Vector3(-0.45, 0.0, 0), "head": Vector2(1.0, 0.0), "fl": Vector3(0.06, 0, 0.96), "flr": Vector2(-0.1, -0.05), "frr": Vector2(-1.2, 0.4), "hl": Vector3(0.56, 1.46, 0.20), "hr": Vector3(-0.44, 1.76, -0.10), "pr": Vector3(-0.1, 0.4, -0.9), "er": Vector3(-1, -0.1, -0.3)}],
		[-0.055, "", {"hips": Vector3(0.01, -0.20, 0.54), "pelvis": Vector3(-0.10, 0.12, 0), "trunk": Vector3(-0.30, 0.0, 0.08), "head": Vector2(0.4, 0.0), "frr": Vector2(-0.8, 0.8), "hl": Vector3(0.36, 1.34, 0.28), "hr": Vector3(-0.49, 1.66, -0.20), "pr": Vector3(0.1, 0.9, 0.3), "er": Vector3(-1, 0.05, 0.2)}],
		[0.0, "", {"hips": Vector3(0.02, -0.18, 0.62), "pelvis": Vector3(0.10, 0.22, 0), "trunk": Vector3(0.14, 0.14, 0.18), "head": Vector2(-0.2, -0.30), "fr": Vector3(-0.08, 0.05, 0.14), "frr": Vector2(-0.5, 1.1), "hl": Vector3(0.24, 1.30, 0.22), "hr": Vector3(-0.39, 1.90, 0.47), "pr": Vector3(0.1, -0.4, 0.95), "gr": Vector3(0.05, 0.75, 0.65)}],
		[0.10, "", {"hips": Vector3(0.03, -0.15, 0.72), "pelvis": Vector3(0.28, 0.44, 0), "trunk": Vector3(0.35, 0.24, 0), "head": Vector2(-0.5, -0.50), "fr": Vector3(-0.16, 0.30, 0.34), "frr": Vector2(-0.3, 1.2), "hr": Vector3(-0.14, 1.26, 0.55), "gr": Vector3.ZERO, "pr": Vector3(-0.8, -0.5, 0.1), "er": Vector3(-0.9, 0.3, 0.1)}],
		[0.28, "", {"hips": Vector3(0.01, -0.13, 0.80), "pelvis": Vector3(0.24, 0.40, 0), "trunk": Vector3(0.28, 0.20, 0), "head": Vector2(-0.4, -0.42), "fr": Vector3(-0.22, 0.16, 1.02), "frr": Vector2(-0.1, 0.3), "pr": Vector3(-0.35, -0.5, -0.8), "hr": Vector3(0.08, 1.06, 0.34), "er": Vector3(-1, -0.1, 0.0)}],
		[0.46, "", {"hips": Vector3(0.0, -0.13, 0.94), "pelvis": Vector3(0.16, 0.26, 0), "trunk": Vector3(0.14, 0.14, 0), "head": Vector2(-0.25, -0.28), "fr": Vector3(-0.20, 0, 1.30), "frr": Vector2(-0.1, 0.0), "flr": Vector2(0.1, 0.45), "hl": Vector3(0.26, 1.16, 0.26), "hr": Vector3(-0.16, 1.06, 0.30)}],
		[0.74, "easy", {"hips": Vector3(0, -0.05, 1.02), "pelvis": Vector3(0, 0.10, 0), "fl": Vector3(0.15, 0, 1.12), "fr": Vector3(-0.17, 0, 1.26)}],
	],
	"toss": [
		[-0.45, "chest", {}],
		[-0.18, "", {"hips": Vector3(0, -0.20, 0), "pelvis": Vector3(-0.2, 0.35, 0), "head": Vector2(0.1, -0.3), "hl": Vector3(0.20, 1.12, 0.28), "hr": Vector3(-0.30, 0.86, -0.02), "gr": Vector3.ZERO, "pr": Vector3(0.2, 0.3, 0.9)}],
		[0.0, "", {"hips": Vector3(0, -0.16, 0.10), "fr": Vector3(-0.18, 0, 0.0), "fl": Vector3(0.18, 0, 0.30), "hr": Vector3(-0.16, 1.14, 0.50), "pr": Vector3(0, 0.7, 0.7)}],
		[0.20, "", {"hr": Vector3(-0.12, 1.42, 0.55)}],
		[0.60, "deep", {}],
	],
	"swing": [
		[-0.10, "", {"hips": Vector3(0.04, -0.17, 0.0), "pelvis": Vector3(0.75, 0.16, 0), "trunk": Vector3(-0.70, 0.08, -0.06), "head": Vector2(0.95, 0.12), "frr": Vector2(0.45, 0.35), "hl": Vector3(-0.18, 1.36, 0.20), "bat": Vector3(-0.72, 0.55, -0.42)}],
		[-0.045, "", {"hips": Vector3(0.08, -0.16, 0.02), "pelvis": Vector3(1.15, 0.10, 0), "trunk": Vector3(-0.55, 0.06, -0.12), "head": Vector2(0.50, 0.28), "frr": Vector2(0.9, 0.60), "hl": Vector3(-0.08, 1.20, 0.33), "bat": Vector3(-0.98, 0.10, -0.16), "er": Vector3(-0.2, -0.8, -1)}],
		[0.0, "", {"hips": Vector3(0.09, -0.15, 0.03), "pelvis": Vector3(1.35, 0.04, 0), "trunk": Vector3(-0.15, 0.04, -0.16), "head": Vector2(0.10, 0.42), "frr": Vector2(1.15, 0.75), "hl": Vector3(0.03, 1.13, 0.43), "bat": Vector3(-0.86, -0.16, 0.48), "el": Vector3(0.6, -0.6, -0.4), "er": Vector3(-0.2, -0.8, -1)}],
		[0.06, "", {"pelvis": Vector3(1.42, 0.0, 0), "trunk": Vector3(0.18, 0.0, -0.14), "head": Vector2(-0.15, 0.40), "hl": Vector3(0.10, 1.22, 0.50), "bat": Vector3(0.10, 0.02, 1.0)}],
		[0.14, "", {"pelvis": Vector3(1.48, -0.03, 0), "trunk": Vector3(0.50, -0.03, -0.08), "head": Vector2(-0.45, 0.30), "hl": Vector3(0.24, 1.40, 0.41), "bat": Vector3(0.92, 0.32, 0.25), "el": Vector3(0.8, -0.7, -0.5), "er": Vector3(-0.3, -0.9, 0.4)}],
		[0.26, "", {"pelvis": Vector3(1.50, -0.05, 0), "trunk": Vector3(0.68, -0.05, -0.04), "head": Vector2(-0.62, 0.10), "hl": Vector3(0.30, 1.56, 0.29), "bat": Vector3(0.62, 0.34, -0.70)}],
		[0.62, "", {"hips": Vector3(0.07, -0.12, 0.02), "head": Vector2(-0.70, -0.05), "hl": Vector3(0.32, 1.55, 0.27), "bat": Vector3(0.50, 0.22, -0.83)}],
	],
	# After a swing that ends nothing the bat comes back in front of him, not through his shoulder.
	"regrip": [
		[-0.28, "bat", {"hips": Vector3(0.07, -0.12, 0.02), "pelvis": Vector3(1.50, -0.05, 0), "trunk": Vector3(0.68, -0.05, -0.04), "head": Vector2(-0.70, -0.05), "frr": Vector2(1.15, 0.75), "hl": Vector3(0.32, 1.55, 0.27), "bat": Vector3(0.50, 0.22, -0.83), "el": Vector3(0.8, -0.7, -0.5), "er": Vector3(-0.3, -0.9, 0.4)}],
		[0.02, "", {"pelvis": Vector3(1.30, -0.02, 0), "trunk": Vector3(0.45, 0.0, 0.0), "head": Vector2(-0.40, 0.05), "hl": Vector3(0.26, 1.42, 0.38), "bat": Vector3(0.66, 0.72, -0.22)}],
		[0.34, "", {"hips": Vector3(0.03, -0.10, 0.0), "pelvis": Vector3(0.70, 0.04, 0), "trunk": Vector3(0.10, 0.06, 0.0), "head": Vector2(0.10, 0.10), "frr": Vector2(0.50, 0.30), "hl": Vector3(0.06, 1.26, 0.42), "bat": Vector3(0.10, 0.98, 0.10)}],
	],
	# All of it is in BattingStances.
	"take": [[1.30, "", {}]],
	"bunt": [
		[-1.30, "bat", {}],
		[-0.75, "bat", {"hips": Vector3(0.04, -0.22, 0.02), "pelvis": Vector3(0.75, 0.22, 0), "trunk": Vector3(0.25, 0.12, 0), "head": Vector2(0.35, 0.05), "fr": Vector3(-0.30, 0, 0.12), "frr": Vector2(0.8, 0.2), "hl": Vector3(0.10, 1.22, 0.42), "bat": Vector3(-0.92, 0.22, 0.42), "choke": 0.42, "er": Vector3(-0.8, -0.8, -0.2), "el": Vector3(0.8, -0.7, -0.2)}],
		[0.0, "", {"hips": Vector3(0.04, -0.26, 0.02)}],
		[0.12, "", {"hl": Vector3(0.10, 1.22, 0.38)}],
		[0.40, "", {}],
	],
	# He drops straight from his crouch, before the ball is there, and stays down till it is dead in front of him.
	"block": [[-0.42, "crouch", {}], [-0.24, "crouch", {"hips": Vector3(0, -0.64, -0.12), "pelvis": Vector3(0, 0.28, 0), "trunk": Vector3(0, 0.30, 0), "head": Vector2(0, -0.10), "fl": Vector3(0.28, 0.05, -0.22), "flr": Vector2(0.3, 0.95), "fr": Vector3(-0.28, 0.05, -0.26), "frr": Vector2(-0.3, 0.95), "knees": Vector2(0.25, 0.25), "hl": Vector3(0.05, 0.34, 0.50), "hr": Vector3(-0.13, 0.40, 0.34), "body": true}], [-0.10, "block", {}], [0.0, "block", {}], [0.22, "block", {"head": Vector2(0, 0.08)}], [0.55, "low", {"body": true, "hips": Vector3(0, -0.50, -0.16), "pelvis": Vector3(0, 0.42, 0), "trunk": Vector3(0, 0.25, 0), "fl": Vector3(0.20, 0, 0.16), "flr": Vector2(0.1, 0.1), "fr": Vector3(-0.20, 0.02, -0.34), "frr": Vector2(-0.2, 1.0), "knees": Vector2(0.15, 0.1), "hl": Vector3(0.18, 0.56, 0.34), "hr": Vector3(-0.18, 0.56, 0.32)}], [0.80, "field", {}]],
	"catch": [[-0.35, "chest", {}], [0.0, "chest", {}], [0.18, "chest", {"hips": Vector3(0, -0.12, -0.05), "hl": Vector3(0.06, 1.34, 0.32), "hr": Vector3(-0.07, 1.32, 0.32)}], [0.55, "chest", {"hl": Vector3(0.04, 1.28, 0.28), "hr": Vector3(-0.06, 1.27, 0.26)}]],
	"fly": [[-0.55, "deep", {}], [-0.22, "high", {}], [0.0, "high", {}], [0.16, "high", {"hl": Vector3(0.08, 1.74, 0.32), "hr": Vector3(-0.07, 1.66, 0.30)}], [0.55, "chest", {}]],
	"ground": [[-0.50, "field", {}], [-0.16, "low", {}], [0.0, "low", {}], [0.16, "low", {"body": true, "hips": Vector3(0, -0.36, -0.18), "pelvis": Vector3(0, 0.60, 0), "hl": Vector3(0.05, 0.52, 0.36), "hr": Vector3(-0.06, 0.54, 0.36)}], [0.42, "chest", {}]],
	"stretch": [[-0.60, "chest", {}], [-0.20, "stretch", {}], [0.0, "stretch", {}], [0.22, "stretch", {}], [0.75, "chest", {}]],
	"stretch_tall": [[-0.50, "chest", {}], [-0.16, "bag_tall", {}], [0.0, "bag_tall", {}], [0.20, "bag_tall", {"hl": Vector3(0.08, 1.32, 0.46)}], [0.60, "chest", {}]],
	"stretch_long": [[-0.56, "chest", {}], [-0.34, "bag_tall", {"body": true, "hips": Vector3(0, -0.22, 0.24), "fl": Vector3(0.08, 0.06, 0.70)}], [-0.10, "bag_long", {}], [0.0, "bag_long", {}], [0.24, "bag_long", {}], [0.50, "bag_tall", {"body": true, "hips": Vector3(0, -0.24, 0.50), "fl": Vector3(0.10, 0, 1.0), "fr": Vector3(-0.12, 0.02, 0.14), "frr": Vector2(-0.5, 0.5), "hl": Vector3(0.10, 1.20, 0.86), "hr": Vector3(-0.20, 1.10, 0.66)}], [0.95, "chest", {}]],
	"stretch_low": [[-0.56, "chest", {}], [-0.14, "bag_low", {}], [0.0, "bag_low", {}], [0.18, "bag_low", {"hl": Vector3(0.10, 0.52, 0.88), "gl": Vector3(0, -0.5, 0.8)}], [0.50, "bag_tall", {"body": true, "hips": Vector3(0, -0.24, 0.42), "fl": Vector3(0.14, 0, 0.90), "fr": Vector3(-0.12, 0.02, 0.10), "frr": Vector2(-0.5, 0.5), "hl": Vector3(0.10, 1.14, 0.76), "hr": Vector3(-0.16, 1.06, 0.62)}], [0.95, "chest", {}]],
	"stretch_high": [[-0.50, "chest", {}], [-0.14, "bag_high", {}], [0.0, "bag_high", {}], [0.16, "bag_high", {}], [0.60, "chest", {}]],
	# Up on his toes and down again just as the pitch comes in.
	"ready": [[-0.42, "field", {}], [-0.20, "field", {"hips": Vector3(0, -0.10, -0.09), "pelvis": Vector3(0, 0.32, 0), "fl": Vector3(0.24, 0.02, 0.04), "flr": Vector2(0.2, 0.35), "fr": Vector3(-0.24, 0.02, 0.02), "frr": Vector2(-0.2, 0.35)}], [-0.08, "field", {"hips": Vector3(0, -0.13, -0.10), "fl": Vector3(0.29, 0.045, 0.04), "flr": Vector2(0.2, 0.2), "fr": Vector3(-0.29, 0.045, 0.0), "frr": Vector2(-0.2, 0.2)}], [0.06, "field", {"hips": Vector3(0, -0.27, -0.18), "fl": Vector3(0.32, 0, 0.04), "fr": Vector3(-0.32, 0, 0.0)}], [0.45, "field", {}]],
	"ready_deep": [[-0.40, "deep", {}], [-0.16, "deep", {"hips": Vector3(0, -0.07, -0.06), "flr": Vector2(0.1, 0.3), "frr": Vector2(-0.1, 0.3)}], [0.06, "deep", {"hips": Vector3(0, -0.19, -0.13), "pelvis": Vector3(0, 0.38, 0)}], [0.50, "deep", {}]],
	# One hand, on the way or with time to spare.
	"fly_one": [[-0.55, "deep", {}], [-0.22, "high", {"hr": Vector3(-0.34, 1.20, 0.20), "pr": Vector3(0.6, 0, -0.6), "er": Vector3(-1, -0.2, -0.6)}], [0.0, "high", {"hips": Vector3(0.02, -0.07, 0.02), "trunk": Vector3(-0.12, -0.10, 0.06), "hr": Vector3(-0.38, 1.12, 0.14), "pr": Vector3(0.6, 0, -0.6), "er": Vector3(-1, -0.2, -0.6)}], [0.20, "high", {"hl": Vector3(0.16, 1.50, 0.36), "hr": Vector3(-0.30, 1.16, 0.22), "pr": Vector3(0.6, 0, -0.6), "er": Vector3(-1, -0.2, -0.6)}], [0.60, "chest", {}]],
	# An outfielder with nobody to hurry for goes down on a knee behind it.
	"ground_knee": [[-0.60, "field", {}], [-0.18, "low", {"hips": Vector3(0, -0.50, -0.12), "pelvis": Vector3(-0.25, 0.55, 0), "fl": Vector3(0.18, 0, 0.30), "flr": Vector2(0.1, 0), "fr": Vector3(-0.16, 0.02, -0.34), "frr": Vector2(-0.3, 1.0), "knees": Vector2(0.2, 0.1)}], [0.0, "low", {"hips": Vector3(0, -0.52, -0.12), "pelvis": Vector3(-0.25, 0.58, 0), "fl": Vector3(0.18, 0, 0.30), "flr": Vector2(0.1, 0), "fr": Vector3(-0.16, 0.02, -0.34), "frr": Vector2(-0.3, 1.0), "knees": Vector2(0.2, 0.1)}], [0.22, "low", {"body": true, "hips": Vector3(0, -0.34, -0.06), "pelvis": Vector3(-0.1, 0.45, 0), "fl": Vector3(0.18, 0, 0.30), "fr": Vector3(-0.16, 0, -0.24), "frr": Vector2(-0.3, 0.6), "hl": Vector3(0.06, 0.60, 0.36), "hr": Vector3(-0.06, 0.62, 0.34)}], [0.55, "chest", {}]],
	# One hand out in front, a long step under it.
	"ground_reach": [[-0.50, "field", {}], [-0.15, "low", {"hips": Vector3(0, -0.40, 0.02), "pelvis": Vector3(-0.35, 0.80, 0), "fl": Vector3(0.14, 0, 0.56), "flr": Vector2(0.1, 0.0), "fr": Vector3(-0.16, 0.02, -0.42), "frr": Vector2(-0.4, 0.8), "hr": Vector3(-0.42, 0.66, -0.10), "pr": Vector3(0.6, 0, -0.6), "er": Vector3(-1, 0.1, -0.6)}], [0.0, "low", {"hips": Vector3(0, -0.42, 0.04), "pelvis": Vector3(-0.35, 0.84, 0), "fl": Vector3(0.14, 0, 0.56), "flr": Vector2(0.1, 0.0), "fr": Vector3(-0.16, 0.02, -0.42), "frr": Vector2(-0.4, 0.8), "hr": Vector3(-0.44, 0.70, -0.14), "pr": Vector3(0.6, 0, -0.6), "er": Vector3(-1, 0.1, -0.6)}], [0.18, "low", {"body": true, "hips": Vector3(0, -0.28, 0.0), "pelvis": Vector3(-0.15, 0.50, 0), "fl": Vector3(0.14, 0, 0.44), "fr": Vector3(-0.16, 0, -0.30), "hl": Vector3(0.07, 0.62, 0.38), "hr": Vector3(-0.12, 0.62, 0.34)}], [0.46, "chest", {}]],
	# Below the waist, with the fingers down and a leg forward.
	"catch_low": [[-0.40, "chest", {}], [-0.12, "chest", {"hips": Vector3(0, -0.24, -0.06), "pelvis": Vector3(-0.15, 0.35, 0), "fl": Vector3(0.20, 0, 0.26), "fr": Vector3(-0.18, 0, -0.22), "frr": Vector2(-0.3, 0.4)}], [0.0, "chest", {"hips": Vector3(0, -0.26, -0.06), "pelvis": Vector3(-0.15, 0.38, 0), "fl": Vector3(0.20, 0, 0.26), "fr": Vector3(-0.18, 0, -0.22), "frr": Vector2(-0.3, 0.4)}], [0.22, "chest", {"hips": Vector3(0, -0.14, -0.04), "hl": Vector3(0.06, 1.30, 0.32), "hr": Vector3(-0.07, 1.28, 0.32)}], [0.58, "chest", {}]],
	# A step to meet it, side on, with the throw in mind.
	"catch_step": [[-0.38, "chest", {}], [-0.10, "chest", {"hips": Vector3(0, -0.13, 0.10), "pelvis": Vector3(-0.45, 0.10, 0), "trunk": Vector3(0.1, 0.05, 0), "head": Vector2(0.35, -0.08), "fl": Vector3(0.12, 0, 0.38), "flr": Vector2(-0.3, 0), "fr": Vector3(-0.14, 0, -0.16), "frr": Vector2(-0.9, 0.1)}], [0.0, "chest", {"hips": Vector3(0, -0.13, 0.12), "pelvis": Vector3(-0.50, 0.10, 0), "trunk": Vector3(0.1, 0.05, 0), "head": Vector2(0.4, -0.08), "fl": Vector3(0.12, 0, 0.38), "flr": Vector2(-0.3, 0), "fr": Vector3(-0.14, 0, -0.16), "frr": Vector2(-0.9, 0.1)}], [0.20, "chest", {"hips": Vector3(0, -0.10, 0.10), "fl": Vector3(0.12, 0, 0.36), "fr": Vector3(-0.14, 0, -0.10), "hl": Vector3(0.02, 1.34, 0.30), "hr": Vector3(-0.08, 1.33, 0.30)}], [0.55, "chest", {}]],
	# Flat out after a ball he can't get to on his feet: off one leg, through the air and along the ground.
	"dive": [
		[-0.52, "stand", {"hips": Vector3(0, -0.26, 0.0), "pelvis": Vector3(0, 0.55, 0), "trunk": Vector3(0, 0.15, 0), "head": Vector2(0, -0.5), "fl": Vector3(0.10, 0, 0.24), "fr": Vector3(-0.10, 0.12, -0.34), "hl": Vector3(0.24, 0.95, 0.34), "hr": Vector3(-0.28, 0.95, 0.20)}],
		[-0.32, "dive", {"lies": 0.0, "loose": Vector2(0.5, 1.0), "hips": Vector3(0, -0.50, -0.20), "pelvis": Vector3(0, 1.15, 0), "trunk": Vector3(0, 0.0, 0), "fl": Vector3(0.12, 0.06, -0.95), "fr": Vector3(-0.14, 0.40, -1.05), "hl": Vector3(0.20, 0.60, 0.78), "hr": Vector3(-0.24, 0.50, 0.62)}],
		[-0.12, "dive", {"lies": 0.3, "hips": Vector3(0, -0.84, -0.50), "pelvis": Vector3(0, 1.42, 0), "fl": Vector3(0.15, 0.24, -1.50), "fr": Vector3(-0.17, 0.42, -1.40), "hr": Vector3(-0.24, 0.14, 0.46)}],
		[0.0, "dive", {"fl": Vector3(0.16, 0.16, -1.60), "fr": Vector3(-0.17, 0.30, -1.50)}],
		[0.14, "dive", {}],
		[0.42, "dive", {"head": Vector2(0.1, -0.60), "hr": Vector3(-0.28, 0.05, 0.22)}],
		[0.72, "low", {"body": true, "hips": Vector3(0, -0.52, -0.44), "pelvis": Vector3(0, 0.80, 0), "trunk": Vector3(0, 0.25, 0), "loose": Vector2(0.0, 0.6), "fl": Vector3(0.16, 0, -0.36), "flr": Vector2(0.1, 0.4), "fr": Vector3(-0.14, 0.10, -1.00), "frr": Vector2(0, 0.9), "hl": Vector3(0.22, 0.14, 0.20), "hr": Vector3(-0.24, 0.05, 0.14), "pl": Vector3(-0.3, -0.3, 0.9), "pr": Vector3(0, -1, 0.1)}],
		[1.02, "low", {"body": true, "hips": Vector3(0, -0.30, -0.12), "pelvis": Vector3(0, 0.45, 0), "trunk": Vector3(0, 0.15, 0), "fl": Vector3(0.14, 0, 0.08), "fr": Vector3(-0.14, 0, -0.34), "frr": Vector2(0, 0.5), "hl": Vector3(0.14, 0.86, 0.34), "hr": Vector3(-0.14, 0.86, 0.30)}],
		[1.35, "chest", {}],
	],
	# He has the runner, loses his feet over him and sits down hard.
	"tag_down": [[-0.45, "chest", {}], [-0.08, "tag", {"hips": Vector3(0, -0.20, -0.08), "pelvis": Vector3(0, 0.30, 0), "trunk": Vector3(-0.1, 0.16, 0)}], [0.0, "tag", {"hips": Vector3(0, -0.20, -0.08), "pelvis": Vector3(0, 0.30, 0), "trunk": Vector3(-0.1, 0.16, 0)}], [0.18, "tag", {"hips": Vector3(0, -0.40, -0.26), "pelvis": Vector3(0, 0.22, 0), "fl": Vector3(0.18, 0.0, 0.16)}], [0.34, "tag", {"hips": Vector3(0, -0.66, -0.42), "pelvis": Vector3(-0.05, -0.18, 0.03), "fl": Vector3(0.20, 0.05, 0.38), "fr": Vector3(-0.20, 0.03, 0.24)}], [0.52, "slide", {"hips": Vector3(0, -0.94, -0.46), "pelvis": Vector3(-0.10, -0.55, 0.06), "trunk": Vector3(0, 0.10, 0), "fl": Vector3(0.20, 0.10, 0.50), "fr": Vector3(-0.20, 0.08, 0.36), "knees": Vector2(0.2, 0.2), "hl": Vector3(0.34, 1.60, 0.42), "hr": Vector3(-0.44, 0.10, -0.86)}], [0.80, "slide", {"hips": Vector3(0, -0.94, -0.52), "pelvis": Vector3(-0.08, -0.75, 0.04), "trunk": Vector3(0, 0.12, 0), "fl": Vector3(0.20, 0.16, 0.26), "fr": Vector3(-0.20, 0.09, 0.14), "knees": Vector2(0.2, 0.2), "hl": Vector3(0.34, 1.66, 0.36), "hr": Vector3(-0.46, 0.10, -0.94)}], [1.35, "slide", {"body": true, "hips": Vector3(0, -0.94, -0.48), "pelvis": Vector3(-0.60, -0.30, -0.88), "trunk": Vector3(0.34, 0.12, 0.73), "fl": Vector3(0.14, 0.06, 0.22), "fr": Vector3(0.0, 0.022, 0.02), "hl": Vector3(0.18, 0.64, -0.14), "hr": Vector3(-0.50, 0.07, -0.78)}], [1.72, "low", {"body": true, "loose": Vector2(0, 1), "hips": Vector3(0.0, -0.58, -0.30), "pelvis": Vector3(-0.75, 0.10, -0.30), "trunk": Vector3(0.38, 0.28, 0.20), "fl": Vector3(0.14, 0, 0.14), "flr": Vector2(0.0, 0), "fr": Vector3(0.10, 0.11, -0.38), "frr": Vector2(-0.8, 0.9), "knees": Vector2(0.1, 0.1), "hl": Vector3(0.16, 0.74, 0.04), "hr": Vector3(-0.50, 0.18, -0.44)}], [1.98, "low", {"body": true, "hips": Vector3(0.0, -0.40, -0.14), "pelvis": Vector3(-0.40, 0.28, 0), "trunk": Vector3(0.20, 0.22, 0), "fl": Vector3(0.14, 0, 0.12), "flr": Vector2(0.1, 0), "fr": Vector3(-0.06, 0.0, -0.58), "frr": Vector2(-0.4, 0.9), "knees": Vector2(0.1, 0.1), "hl": Vector3(0.26, 0.78, 0.06), "hr": Vector3(-0.34, 0.62, -0.10)}], [2.40, "stand", {}]],
	"tag": [[-0.45, "chest", {}], [-0.08, "tag", {"hips": Vector3(0, -0.20, -0.08), "pelvis": Vector3(0, 0.30, 0), "trunk": Vector3(-0.1, 0.16, 0)}], [0.0, "tag", {"hips": Vector3(0, -0.20, -0.08), "pelvis": Vector3(0, 0.30, 0), "trunk": Vector3(-0.1, 0.16, 0)}], [0.22, "tag", {}], [0.50, "tag", {}], [0.95, "chest", {}]],
	"slide": [
		[-0.96, "stand", {"hips": Vector3(0, -0.12, -0.02), "pelvis": Vector3(-0.05, 0.02, 0), "fl": Vector3(0.10, 0.02, 0.24), "fr": Vector3(-0.10, 0.06, -0.24), "frr": Vector2(0, 0.6), "hl": Vector3(0.36, 1.10, 0.22), "hr": Vector3(-0.36, 1.10, 0.0)}],
		[-0.80, "stand", {"hips": Vector3(0, -0.35, -0.06), "pelvis": Vector3(-0.20, -0.22, -0.10), "trunk": Vector3(0.10, 0.0, 0.10), "fl": Vector3(0.10, 0.20, 0.50), "flr": Vector2(0, -0.1), "fr": Vector3(-0.08, 0.0, 0.06), "frr": Vector2(0, 0.3), "knees": Vector2(0.1, 0.3), "hl": Vector3(0.46, 1.30, 0.14), "hr": Vector3(-0.46, 1.05, -0.20)}],
		[-0.62, "slide", {"lies": 0.0, "hips": Vector3(0, -0.54, -0.06), "pelvis": Vector3(-0.36, -0.36, -0.30), "trunk": Vector3(0.18, 0.05, 0.33), "fl": Vector3(0.10, 0.18, 0.68), "fr": Vector3(-0.03, 0.10, 0.36), "knees": Vector2(0.2, 0.9), "hl": Vector3(0.50, 1.05, 0.08), "hr": Vector3(-0.50, 0.58, -0.40)}],
		[-0.47, "slide", {"lies": 0.3, "hips": Vector3(0, -0.73, -0.04), "pelvis": Vector3(-0.44, -0.50, -0.58), "trunk": Vector3(0.22, 0.06, 0.52), "fl": Vector3(0.10, 0.12, 0.74), "fr": Vector3(-0.03, 0.06, 0.48), "knees": Vector2(0.22, 1.1), "hl": Vector3(0.48, 0.85, 0.06), "hr": Vector3(-0.50, 0.26, -0.48)}],
		[-0.34, "slide", {"pelvis": Vector3(-0.50, -0.62, -0.87)}],
		[-0.16, "slide", {"pelvis": Vector3(-0.55, -0.80, -0.92), "hl": Vector3(0.44, 0.52, 0.0)}],
		[0.05, "slide", {}],
		[0.28, "slide", {"body": true, "pelvis": Vector3(-0.55, -0.55, -0.87), "fl": Vector3(0.10, 0.08, 0.74), "head": Vector2(0.2, 0.30), "hl": Vector3(0.36, 0.60, 0.14), "hr": Vector3(-0.48, 0.07, -0.44)}],
		[0.72, "slide", {"body": true, "pelvis": Vector3(-0.65, -0.35, -0.90), "trunk": Vector3(0.34, 0.12, 0.75), "fl": Vector3(0.12, 0.06, 0.70), "fr": Vector3(0.02, 0.022, 0.50), "head": Vector2(0.5, 0.15), "hl": Vector3(0.18, 0.64, 0.32), "hr": Vector3(-0.50, 0.07, -0.30)}],
		[1.02, "low", {"body": true, "loose": Vector2(0, 1), "hips": Vector3(0.0, -0.58, 0.16), "pelvis": Vector3(-0.75, 0.10, -0.30), "trunk": Vector3(0.38, 0.28, 0.20), "fl": Vector3(0.14, 0, 0.60), "flr": Vector2(0.0, 0), "fr": Vector3(0.10, 0.11, 0.08), "frr": Vector2(-0.8, 0.9), "knees": Vector2(0.1, 0.1), "hl": Vector3(0.16, 0.74, 0.50), "hr": Vector3(-0.50, 0.18, 0.02)}],
		[1.26, "low", {"body": true, "loose": Vector2(0, 0.0), "hips": Vector3(0.0, -0.40, 0.26), "pelvis": Vector3(-0.40, 0.28, 0), "trunk": Vector3(0.20, 0.22, 0), "fl": Vector3(0.14, 0, 0.56), "flr": Vector2(0.1, 0), "fr": Vector3(-0.06, 0.0, -0.14), "frr": Vector2(-0.4, 0.9), "knees": Vector2(0.1, 0.1), "hl": Vector3(0.26, 0.78, 0.46), "hr": Vector3(-0.34, 0.62, 0.30)}],
		[1.66, "stand", {}],
	],
	"slide_pop": [
		[-0.96, "stand", {"hips": Vector3(0, -0.12, -0.02), "pelvis": Vector3(-0.05, 0.02, 0), "fl": Vector3(0.10, 0.02, 0.24), "fr": Vector3(-0.10, 0.06, -0.24), "frr": Vector2(0, 0.6), "hl": Vector3(0.36, 1.10, 0.22), "hr": Vector3(-0.36, 1.10, 0.0)}],
		[-0.80, "stand", {"hips": Vector3(0, -0.35, -0.06), "pelvis": Vector3(-0.20, -0.22, -0.10), "trunk": Vector3(0.10, 0.0, 0.10), "fl": Vector3(0.10, 0.20, 0.50), "flr": Vector2(0, -0.1), "fr": Vector3(-0.08, 0.0, 0.06), "frr": Vector2(0, 0.3), "knees": Vector2(0.1, 0.3), "hl": Vector3(0.46, 1.30, 0.14), "hr": Vector3(-0.46, 1.05, -0.20)}],
		[-0.62, "slide", {"lies": 0.0, "hips": Vector3(0, -0.54, -0.06), "pelvis": Vector3(-0.36, -0.36, -0.30), "trunk": Vector3(0.18, 0.05, 0.33), "fl": Vector3(0.10, 0.18, 0.68), "fr": Vector3(-0.03, 0.10, 0.36), "knees": Vector2(0.2, 0.9), "hl": Vector3(0.50, 1.05, 0.08), "hr": Vector3(-0.50, 0.58, -0.40)}],
		[-0.47, "slide", {"lies": 0.3, "hips": Vector3(0, -0.73, -0.04), "pelvis": Vector3(-0.44, -0.50, -0.58), "trunk": Vector3(0.22, 0.06, 0.52), "fl": Vector3(0.10, 0.12, 0.74), "fr": Vector3(-0.03, 0.06, 0.48), "knees": Vector2(0.22, 1.1), "hl": Vector3(0.48, 0.85, 0.06), "hr": Vector3(-0.50, 0.26, -0.48)}],
		[-0.34, "slide", {"pelvis": Vector3(-0.50, -0.50, -0.82)}],
		[-0.12, "slide", {"pelvis": Vector3(-0.55, -0.50, -0.82), "hl": Vector3(0.46, 0.66, 0.16)}],
		[0.04, "slide", {"body": true, "pelvis": Vector3(-0.60, -0.35, -0.90), "trunk": Vector3(0.32, 0.12, 0.75), "fl": Vector3(0.10, 0.04, 0.70), "fr": Vector3(0.02, 0.022, 0.50), "hl": Vector3(0.40, 0.72, 0.30), "hr": Vector3(-0.50, 0.16, -0.26)}],
		[0.24, "low", {"body": true, "loose": Vector2(0, 1), "hips": Vector3(0.0, -0.58, 0.16), "pelvis": Vector3(-0.75, 0.10, -0.30), "trunk": Vector3(0.38, 0.28, 0.20), "fl": Vector3(0.14, 0, 0.60), "flr": Vector2(0.0, 0), "fr": Vector3(0.10, 0.11, 0.08), "frr": Vector2(-0.8, 0.9), "knees": Vector2(0.1, 0.1), "hl": Vector3(0.36, 0.72, 0.52), "hr": Vector3(-0.50, 0.20, 0.05)}],
		[0.42, "low", {"body": true, "loose": Vector2(0, 0.0), "hips": Vector3(0.0, -0.40, 0.26), "pelvis": Vector3(-0.40, 0.28, 0), "trunk": Vector3(0.20, 0.22, 0), "fl": Vector3(0.14, 0, 0.56), "flr": Vector2(0.1, 0), "fr": Vector3(-0.06, 0.0, -0.14), "frr": Vector2(-0.4, 0.9), "knees": Vector2(0.1, 0.1), "hl": Vector3(0.26, 0.78, 0.46), "hr": Vector3(-0.34, 0.62, 0.30)}],
		[0.66, "stand", {"hips": Vector3(0.02, -0.12, 0.26), "pelvis": Vector3(-0.1, 0.12, 0), "fl": Vector3(0.14, 0, 0.48), "fr": Vector3(-0.14, 0, 0.06), "hl": Vector3(0.38, 1.0, 0.25), "hr": Vector3(-0.38, 1.0, 0.2)}],
		[1.10, "stand", {}],
	],
	"slide_head": [
		[-0.96, "stand", {"hips": Vector3(0, -0.20, 0.0), "pelvis": Vector3(0, 0.50, 0), "trunk": Vector3(0, 0.15, 0), "head": Vector2(0, -0.4), "fl": Vector3(0.10, 0, 0.26), "fr": Vector3(-0.10, 0.10, -0.30), "frr": Vector2(0.0, 0.8), "hl": Vector3(0.28, 1.05, 0.34), "hr": Vector3(-0.28, 1.05, 0.28)}],
		[-0.76, "stand", {"hips": Vector3(0, -0.36, -0.02), "pelvis": Vector3(0, 0.88, 0), "trunk": Vector3(0, 0.12, 0), "head": Vector2(0, -0.6), "loose": Vector2(0.3, 0.8), "fl": Vector3(0.12, 0.02, -0.30), "flr": Vector2(0, 0.9), "fr": Vector3(-0.13, 0.24, -0.62), "frr": Vector2(0, 1.0), "hl": Vector3(0.22, 1.62, 0.48), "hr": Vector3(-0.22, 1.62, 0.46), "pl": Vector3(0, -0.8, 0.5), "pr": Vector3(0, -0.8, 0.5)}],
		[-0.60, "dive", {"body": true, "lies": 0.0, "loose": Vector2(0.6, 1.0), "hips": Vector3(0, -0.57, -0.26), "pelvis": Vector3(0, 1.20, 0), "trunk": Vector3(0, 0.0, 0), "fl": Vector3(0.14, 0.12, -1.02), "fr": Vector3(-0.15, 0.34, -1.10), "hl": Vector3(0.22, 0.20, 0.44), "hr": Vector3(-0.22, 0.19, 0.42)}],
		[-0.47, "dive", {"body": true, "lies": 0.3, "hips": Vector3(0, -0.76, -0.38), "pelvis": Vector3(0, 1.36, 0), "trunk": Vector3(0, -0.10, 0), "fl": Vector3(0.15, 0.18, -1.28), "fr": Vector3(-0.16, 0.32, -1.24), "hl": Vector3(0.22, 0.07, 0.52), "hr": Vector3(-0.22, 0.06, 0.50)}],
		[-0.35, "dive", {"body": true, "hips": Vector3(0, -0.94, -0.45), "fl": Vector3(0.16, 0.20, -1.46), "fr": Vector3(-0.16, 0.30, -1.38), "hl": Vector3(0.22, 0.10, 0.66), "hr": Vector3(-0.22, 0.09, 0.60)}],
		[-0.10, "dive", {}],
		[0.10, "dive", {}],
		[0.65, "dive", {"head": Vector2(0.3, -0.55), "fr": Vector3(-0.20, 0.085, -1.60), "hr": Vector3(-0.30, 0.05, 0.26)}],
		[1.05, "low", {"body": true, "hips": Vector3(0, -0.53, -0.50), "pelvis": Vector3(0, 0.80, 0), "trunk": Vector3(0, 0.25, 0), "loose": Vector2(0.0, 0.6), "fl": Vector3(0.16, 0, -0.44), "flr": Vector2(0.1, 0.4), "fr": Vector3(-0.14, 0.10, -1.02), "frr": Vector2(0, 0.9), "hl": Vector3(0.24, 0.05, 0.16), "hr": Vector3(-0.24, 0.05, 0.14), "pl": Vector3(0, -1, 0.1), "pr": Vector3(0, -1, 0.1)}],
		[1.45, "low", {"body": true, "hips": Vector3(0, -0.36, -0.10), "pelvis": Vector3(0, 0.55, 0), "trunk": Vector3(0, 0.2, 0), "fl": Vector3(0.14, 0, 0.10), "fr": Vector3(-0.14, 0, -0.30), "frr": Vector2(0, 0.4), "hl": Vector3(0.24, 0.72, 0.22), "hr": Vector3(-0.24, 0.72, 0.18)}],
		[1.85, "stand", {}],
	],
	"out": [[-0.45, "stand", {}], [-0.12, "out", {"hr": Vector3(-0.40, 1.60, 0.02), "trunk": Vector3(0.1, 0, 0)}], [0.0, "out", {}], [0.35, "out", {}], [0.85, "stand", {}]],
	"strike": [[-0.40, "mask", {}], [-0.10, "stand", {"trunk": Vector3(-0.5, 0, 0), "hr": Vector3(-0.50, 1.46, 0.06), "gr": Vector3(-0.4, 0.4, 0.8), "grip": Vector2(0.5, 1.2)}], [0.05, "stand", {"trunk": Vector3(-0.7, 0, 0), "hr": Vector3(-0.66, 1.62, 0.18), "pr": Vector3(0, -0.3, 1), "gr": Vector3(-1, 0.4, 0.2), "grip": Vector2(0.5, 1.0)}], [0.40, "stand", {"trunk": Vector3(-0.6, 0, 0), "hr": Vector3(-0.60, 1.58, 0.16), "gr": Vector3(-1, 0.4, 0.2)}], [0.95, "stand", {}]],
	"safe": [[-0.45, "deep", {}], [-0.15, "safe", {"hl": Vector3(-0.10, 1.38, 0.36), "hr": Vector3(0.10, 1.34, 0.32)}], [0.08, "safe", {}], [0.50, "safe", {}], [0.95, "stand", {}]],
	"homer": [[-0.5, "stand", {}], [0.0, "happy", {"hl": Vector3(0.28, 0.95, 0.12)}], [0.3, "happy", {"hl": Vector3(0.28, 0.95, 0.12), "hr": Vector3(-0.20, 2.04, 0.22)}], [0.6, "happy", {"hl": Vector3(0.28, 0.95, 0.12), "hr": Vector3(-0.40, 2.00, 0.0)}], [0.9, "happy", {"hl": Vector3(0.28, 0.95, 0.12), "hr": Vector3(-0.22, 2.04, 0.20)}], [1.6, "stand", {}]],
	"cheer": [[-0.4, "stand", {}], [0.0, "happy", {}], [0.35, "happy", {"hl": Vector3(0.32, 1.80, 0.20), "hr": Vector3(-0.32, 1.80, 0.20)}], [0.7, "happy", {}], [1.3, "stand", {}]],
}


## How a man stands, ready to be mixed.
static func still(name: String, left := false, style := 0) -> PackedFloat32Array:
	style = style % (BattingStances.ALL.size() if name == "bat" else (3 if WAITS.has(name) else 1))
	var key := name + ("/L" if left else "") + str(style)
	if not _still.has(key):
		var made := BodyPose.make(_still_words(name, style))
		_still[key] = BodyPose.mirrored(made) if left else made
	return _still[key]


static func _still_words(name: String, style: int) -> Dictionary:
	if WAITS.has(name):
		return (STILL[name] as Dictionary).merged(WAITS[name][style], true)
	return _leans(STILL[name], BattingStances.ALL[style]["still"]) if name == "bat" else STILL[name]


## `says` on top of `words`, with a "barrel" in degrees turned into the way the bat points from the chest.
static func _leans(words: Dictionary, says: Dictionary) -> Dictionary:
	var made := words.merged(says, true)
	if made.erase("barrel"):
		var tilt: Vector2 = says["barrel"]
		var up := Vector3(-tan(deg_to_rad(tilt.x)), 1.0, -tan(deg_to_rad(tilt.y)))
		made["bat"] = BodyPose.chest(BodyPose.make(made)).basis.inverse() * up.normalized()
	return made


## [moments, poses] of a move.
static func move(name: String, left := false, style := 0) -> Array:
	var as_own := "pitch" if name == "windup" else name
	if as_own == "pitch":
		style = style % Deliveries.ALL.size()
	else:
		style = style % BattingStances.ALL.size() if name in AT_BAT else (style % OWN_MOVES[as_own].size() if OWN_MOVES.has(as_own) else (style % 3 if name in WAITING else 0))
	var key := name + ("/L" if left else "") + str(style)
	var own: Dictionary = OWN_MOVES[as_own][style] if OWN_MOVES.has(as_own) else {}
	var throws: Dictionary = Deliveries.ALL[style] if as_own == "pitch" else {}
	if as_own == "pitch":
		own = throws[name]
	elif name in ["swing", "regrip"]:
		own = BattingStances.ALL[style].get(name, {})
	if not _made.has(key):
		var times := PackedFloat32Array()
		var poses: Array[PackedFloat32Array] = []
		var words := {}
		for step: Array in BattingStances.load_up(style, name == "swing") + MOVES[name] if name in ["swing", "take"] else _steps(name):
			if step[1] != "":
				var still_words := _still_words(step[1], style if name in AT_BAT or name in WAITING else 0)
				words = _by_chest(still_words, still_words)
			var says: Dictionary = (step[2] as Dictionary).merged(own.get(step[0], {}), true)
			if says.has("barrel"):
				says = says.merged({"bat": _leans(words, says)["bat"]}, true)
				says.erase("barrel")
			words.merge(_by_chest(says, words.merged(says, true)), true)
			times.append((throws["at"] as Dictionary).get(step[0], step[0]) if not throws.is_empty() else step[0])
			var made := BodyPose.make(words)
			poses.append(BodyPose.mirrored(made) if left else made)
		_made[key] = [times, poses]
		if name in ["pitch", "windup", "throw", "swing"]:
			var words_only := poses
			if left:
				words_only = [] as Array[PackedFloat32Array]
				for pose in poses:
					words_only.append(BodyPose.mirrored(pose))
			var ours := func(at: float, into: PackedFloat32Array) -> void: _between(times, words_only, at, into)
			var rows: Array = []
			if name == "swing":
				rows = BallClip.swings(times, ours, SWINGS[int(BattingStances.ALL[style].get("turn", style % 2))])
			elif as_own == "pitch":
				rows = BallClip.pitch(times, ours, PITCH_LOW if throws["low"] else PITCH, throws["roll"], throws["glove"])
			else:
				rows = BallClip.throws(times, ours, [PITCH, THROW][style], [0.75, 0.40][style])
			if left:
				for k in rows[1].size():
					rows[1][k] = BodyPose.mirrored(rows[1][k])
			_made[key] = rows
	return _made[key]


## Words that were said "body", with the hands said by the chest instead. all is the whole pose they belong to.
static func _by_chest(said: Dictionary, all: Dictionary) -> Dictionary:
	var made := said.duplicate()
	if not made.erase("body"):
		return made
	var plain := all.duplicate()
	plain["body"] = true
	var pose := BodyPose.make(plain)
	for part: Array in [["hl", BodyPose.HAND_L], ["hr", BodyPose.HAND_R], ["pl", BodyPose.PALM_L], ["pr", BodyPose.PALM_R], ["gl", BodyPose.FINGERS_L], ["gr", BodyPose.FINGERS_R]]:
		if said.has(part[0]):
			made[part[0]] = BodyPose.read(pose, part[1])
	return made


## The part that has to be fast: the barrel, or the hand that throws.
static func _fast_part(name: String, v: PackedFloat32Array) -> Vector3:
	var chest := BodyPose.chest(v)
	if name == "swing":
		return chest * (BodyPose.read(v, BodyPose.HAND_L) - BodyPose.CHEST + BodyPose.read(v, BodyPose.BAT).normalized() * 0.62)
	return chest * (BodyPose.read(v, BodyPose.HAND_R) - BodyPose.CHEST)


## When the poses of a fast move have to come, so that its speed grows up to moment 0 and is at its top right then.
## hard: 1 is a usual one.
static func _warp(name: String, hard: float, style: int) -> PackedFloat32Array:
	var key := "%s %d %d" % [name, roundi(hard * 20.0), style]
	if _warps.has(key):
		return _warps[key]
	var peak: Dictionary = PEAKS[name]
	var top: float = peak["top"] * roundi(hard * 20.0) / 20.0
	var begins: float = peak["from"]
	var over: float = peak["to"]
	var v := PackedFloat32Array()
	v.resize(BodyPose.SIZE)
	# How far it has come at every tick, as the poses are written down.
	var way := PackedFloat32Array([0.0])
	_sample(name, false, begins, v, style)
	var last := _fast_part(name, v)
	for i in range(1, roundi((over - begins) / TICK) + 1):
		_sample(name, false, begins + i * TICK, v, style)
		var now := _fast_part(name, v)
		way.append(way[-1] + now.distance_to(last))
		last = now
	var zero := roundi(-begins / TICK)
	var made := PackedFloat32Array()
	var long := [way[zero], way[-1] - way[zero]]
	var slow := [clampf((way[8] - way[0]) / (8.0 * TICK) / top, 0.02, 0.5), clampf((way[-1] - way[-9]) / (8.0 * TICK) / top, 0.02, 0.5)]
	var takes := [0.0, 0.0]
	for k in 2:
		takes[k] = long[k] / (top * (slow[k] + (1.0 - slow[k]) / (float(peak[["in", "out"][k]]) + 1.0)))
	var first := starts(name, style)
	var end := ends(name)
	var at := first
	while at <= end + TICK:
		if at < -takes[0]:
			made.append(remap(at, first, -takes[0], first, begins))
		elif at > takes[1]:
			made.append(remap(at, takes[1], end, over, end))
		else:
			var k := 0 if at < 0.0 else 1
			var power: float = peak[["in", "out"][k]]
			var left: float = 1.0 - absf(at) / takes[k]
			var far: float = top * takes[k] * (slow[k] * (1.0 - left) + (1.0 - slow[k]) * (1.0 - pow(left, power + 1.0)) / (power + 1.0))
			far = way[zero] + (far if k == 1 else -far)
			var i := clampi(way.bsearch(far), 1, way.size() - 1)
			made.append(begins + (i - 1 + clampf((far - way[i - 1]) / maxf(way[i] - way[i - 1], 0.00001), 0.0, 1.0)) * TICK)
		at += TICK
	_warps[key] = made
	return made


## Writes the pose of a move at a moment into `into`.
static func sample(name: String, left: bool, at: float, into: PackedFloat32Array, hard := 1.0, style := 0) -> void:
	var rear := PackedFloat32Array()
	var foot := BodyPose.FOOT_L if left else BodyPose.FOOT_R
	if name in ["pitch", "windup"]:
		# The foot he pushed off with follows in its own time, not as fast as the arm.
		_sample(name, left, at, into, style)
		rear = into.slice(foot, foot + BodyPose.FOOT_R - BodyPose.FOOT_L)
	if PEAKS.has(name):
		var warp := _warp(name, hard, style)
		var tick := clampf((at - starts(name, style)) / TICK, 0.0, warp.size() - 1.001)
		at = lerpf(warp[int(tick)], warp[int(tick) + 1], tick - int(tick))
	_sample(name, left, at, into, style)
	for i in rear.size():
		into[foot + i] = rear[i]


static func _sample(name: String, left: bool, at: float, into: PackedFloat32Array, style: int) -> void:
	var all := move(name, left, style)
	var times: PackedFloat32Array = all[0]
	var poses: Array[PackedFloat32Array] = all[1]
	_between(times, poses, at, into)


static func _between(times: PackedFloat32Array, poses: Array[PackedFloat32Array], at: float, into: PackedFloat32Array) -> void:
	var last := times.size() - 1
	if at <= times[0] or at >= times[last]:
		var end := poses[0 if at <= times[0] else last]
		for i in BodyPose.SIZE:
			into[i] = end[i]
		return
	var k := maxi(times.bsearch(at) - 1, 0)
	var a := poses[maxi(k - 1, 0)]
	var b := poses[k]
	var c := poses[k + 1]
	var d := poses[mini(k + 2, last)]
	var gap := times[k + 1] - times[k]
	var u := (at - times[k]) / gap
	# Speeds at both ends, by how far apart the moments are.
	var in_b := gap / maxf(times[k + 1] - times[maxi(k - 1, 0)], 0.001)
	var in_c := gap / maxf(times[mini(k + 2, last)] - times[k], 0.001)
	var u2 := u * u
	var u3 := u2 * u
	var h1 := 2.0 * u3 - 3.0 * u2 + 1.0
	var h2 := (u3 - 2.0 * u2 + u) * in_b
	var h3 := 1.0 - h1
	var h4 := (u3 - u2) * in_c
	for i in BodyPose.SIZE:
		into[i] = h1 * b[i] + h2 * (c[i] - a[i]) + h3 * c[i] + h4 * (d[i] - b[i])


static func starts(name: String, style := 0) -> float:
	if name in ["swing", "take"]:
		return BattingStances.ALL[style % BattingStances.ALL.size()]["load"][0][0]
	return _steps(name)[0][0]


static func ends(name: String) -> float:
	return _steps(name)[-1][0]


static func _steps(name: String) -> Array:
	return WINDUP + (MOVES["pitch"] as Array).slice(1) if name == "windup" else MOVES[name]
