class_name LoopTrain
extends Node3D
## (0.92.0) A train of a few cars going round a closed line of corners, stopping at its station
## for a moment each lap. Each car is set on the line by itself, so the train bends at the corners.
## One small script, a handful of nodes: it costs nothing to speak of.

var corners: Array = []          # [Vector3], the closed loop
var cars: Array = []             # [Node3D], front first
var gap := 9.6                   # from one car's middle to the next
var top := 13.0                  # meters a second on the open line
var station := 0.0               # where it stops, in meters along the loop
var wait := 6.0                  # how long it stands there
var _len: Array = []
var _total := 0.0
var _at := 0.0
var _held := 0.0


func start(from := 0.0, hold := 0.0) -> void:
	_held = 1.0e9 if OS.get_environment("TRAIN_HOLD") != "" else hold      # (dev: kept at its platform for a picture)
	_len.clear()
	_total = 0.0
	for i in corners.size():
		var d: float = (corners[i] as Vector3).distance_to(corners[(i + 1) % corners.size()])
		_len.append(d)
		_total += d
	_at = fposmod(from, maxf(_total, 0.001))
	_place()


func _process(delta: float) -> void:
	if _total <= 0.0:
		return
	if _held > 0.0:
		_held -= delta
		return
	# Slower as the station comes up and as it leaves; a stop when it is there.
	var ahead := fposmod(station - _at, _total)
	var behind := fposmod(_at - station, _total)
	var v := top
	if ahead < 30.0:
		v = maxf(top * ahead / 30.0, 1.2)
	elif behind < 24.0:
		v = maxf(top * behind / 24.0, 1.6)
	var step := v * delta
	if ahead <= step and ahead > 0.0:
		_at = station
		_held = wait
	else:
		_at = fposmod(_at + step, _total)
	_place()


func point(s: float) -> Array:
	s = fposmod(s, _total)
	for i in corners.size():
		if s <= _len[i]:
			var a: Vector3 = corners[i]
			var b: Vector3 = corners[(i + 1) % corners.size()]
			return [a.lerp(b, s / maxf(_len[i], 0.001)), (b - a).normalized()]
		s -= _len[i]
	return [corners[0], Vector3.FORWARD]


func _place() -> void:
	for k in cars.size():
		var pd := point(_at - k * gap)
		var car: Node3D = cars[k]
		car.position = pd[0]
		car.rotation.y = atan2((pd[1] as Vector3).x, (pd[1] as Vector3).z)
