class_name MedalHopper
extends RefCounted

## メダルを 1 枚ずつ送り出すホッパー 1 台の制御。
##
## 実機と同じく「何枚出せ」と頼まれるとモーターを回し、出口のセンサーで数えて止める。
##   詰まり : 少し逆転してから回し直す。何度やっても外れなければ異常で止まり、係員を待つ
##   空     : 回しても出てこなければ止まり、補給されたら続きを出す
##
## 頼まれた枚数は減らないし増えない。詰まりの乱数が決めるのは出る時刻だけ。
## モーターの惰性で 1 枚余分に出る現象は、払い出しの枚数が変わるので再現しない。

enum State { IDLE, SPIN_UP, RUNNING, REVERSING, EMPTY, FAULT }

var jam_one_in := MechanismSpec.JAM_ONE_IN
var jam_clear_chance := MechanismSpec.JAM_CLEAR_CHANCE

var _capacity: int
var _interval: float
var _stock := 0
var _pending := 0
var _state := State.IDLE
var _timer := 0.0
var _jammed := false
var _jam_tries := 0
var _rng := RandomNumberGenerator.new()


func _init(capacity: int, interval: float, seed_value: int) -> void:
	_capacity = capacity
	_interval = interval
	_rng.seed = seed_value


## count 枚の送り出しを頼む。前の残りに足される。
func request(count: int) -> void:
	_pending += maxi(count, 0)


## まだ出していない枚数。
func pending() -> int:
	return _pending


func stock() -> int:
	return _stock


func state() -> int:
	return _state


## 中身が容量の何割か。
func fill_ratio() -> float:
	return float(_stock) / _capacity


## 上から count 枚入れる。あふれるぶんは受け取らず、入った枚数を返す。
func refill(count: int) -> int:
	var taken := clampi(count, 0, _capacity - _stock)
	_stock += taken
	return taken


## 1 物理ステップ進める。1 枚出たら true。
func tick(delta: float) -> bool:
	_timer += delta
	match _state:
		State.IDLE:
			if _pending > 0:
				_enter(State.SPIN_UP)
		State.SPIN_UP:
			if _timer >= MechanismSpec.SPIN_UP_SEC:
				_enter(State.RUNNING)
				return _push_out()
		State.RUNNING:
			if _stock > 0 and _timer >= _interval:
				return _push_out()
			if _timer >= MechanismSpec.EMPTY_SEC:
				_enter(State.EMPTY)
		State.REVERSING:
			if _timer >= MechanismSpec.REVERSE_SEC:
				_enter(State.SPIN_UP)
		State.EMPTY:
			if _stock > 0:
				_enter(State.SPIN_UP)
		State.FAULT:
			if _timer >= MechanismSpec.STAFF_SEC:
				_clear_jam()
				_enter(State.SPIN_UP)
	return false


func _enter(next: State) -> void:
	_state = next
	_timer = 0.0


## 円盤が次の 1 枚を押し出す。詰まったら逆転に移る。
func _push_out() -> bool:
	if _stock <= 0:
		return false
	if _is_blocked():
		_jam_tries += 1
		_enter(State.FAULT if _jam_tries > MechanismSpec.JAM_RETRIES else State.REVERSING)
		return false
	_clear_jam()
	_timer = 0.0
	_stock -= 1
	_pending -= 1
	if _pending == 0:
		_enter(State.IDLE)
	return true


func _is_blocked() -> bool:
	if _jammed:
		# 逆転したあとの再試行。外れていれば同じ 1 枚がそのまま出る。
		return _rng.randf() >= jam_clear_chance
	_jammed = jam_one_in > 0 and _rng.randi_range(1, jam_one_in) == 1
	return _jammed


func _clear_jam() -> void:
	_jammed = false
	_jam_tries = 0
