class_name LoadingCurtain
extends CanvasLayer

## 起動中の暗幕。盤面ができあがるまで台を隠す。
##
## 台はメダルを上から降らせ、積もるのを待ち、盤を 1 往復させてから運転に入る。
## その準備の様子は台の中の出来事ではないので見せない。
## 実機で言えば、開店前に店員が盤面を均している時間にあたる。
##
## ただ真っ黒のままだと、止まっているのか動いているのか分からない。
## 準備中であることと、どこまで進んだかだけを出す。
## 進み具合は source から毎フレーム読む(PusherStation.warmup_progress)。

const FADE_SEC := 0.6
const BAR_SIZE := Vector2(360.0, 6.0)

## 0〜1 を返す。null なら進み具合は外から set_progress() で渡す。
var source: Callable

var _bar: ProgressBar
var _message: Label
var _fill: ColorRect
var _finished := false


## 中身はツリーに入る前に組む。_ready() で add_child すると描画されないことがある。
static func create() -> LoadingCurtain:
	var curtain := LoadingCurtain.new()
	curtain.name = "LoadingCurtain"
	curtain.layer = 64
	curtain._build()
	return curtain


func shown_progress() -> float:
	return _bar.value


func message_text() -> String:
	return _message.text


## 進み具合を渡す。戻る値は無視する。
##
## 静まるのを待つ段階は終わる時刻が読めず、値が前後しうる。バーが戻ると壊れて見える。
func set_progress(value: float) -> void:
	_bar.value = maxf(_bar.value, clampf(value, 0.0, 1.0))


## 準備が終わった。バーを満たしてから幕を引く。
func finish() -> void:
	if _finished:
		return
	_finished = true
	set_progress(1.0)
	var fade := create_tween()
	fade.tween_property(_fill, "modulate:a", 0.0, FADE_SEC)
	fade.tween_callback(queue_free)


func _process(_delta: float) -> void:
	if not _finished and source.is_valid():
		set_progress(source.call())


func _build() -> void:
	_fill = ColorRect.new()
	_fill.name = "Fill"
	_fill.color = Color(0.012, 0.013, 0.018)
	_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fill)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 14)
	_fill.add_child(column)

	_message = Label.new()
	_message.text = "開店準備中"
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_color", Color(0.70, 0.72, 0.78))
	column.add_child(_message)

	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = BAR_SIZE
	column.add_child(_bar)
