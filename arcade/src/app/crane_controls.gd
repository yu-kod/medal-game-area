class_name CraneControls
extends Node

## クレーンの前でのキー(#74)。Space で 100 円を入れ、→ を押している間だけ右へ、↑ で奥へ。
## 実機の筐体の「→」「↑」ボタンに合わせた。クレーンの前に立っているときだけ有効にする。

const COIN_KEY := KEY_SPACE
const RIGHT_KEY := KEY_RIGHT
const BACK_KEY := KEY_UP

var machine: CraneMachine


static func create(target: CraneMachine) -> CraneControls:
	var controls := CraneControls.new()
	controls.name = "CraneControls"
	controls.machine = target
	return controls


## いまの段階のボタンが押されているか。→ は右へ動く段階、↑ は奥へ動く段階でだけ効く。
static func held_for(phase: int, right_down: bool, back_down: bool) -> bool:
	match phase:
		CraneRun.Phase.MOVE_RIGHT:
			return right_down
		CraneRun.Phase.MOVE_BACK:
			return back_down
	return false


## 無効にしたら、押しっぱなしのまま固まらないようにボタンを離す。
func set_active(active: bool) -> void:
	set_process_unhandled_input(active)
	set_physics_process(active)
	machine.held = false


func _physics_process(_delta: float) -> void:
	machine.held = held_for(
		machine.run.phase, Input.is_key_pressed(RIGHT_KEY), Input.is_key_pressed(BACK_KEY)
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == COIN_KEY:
		machine.start()
