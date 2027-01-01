extends SceneTree
## Speed, acceleration and change of direction come from the ratings: a 40-yard sprint, the first ten yards, and a catch-like half turn
## upfield, each with one rating changed and all else the same. Run with: sh run.sh 60 res://tests/check_speed.gd
var bad := 0


func _init() -> void:
	var forty: Array[float] = []
	for fast in [60.0, 70.0, 80.0, 90.0, 99.0]:
		forty.append(_sprint({"Speed": fast, "Acceleration": 80.0}, 36.58))
	print("40 yards by speed 60 70 80 90 99: ", forty.map(func(t: float) -> String: return "%.2f" % t))
	_falls(forty, 0.05, "a higher speed rating runs the 40 faster")
	var ten: Array[float] = []
	for quick in [60.0, 70.0, 80.0, 90.0, 99.0]:
		ten.append(_sprint({"Speed": 85.0, "Acceleration": quick}, 9.14))
	print("10 yards by acceleration 60 70 80 90 99: ", ten.map(func(t: float) -> String: return "%.2f" % t))
	_falls(ten, 0.015, "a higher acceleration rating wins the first ten yards")
	var turn: Array[float] = []
	for sharp in [60.0, 70.0, 80.0, 90.0, 99.0]:
		turn.append(_turns({"Speed": 85.0, "Acceleration": 85.0, "Change of direction": sharp}))
	print("half turn and 5 yards upfield by change of direction 60 70 80 90 99: ", turn.map(func(t: float) -> String: return "%.2f" % t))
	_falls(turn, 0.01, "a better change of direction turns upfield sooner")
	print("check_speed: ", "ALL GOOD" if bad == 0 else "%d FAILURES" % bad)
	quit(bad)


func _falls(row: Array[float], least: float, words: String) -> void:
	var good := row[0] - row[-1] > least * 4.0
	for i in row.size() - 1:
		good = good and row[i] - row[i + 1] > 0.0
	if not good:
		bad += 1
	print("  ", "ok    " if good else "FAIL  ", words)


func _man(ratings: Dictionary) -> Array:
	var crowd := Crowd.new()
	var man: Man = crowd.add(Man.new("WR", 73, 200, ratings))
	return [crowd, man]


func _sprint(ratings: Dictionary, far: float) -> float:
	var both := _man(ratings)
	var man: Man = both[1]
	man.stand_at(Vector3.ZERO, PI / 2.0)
	for t in 900:
		man.want = Vector3(20, 0, 0)
		man.face = PI / 2.0
		man.lean = 0.5
		both[0].tick(1.0 / 60.0, func(_h: float) -> void: pass)
		if man.middle.x >= far:
			return (t + 1) / 60.0
	return 99.0


## Comes back to the ball at 4 m/s, and goes upfield from there. The mean of ten, for it depends on which foot is down just then.
func _turns(ratings: Dictionary) -> float:
	var sum := 0.0
	for late in 10:
		sum += _turn(ratings, late * 3)
	return sum / 10.0


func _turn(ratings: Dictionary, late: int) -> float:
	var both := _man(ratings)
	var man: Man = both[1]
	man.stand_at(Vector3.ZERO, -PI / 2.0)
	for t in 60 + late:
		man.want = Vector3(-4, 0, 0)
		man.face = -PI / 2.0
		both[0].tick(1.0 / 60.0, func(_h: float) -> void: pass)
	var from := man.middle.x
	for t in 600:
		man.want = Vector3(20, 0, 0)
		man.face = PI / 2.0
		man.lean = 0.5
		both[0].tick(1.0 / 60.0, func(_h: float) -> void: pass)
		if man.middle.x >= from + 4.57:
			return (t + 1) / 60.0
	return 99.0
