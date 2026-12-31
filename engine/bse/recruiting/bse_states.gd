class_name BseStates
extends RefCounted
## The states: their names, and about where the middle of each is, to tell how far two are apart.

const ALL := {
	"AL": ["Alabama", 32.8, -86.8], "AK": ["Alaska", 61.4, -149.5], "AZ": ["Arizona", 33.7, -111.7], "AR": ["Arkansas", 34.9, -92.4], "CA": ["California", 35.6, -119.3],
	"CO": ["Colorado", 39.2, -105.2], "CT": ["Connecticut", 41.6, -72.7], "DE": ["Delaware", 39.2, -75.5], "DC": ["Washington, D.C.", 38.9, -77.0], "FL": ["Florida", 28.4, -81.9],
	"GA": ["Georgia", 33.2, -83.9], "HI": ["Hawaii", 21.1, -157.5], "ID": ["Idaho", 43.8, -115.2], "IL": ["Illinois", 40.9, -88.6], "IN": ["Indiana", 39.9, -86.2],
	"IA": ["Iowa", 41.9, -93.2], "KS": ["Kansas", 38.6, -97.0], "KY": ["Kentucky", 37.8, -85.3], "LA": ["Louisiana", 30.8, -91.7], "ME": ["Maine", 44.5, -69.7],
	"MD": ["Maryland", 39.1, -76.8], "MA": ["Massachusetts", 42.2, -71.4], "MI": ["Michigan", 42.9, -84.3], "MN": ["Minnesota", 45.0, -93.9], "MS": ["Mississippi", 32.6, -89.7],
	"MO": ["Missouri", 38.4, -92.3], "MT": ["Montana", 46.5, -110.5], "NE": ["Nebraska", 41.2, -97.8], "NV": ["Nevada", 37.6, -116.2], "NH": ["New Hampshire", 43.2, -71.5],
	"NJ": ["New Jersey", 40.3, -74.5], "NM": ["New Mexico", 34.7, -106.3], "NY": ["New York", 41.6, -74.8], "NC": ["North Carolina", 35.5, -79.5], "ND": ["North Dakota", 47.4, -99.1],
	"OH": ["Ohio", 40.2, -82.7], "OK": ["Oklahoma", 35.6, -96.9], "OR": ["Oregon", 44.6, -122.3], "PA": ["Pennsylvania", 40.5, -76.8], "RI": ["Rhode Island", 41.7, -71.5],
	"SC": ["South Carolina", 34.0, -81.0], "SD": ["South Dakota", 44.0, -98.5], "TN": ["Tennessee", 35.8, -86.6], "TX": ["Texas", 31.1, -97.2], "UT": ["Utah", 40.4, -111.7],
	"VT": ["Vermont", 44.1, -72.8], "VA": ["Virginia", 37.7, -78.0], "WA": ["Washington", 47.3, -121.7], "WV": ["West Virginia", 38.6, -80.8], "WI": ["Wisconsin", 43.6, -88.9], "WY": ["Wyoming", 42.5, -107.0],
}

static var _far := {}
static var _lock := Mutex.new()


static func full(state: String) -> String:
	return ALL[state][0] if ALL.has(state) else state


## Miles between the middles of two states. Somewhere unknown is far away from everything.
static func miles(a: String, b: String) -> float:
	if a == b:
		return 0.0
	if not ALL.has(a) or not ALL.has(b):
		return 2500.0
	var key := a + b
	_lock.lock()
	var far: float = _far.get(key, -1.0)
	if far < 0.0:
		var one: Array = ALL[a]
		var two: Array = ALL[b]
		var up := deg_to_rad(two[1] - one[1])
		var across := deg_to_rad(two[2] - one[2])
		var h := pow(sin(up / 2.0), 2) + cos(deg_to_rad(one[1])) * cos(deg_to_rad(two[1])) * pow(sin(across / 2.0), 2)
		far = 7918.0 * asin(sqrt(h))
		_far[key] = far
	_lock.unlock()
	return far


## 1 for the same state, about a half for a neighbor, 0 from 900 miles on.
static func near(a: String, b: String) -> float:
	return clampf(1.0 - miles(a, b) / 900.0, 0.0, 1.0)
