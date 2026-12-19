class_name CraneRun
extends RefCounted

## クレーンゲーム 1 回ぶんの操作の流れ(#68、設計書 Phase 3・9 章)。2 ボタン式。
##
## 1 のボタンを押している間だけ右へ、離したら 2 のボタンを押している間だけ奥へ。
## 2 を離すとアームが下りて、つかんで、上がって、取り出し口の上へ戻って開く。
## 各ボタンは 1 回だけで、押し直しはできない。日本の店でいちばん多い形。
##
## ここが持つのは「いまどの段階で、アームが平面のどこにいるか」だけ。
## 取れるかどうかはアームと景品の物理で決まる。乱数も確率の補正も入れない
## (設計書 5 章の考え方をクレーンにも当てる。「確率機」は作らない)。

enum Phase { IDLE, MOVE_RIGHT, MOVE_BACK, DROP, GRAB, LIFT, CARRY, RELEASE }

## 1 回の料金。現金だけで払う。メダルからモノへの道は作らない(設計書 6.1 の考え方)。
const PRICE_YEN := 100
## アームが動ける範囲。取り出し口の真上(0, 0)から右へ x、奥へ y。単位は店の座標(10 倍スケール)。
## 筐体(CraneMachine)の取り出し口から奥のガラス際まで届く長さ。
const REACH := Vector2(6.3, 6.3)
## 横移動の速さ。実寸で 15cm/秒。端から端まで 4 秒ほど。
const MOVE_SPEED := 1.5
## 自動で進む段階の長さ(秒)。
const DROP_SEC := 1.6
const GRAB_SEC := 0.8
const LIFT_SEC := 1.6
const RELEASE_SEC := 1.0

var phase := Phase.IDLE
## アームの平面上の位置。
var claw := Vector2.ZERO

var _timer := 0.0
## いまの段階のボタンが一度でも押されたか。押す前に離れているのは「まだ押していない」。
var _pressed := false


## お金を払って始める。遊んでいる途中や、お金が足りないときは何もせず false。
func start(wallet: PlayerWallet) -> bool:
	if phase != Phase.IDLE or not wallet.spend_cash(PRICE_YEN):
		return false
	phase = Phase.MOVE_RIGHT
	return true


## 時間で進む段階(DROP / GRAB / LIFT / RELEASE)の進み具合。0 から 1。ほかの段階では 0。
func progress() -> float:
	match phase:
		Phase.DROP:
			return _timer / DROP_SEC
		Phase.GRAB:
			return _timer / GRAB_SEC
		Phase.LIFT:
			return _timer / LIFT_SEC
		Phase.RELEASE:
			return _timer / RELEASE_SEC
	return 0.0


## アームがつかんでいるか。つかむ段階から取り出し口の上で開くまで。
func claw_closed() -> bool:
	return phase in [Phase.GRAB, Phase.LIFT, Phase.CARRY]


## 1 フレーム進める。held は、いまの段階のボタンが押されているか。
func tick(delta: float, held: bool) -> void:
	match phase:
		Phase.MOVE_RIGHT:
			_steer(Vector2.RIGHT, delta, held, Phase.MOVE_BACK)
		Phase.MOVE_BACK:
			_steer(Vector2.DOWN, delta, held, Phase.DROP)
		Phase.DROP:
			_wait(delta, DROP_SEC, Phase.GRAB)
		Phase.GRAB:
			_wait(delta, GRAB_SEC, Phase.LIFT)
		Phase.LIFT:
			_wait(delta, LIFT_SEC, Phase.CARRY)
		Phase.CARRY:
			claw = claw.move_toward(Vector2.ZERO, MOVE_SPEED * delta)
			if claw == Vector2.ZERO:
				phase = Phase.RELEASE
		Phase.RELEASE:
			_wait(delta, RELEASE_SEC, Phase.IDLE)


## ボタンを押している間だけ動く。一度押してから離したら次の段階へ。
func _steer(direction: Vector2, delta: float, held: bool, next: Phase) -> void:
	if held:
		claw = (claw + direction * MOVE_SPEED * delta).clamp(Vector2.ZERO, REACH)
		_pressed = true
	elif _pressed:
		_pressed = false
		phase = next


func _wait(delta: float, seconds: float, next: Phase) -> void:
	_timer += delta
	if _timer >= seconds:
		_timer = 0.0
		phase = next
