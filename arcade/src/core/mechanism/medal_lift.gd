class_name MedalLift
extends RefCounted

## 台の底の回収タンクと、そこからホッパーへメダルを持ち上げるリフト。
##
## 盤面から落ちたメダルは、払い出し口でも横穴でもチェッカーでも同じタンクに落ちる。
## ホッパーの残量センサーが減りを知らせるとリフトが回り、満杯になるまで補給する。
## 知らせと満杯のあいだに幅があるので、1 枚減るたびに動いたり止まったりしない。

var hoppers: Array[MedalHopper] = []

var _tank := 0
var _calling: Array[MedalHopper] = []
var _progress := 0.0


func _init(targets: Array[MedalHopper]) -> void:
	hoppers = targets


func tank() -> int:
	return _tank


func running() -> bool:
	return _tank > 0 and not _calling.is_empty()


## 台の中にあるメダルの総数。タンクと全部のホッパー。
func total() -> int:
	var sum := _tank
	for hopper in hoppers:
		sum += hopper.stock()
	return sum


## 盤面から落ちたメダルを受ける。
func recover(count: int) -> void:
	_tank += count


## 営業前の補充。ホッパーを満たし、残りをタンクに入れる。
func load_medals(count: int) -> void:
	for hopper in hoppers:
		count -= hopper.refill(count)
	_tank += count


func tick(delta: float) -> void:
	for hopper in hoppers:
		if hopper.fill_ratio() <= MechanismSpec.LOW_LEVEL and not _calling.has(hopper):
			_calling.append(hopper)
	if not running():
		_progress = 0.0
		return
	_progress += delta * MechanismSpec.LIFT_PER_SEC
	if _progress < 1.0:
		return
	_progress -= 1.0
	var target := _emptiest()
	_tank -= target.refill(1)
	if target.fill_ratio() >= 1.0:
		_calling.erase(target)


func _emptiest() -> MedalHopper:
	var target := _calling[0]
	for hopper in _calling:
		if hopper.fill_ratio() < target.fill_ratio():
			target = hopper
	return target
