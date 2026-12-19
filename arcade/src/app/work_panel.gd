class_name WorkPanel
extends CanvasLayer

## 働く画面(#5)。現金を稼ぐ唯一の手段(設計書 §6.3)。
##
## > 意図的に退屈な作業として設計する。楽しくしてはいけない。
##
## だからここには何も足さない。ボタンが 1 つと、今日あと何円稼げるかだけ。
## 押した手応え・連打の演出・進捗バー・効率の表示は**入れない**。
## 稼ぎは押した回数ではなく費やした時間で決まり(WorkShift の間隔)、
## 間隔より早く押しても何も起きない。それを知らせる表示もしない。
##
## 店内移動(Phase 3)が入るまでは、キーで画面を開いたことにする。

## 開く・閉じる。J は job の J。投入(A / D / ← / → / Space)と検証用の W を避ける。
const TOGGLE_KEY := KEY_J

const PANEL_WIDTH := 300.0
const BUTTON_HEIGHT := 44.0
const MARGIN := 24.0

var wallet: PlayerWallet
var shift: WorkShift
## 日付を決める壁時計。テストで差し替えられるように外に出してある。
var clock: Callable
## 作業の間隔を測る、単調に進む時計(秒)。
var steady_clock: Callable

var _button: Button
var _status: Label


## 中身はツリーに入る前に組む。_ready() で add_child すると描画されないことがある。
static func create(target_wallet: PlayerWallet, target_shift: WorkShift) -> WorkPanel:
	var panel := WorkPanel.new()
	panel.name = "WorkPanel"
	panel.layer = 10
	panel.visible = false
	panel.wallet = target_wallet
	panel.shift = target_shift
	panel.clock = Time.get_unix_time_from_system
	panel.steady_clock = func() -> float: return Time.get_ticks_msec() / 1000.0
	panel._build()
	return panel


func task_button() -> Button:
	return _button


func status_text() -> String:
	return _status.text


## 今日の残りを読み直す。日付が変わったら、開いたままでも押せるように戻る。
func refresh() -> void:
	var left := shift.remaining_today(clock.call(), WorkControls.local_utc_offset_sec())
	_status.text = "今日のシフト あと %d円" % left
	_button.disabled = left <= 0


func _ready() -> void:
	refresh()


func _process(_delta: float) -> void:
	if visible:
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == TOGGLE_KEY:
		visible = not visible


func _build() -> void:
	var frame := PanelContainer.new()
	frame.name = "Frame"
	frame.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	frame.offset_left = MARGIN
	frame.offset_right = MARGIN + PANEL_WIDTH
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(frame)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)

	var title := Label.new()
	title.text = "アルバイト"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)

	_button = Button.new()
	_button.text = "伝票を 1 枚処理する"
	_button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	# キー操作で押されないように。Space の投入がこのボタンに吸われると事故になる。
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_on_task_pressed)
	column.add_child(_button)


func _on_task_pressed() -> void:
	shift.work(wallet, clock.call(), WorkControls.local_utc_offset_sec(), steady_clock.call())
	refresh()
